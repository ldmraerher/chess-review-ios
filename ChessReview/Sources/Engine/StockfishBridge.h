#ifndef STOCKFISH_BRIDGE_H
#define STOCKFISH_BRIDGE_H

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define SF_MAX_PV 5
#define SF_PV_STR_LEN 512

typedef struct {
    char bestMove[16];
    char pv[SF_PV_STR_LEN];
    int32_t depth;
    int32_t scoreCP;
    bool isMate;
    int32_t mateIn;
    bool valid;
} SFLineResult;

typedef struct {
    SFLineResult lines[SF_MAX_PV];
    int32_t lineCount;
    bool isTerminal;
    bool isCheckmate;
    bool isStalemate;
    bool cancelled;
    bool ok;
} SFAnalysisResult;

void sf_init(int threads, int hashMB);
void sf_configure(int threads, int hashMB);
void sf_new_game(void);
void sf_stop(void);
bool sf_fen_legal(const char *fen);
SFAnalysisResult sf_analyze_fen(const char *fen, int depth, int movetimeMs, int multipv);

#ifdef __cplusplus
}
#endif

#endif
