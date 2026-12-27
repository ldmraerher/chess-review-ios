#include "StockfishBridge.h"

#include <algorithm>
#include <atomic>
#include <cstring>
#include <memory>
#include <mutex>
#include <sstream>
#include <string>
#include <string_view>

#include "attacks.h"
#include "engine.h"
#include "misc.h"
#include "movegen.h"
#include "position.h"
#include "score.h"
#include "search.h"
#include "tune.h"
#include "types.h"
#include "uci.h"

namespace {

std::mutex gEngineMutex;
std::once_flag gInitOnce;
std::unique_ptr<Stockfish::Engine> gEngine;
std::atomic<bool> gCancelRequested{false};

template<typename... Ts>
struct SFOverload : Ts... {
    using Ts::operator()...;
};
template<typename... Ts>
SFOverload(Ts...) -> SFOverload<Ts...>;

void copyCString(char *dst, size_t dstSize, std::string_view src) {
    if (!dst || dstSize == 0) return;
    size_t n = std::min(dstSize - 1, src.size());
    if (n > 0) std::memcpy(dst, src.data(), n);
    dst[n] = '\0';
}

void extractFirstMove(std::string_view pv, char *dst, size_t dstSize) {
    while (!pv.empty() && pv.front() == ' ') pv.remove_prefix(1);
    size_t sp = pv.find(' ');
    std::string_view first = (sp == std::string_view::npos) ? pv : pv.substr(0, sp);
    copyCString(dst, dstSize, first);
}

void decodeScore(const Stockfish::Score &s, int32_t &outCP, bool &outIsMate, int32_t &outMateIn) {
    outCP = 0;
    outIsMate = false;
    outMateIn = 0;
    constexpr int TB_CP = 20000;
    s.visit(SFOverload{
        [&](Stockfish::Score::Mate mate) {
            outIsMate = true;
            outMateIn = (mate.plies > 0 ? (mate.plies + 1) : mate.plies) / 2;
            outCP = (outMateIn >= 0) ? 30000 : -30000;
        },
        [&](Stockfish::Score::Tablebase tb) {
            outIsMate = false;
            outCP = (tb.win ? TB_CP : -TB_CP) - tb.plies;
        },
        [&](Stockfish::Score::InternalUnits units) {
            outIsMate = false;
            outCP = units.value;
        }
    });
}

void ensureEngineInitialized() {
    std::call_once(gInitOnce, []() {
        Stockfish::Attacks::init();
        Stockfish::Position::init();
        gEngine = std::make_unique<Stockfish::Engine>();
        Stockfish::Tune::init(gEngine->get_options());
        gEngine->set_on_iter([](const Stockfish::Engine::InfoIter &) {});
        gEngine->set_on_start([]() {});
        gEngine->set_on_verify_network([](std::string_view) {});
    });
}

void setOptionLocked(const std::string &name, int value) {
    if (!gEngine) return;
    std::istringstream ss("name " + name + " value " + std::to_string(value));
    gEngine->get_options().setoption(ss);
}

} // namespace

extern "C" void sf_init(int threads, int hashMB) {
    ensureEngineInitialized();
    sf_configure(threads, hashMB);
}

extern "C" void sf_configure(int threads, int hashMB) {
    ensureEngineInitialized();
    if (threads < 1) threads = 1;
    if (threads > 4) threads = 4;
    if (hashMB < 16) hashMB = 16;
    if (hashMB > 128) hashMB = 128;

    std::lock_guard<std::mutex> lk(gEngineMutex);
    gEngine->wait_for_search_finished();
    setOptionLocked("Threads", threads);
    setOptionLocked("Hash", hashMB);
}

extern "C" void sf_new_game(void) {
    ensureEngineInitialized();
    std::lock_guard<std::mutex> lk(gEngineMutex);
    gEngine->search_clear();
}

extern "C" void sf_stop(void) {
    gCancelRequested.store(true, std::memory_order_release);
    if (gEngine) {
        gEngine->stop();
    }
}

extern "C" bool sf_fen_legal(const char *fen) {
    if (!fen) return false;
    ensureEngineInitialized();

    Stockfish::Position pos;
    Stockfish::StateInfo si;
    auto err = pos.set(std::string(fen), false, &si);
    if (err.has_value()) return false;
    if (!pos.pieces(Stockfish::WHITE, Stockfish::KING) ||
        !pos.pieces(Stockfish::BLACK, Stockfish::KING)) {
        return false;
    }
    Stockfish::Color us = pos.side_to_move();
    Stockfish::Square oppKing = pos.square<Stockfish::KING>(~us);
    if (pos.attackers_to(oppKing) & pos.pieces(us)) return false;
    return true;
}

extern "C" SFAnalysisResult sf_analyze_fen(const char *fen, int depth, int movetimeMs, int multipv) {
    SFAnalysisResult res;
    std::memset(&res, 0, sizeof(res));

    if (!fen) return res;
    ensureEngineInitialized();

    if (depth < 1) depth = 1;
    if (depth > 30) depth = 30;
    if (multipv < 1) multipv = 1;
    if (multipv > SF_MAX_PV) multipv = SF_MAX_PV;

    std::lock_guard<std::mutex> lk(gEngineMutex);
    gCancelRequested.store(false, std::memory_order_release);

    {
        Stockfish::Position pos;
        Stockfish::StateInfo si;
        auto err = pos.set(std::string(fen), false, &si);
        if (err.has_value()) {
            return res;
        }
        Stockfish::MoveList<Stockfish::LEGAL> legalMoves(pos);
        if (legalMoves.size() == 0) {
            res.isTerminal = true;
            res.isCheckmate = (pos.checkers() != 0);
            res.isStalemate = !res.isCheckmate;
            res.ok = true;
            return res;
        }
    }

    auto posErr = gEngine->set_position(std::string(fen), {});
    if (posErr.has_value()) {
        return res;
    }

    setOptionLocked("MultiPV", multipv);

    std::mutex cbMutex;
    std::string fallbackBestMove;

    gEngine->set_on_update_no_moves([&](const Stockfish::Engine::InfoShort &info) {
        std::lock_guard<std::mutex> cblk(cbMutex);
        if (!res.lines[0].valid || info.depth >= res.lines[0].depth) {
            res.lines[0].depth = info.depth;
            decodeScore(info.score, res.lines[0].scoreCP, res.lines[0].isMate, res.lines[0].mateIn);
            res.lines[0].valid = true;
        }
    });

    gEngine->set_on_update_full([&](const Stockfish::Engine::InfoFull &info) {
        if (info.multiPV < 1 || info.multiPV > static_cast<Stockfish::usize>(multipv)) return;
        size_t idx = static_cast<size_t>(info.multiPV - 1);
        std::lock_guard<std::mutex> cblk(cbMutex);
        if (!res.lines[idx].valid || info.depth >= res.lines[idx].depth) {
            res.lines[idx].depth = info.depth;
            decodeScore(info.score, res.lines[idx].scoreCP, res.lines[idx].isMate, res.lines[idx].mateIn);
            copyCString(res.lines[idx].pv, SF_PV_STR_LEN, info.pv);
            extractFirstMove(info.pv, res.lines[idx].bestMove, sizeof(res.lines[idx].bestMove));
            res.lines[idx].valid = true;
        }
    });

    gEngine->set_on_bestmove([&](std::string_view bm, std::string_view) {
        std::lock_guard<std::mutex> cblk(cbMutex);
        fallbackBestMove = std::string(bm);
    });

    Stockfish::Search::LimitsType limits;
    limits.startTime = Stockfish::now();
    limits.depth = depth;
    if (movetimeMs > 0) {
        limits.movetime = movetimeMs;
    }

    gEngine->go(limits);
    gEngine->wait_for_search_finished();

    res.cancelled = gCancelRequested.load(std::memory_order_acquire);

    int count = 0;
    for (int i = 0; i < multipv; i++) {
        if (res.lines[i].valid && res.lines[i].bestMove[0] != '\0') {
            count++;
        } else {
            break;
        }
    }

    if (count == 0 && !fallbackBestMove.empty() && fallbackBestMove != "(none)") {
        copyCString(res.lines[0].bestMove, sizeof(res.lines[0].bestMove), fallbackBestMove);
        copyCString(res.lines[0].pv, SF_PV_STR_LEN, fallbackBestMove);
        res.lines[0].valid = true;
        count = 1;
    }

    res.lineCount = count;
    res.ok = (count > 0);
    return res;
}
