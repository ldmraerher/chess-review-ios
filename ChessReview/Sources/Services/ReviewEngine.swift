import Foundation

@MainActor
final class ReviewEngine: ObservableObject {
    @Published var isAnalyzing = false
    @Published var progressCurrent = 0
    @Published var progressTotal = 0
    @Published var liveAnalyzedMoves: [AnalyzedMove] = []
    @Published var liveEval: EngineEval = .start

    @Published var isExploringLive = false
    @Published var exploreEval: EngineEval?
    @Published var exploreLines: [EngineLineInfo] = []

    private var currentTask: Task<Void, Never>?
    private var exploreTask: Task<Void, Never>?
    private let engineQueue = DispatchQueue(label: "com.ldmraerher.chessreview.stockfish", qos: .userInitiated)

    init() {
        engineQueue.async {
            sf_init(2, 32)
        }
    }

    func configure(threads: Int, hashMB: Int = 32) {
        engineQueue.async {
            sf_configure(Int32(threads), Int32(hashMB))
        }
    }

    func cancelAnalysis() {
        currentTask?.cancel()
        currentTask = nil
        sf_stop()
        isAnalyzing = false
    }

    func cancelExplore() {
        exploreTask?.cancel()
        exploreTask = nil
        isExploringLive = false
    }

    func analyzePositionLive(fen: String, depth: Int = 14, multiPV: Int = 3) {
        exploreTask?.cancel()
        isExploringLive = true
        exploreTask = Task {
            let result = await runStockfish(fen: fen, depth: depth, movetimeMs: 900, multiPV: multiPV)
            if Task.isCancelled { return }
            let pos = ChessPosition(fen: fen)
            if result.isTerminal {
                let eval = EngineEval(
                    whiteCP: result.isCheckmate ? (pos.sideToMove == .white ? -30000 : 30000) : 0,
                    isMate: result.isCheckmate,
                    mateWhite: result.isCheckmate ? (pos.sideToMove == .white ? -1 : 1) : 0
                )
                self.exploreEval = eval
                self.exploreLines = []
                self.isExploringLive = false
                return
            }
            let lines = Self.extractLines(from: result, position: pos)
            self.exploreLines = lines
            self.exploreEval = lines.first?.eval ?? self.exploreEval
            self.isExploringLive = false
        }
    }

    func reviewGame(record: ChessGameRecord, depth: Int, threads: Int, isTR: Bool = true) async -> GameReviewReport? {
        cancelAnalysis()
        guard let parsed = PGNParser.parse(pgn: record.pgn), !parsed.steps.isEmpty else {
            return nil
        }

        let steps = parsed.steps
        isAnalyzing = true
        progressCurrent = 0
        progressTotal = steps.count
        liveAnalyzedMoves = []
        liveEval = .start

        let task = Task<GameReviewReport?, Never> {
            await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
                engineQueue.async {
                    sf_configure(Int32(threads), 32)
                    sf_new_game()
                    cont.resume()
                }
            }

            if Task.isCancelled { return nil }

            let startPos = ChessPosition(fen: parsed.startFEN)
            let startRaw = await runStockfish(fen: parsed.startFEN, depth: depth, movetimeMs: 1200, multiPV: 3)
            if Task.isCancelled { return nil }
            var currentPosLines = Self.extractLines(from: startRaw, position: startPos)
            var currentEval = currentPosLines.first?.eval ?? .start

            var analyzed: [AnalyzedMove] = []
            analyzed.reserveCapacity(steps.count)

            var uciHistory: [String] = []
            var latestOpeningName = record.openingName

            for (idx, step) in steps.enumerated() {
                if Task.isCancelled { return nil }

                uciHistory.append(step.move.uci)
                let matchedOpening = OpeningBook.match(uciMoves: uciHistory)
                if let mo = matchedOpening {
                    latestOpeningName = mo.name
                }

                let posBefore = ChessPosition(fen: step.fenBefore)
                let posAfter = ChessPosition(fen: step.fenAfter)

                let isEarlyBook = (idx < 8) && (matchedOpening != nil)
                let stepDepth = isEarlyBook ? min(depth, 9) : depth
                let stepTime = isEarlyBook ? 300 : 1200

                let afterRaw = await runStockfish(fen: step.fenAfter, depth: stepDepth, movetimeMs: stepTime, multiPV: 3)
                if Task.isCancelled { return nil }

                let afterLines: [EngineLineInfo]
                let evalAfter: EngineEval

                if afterRaw.isTerminal {
                    afterLines = []
                    if afterRaw.isCheckmate {
                        let winnerIsWhite = (step.color == .white)
                        evalAfter = EngineEval(
                            whiteCP: winnerIsWhite ? 30000 : -30000,
                            isMate: true,
                            mateWhite: winnerIsWhite ? 1 : -1
                        )
                    } else {
                        evalAfter = EngineEval(whiteCP: 0, isMate: false, mateWhite: 0)
                    }
                } else {
                    afterLines = Self.extractLines(from: afterRaw, position: posAfter)
                    evalAfter = afterLines.first?.eval ?? currentEval
                }

                let bestLine = currentPosLines.first
                let secondLine = currentPosLines.count > 1 ? currentPosLines[1] : nil

                let bestMoveUCI = bestLine?.bestMoveUCI ?? step.move.uci
                let bestMoveSAN: String
                if let (_, bm) = posBefore.applying(uci: bestMoveUCI) {
                    bestMoveSAN = posBefore.san(for: bm)
                } else {
                    bestMoveSAN = step.san
                }

                let evalBefore = currentEval
                let winBefore = evalBefore.winProbability(for: step.color)
                let winAfter = evalAfter.winProbability(for: step.color)
                let winBest = bestLine?.eval.winProbability(for: step.color) ?? winBefore
                let winSecond = secondLine?.eval.winProbability(for: step.color) ?? winBest

                let refWin = max(winBefore, winBest)
                let winLoss = max(0.0, refWin - winAfter)
                let acc = Self.moveAccuracy(winLoss: winLoss)

                let matBefore = posBefore.materialCount(for: step.color) - posBefore.materialCount(for: step.color.opposite)
                let matAfter = posAfter.materialCount(for: step.color) - posAfter.materialCount(for: step.color.opposite)
                let sacrificed = (matAfter <= matBefore - 2) && (winBefore < 88.0)

                let isBook = (idx < 14) && (matchedOpening != nil) && (winLoss <= 2.5)
                let playedBest = (step.move.uci == bestMoveUCI) || (winLoss <= 0.45)
                let onlyGoodMove = (secondLine != nil) && ((winBest - winSecond) >= 12.0) && (winBest >= 20.0 && winBest <= 88.0)

                let cls = Self.classify(
                    isBook: isBook,
                    winLoss: winLoss,
                    playedBest: playedBest,
                    onlyGoodMove: onlyGoodMove,
                    sacrificed: sacrificed,
                    deliveredMate: (evalAfter.isMate && ((step.color == .white && evalAfter.mateWhite > 0) || (step.color == .black && evalAfter.mateWhite < 0)))
                )

                let comment = Self.makeComment(
                    san: step.san,
                    bestSAN: bestMoveSAN,
                    cls: cls,
                    evalBefore: evalBefore,
                    evalAfter: evalAfter,
                    openingName: matchedOpening?.name,
                    isTR: isTR
                )

                let item = AnalyzedMove(
                    ply: step.ply,
                    color: step.color,
                    moveNumber: step.moveNumber,
                    san: step.san,
                    uci: step.move.uci,
                    fromSquare: step.move.from,
                    toSquare: step.move.to,
                    fenBefore: step.fenBefore,
                    fenAfter: step.fenAfter,
                    clockText: step.clockText,
                    evalBefore: evalBefore,
                    evalAfter: evalAfter,
                    bestMoveUCI: bestMoveUCI,
                    bestMoveSAN: bestMoveSAN,
                    bestLineUCI: bestLine?.pvUCI ?? [bestMoveUCI],
                    bestLineSAN: bestLine?.pvSAN ?? [bestMoveSAN],
                    topLines: currentPosLines,
                    winPctLoss: winLoss,
                    accuracy: acc,
                    classification: cls,
                    commentTR: comment,
                    openingName: matchedOpening?.name
                )

                analyzed.append(item)
                self.liveAnalyzedMoves = analyzed
                self.progressCurrent = idx + 1
                self.liveEval = evalAfter

                currentPosLines = afterLines
                currentEval = evalAfter
            }

            let wStats = Self.computeSideStats(moves: analyzed.filter { $0.color == .white })
            let bStats = Self.computeSideStats(moves: analyzed.filter { $0.color == .black })

            return GameReviewReport(
                depth: depth,
                whiteStats: wStats,
                blackStats: bStats,
                analyzedMoves: analyzed,
                openingName: latestOpeningName,
                completedAt: Date()
            )
        }

        currentTask = Task { _ = await task.value }
        let report = await task.value
        isAnalyzing = false
        return report
    }

    private func runStockfish(fen: String, depth: Int, movetimeMs: Int, multiPV: Int) async -> SFAnalysisResult {
        await withCheckedContinuation { continuation in
            engineQueue.async {
                let res = fen.withCString { cstr in
                    sf_analyze_fen(cstr, Int32(depth), Int32(movetimeMs), Int32(multiPV))
                }
                continuation.resume(returning: res)
            }
        }
    }

    private static func extractLines(from res: SFAnalysisResult, position: ChessPosition) -> [EngineLineInfo] {
        guard res.ok, res.lineCount > 0 else { return [] }
        let rawLines = [res.lines.0, res.lines.1, res.lines.2, res.lines.3, res.lines.4]
        var out: [EngineLineInfo] = []

        for i in 0..<min(Int(res.lineCount), rawLines.count) {
            let raw = rawLines[i]
            let bestUCI = withUnsafeBytes(of: raw.bestMove) { buf -> String in
                let ptr = buf.baseAddress!.assumingMemoryBound(to: CChar.self)
                return String(cString: ptr)
            }
            let pvStr = withUnsafeBytes(of: raw.pv) { buf -> String in
                let ptr = buf.baseAddress!.assumingMemoryBound(to: CChar.self)
                return String(cString: ptr)
            }
            let pvUCIs = pvStr.split(separator: " ").map(String.init).filter { !$0.isEmpty }
            let pvSANs = position.sanLine(fromUCI: pvUCIs)

            let stmIsWhite = (position.sideToMove == .white)
            let whiteCP = stmIsWhite ? Int(raw.scoreCP) : -Int(raw.scoreCP)
            let mateWhite = raw.isMate ? (stmIsWhite ? Int(raw.mateIn) : -Int(raw.mateIn)) : 0
            let eval = EngineEval(whiteCP: whiteCP, isMate: raw.isMate, mateWhite: mateWhite)

            out.append(EngineLineInfo(
                rank: i + 1,
                bestMoveUCI: bestUCI,
                pvUCI: pvUCIs.isEmpty ? [bestUCI] : pvUCIs,
                pvSAN: pvSANs.isEmpty ? [bestUCI] : pvSANs,
                eval: eval
            ))
        }
        return out
    }

    private static func moveAccuracy(winLoss: Double) -> Double {
        let wl = max(0.0, winLoss)
        let acc = 103.1668 * exp(-0.04354 * wl) - 3.1669
        return min(100.0, max(0.0, acc))
    }

    private static func classify(
        isBook: Bool,
        winLoss: Double,
        playedBest: Bool,
        onlyGoodMove: Bool,
        sacrificed: Bool,
        deliveredMate: Bool
    ) -> MoveClassification {
        if isBook { return .book }
        if deliveredMate { return playedBest ? .best : .excellent }
        if sacrificed && winLoss <= 2.2 { return .brilliant }
        if playedBest && onlyGoodMove { return .great }
        if playedBest || winLoss <= 0.5 { return .best }
        if winLoss <= 2.0 { return .excellent }
        if winLoss <= 5.0 { return .good }
        if winLoss <= 10.0 { return .inaccuracy }
        if winLoss <= 20.0 { return .mistake }
        return .blunder
    }

    private static func computeSideStats(moves: [AnalyzedMove]) -> SideReviewStats {
        var counts: [String: Int] = [:]
        for cls in MoveClassification.allCases { counts[cls.rawValue] = 0 }
        var sumAcc = 0.0
        for m in moves {
            counts[m.classification.rawValue, default: 0] += 1
            sumAcc += m.accuracy
        }
        let avg = moves.isEmpty ? 0.0 : (sumAcc / Double(moves.count))
        return SideReviewStats(accuracy: avg, counts: counts)
    }

    private static func makeComment(
        san: String,
        bestSAN: String,
        cls: MoveClassification,
        evalBefore: EngineEval,
        evalAfter: EngineEval,
        openingName: String?,
        isTR: Bool
    ) -> String {
        if !isTR {
            switch cls {
            case .book:
                if let op = openingName { return "\(san) is a book move (\(op))." }
                return "\(san) is a known opening move."
            case .brilliant:
                return "\(san)!! Brilliant sacrifice that keeps the advantage."
            case .great:
                return "\(san)! Great move — the only move that holds the position."
            case .best:
                return "\(san) is the best move."
            case .excellent:
                return "\(san) is an excellent move."
            case .good:
                return "\(san) is solid (\(bestSAN) was slightly stronger)."
            case .inaccuracy:
                return "\(san)?! is an inaccuracy — \(bestSAN) was better (\(evalBefore.formattedLabel) -> \(evalAfter.formattedLabel))."
            case .mistake:
                return "\(san)? is a mistake — \(bestSAN) was best (\(evalBefore.formattedLabel) -> \(evalAfter.formattedLabel))."
            case .blunder:
                return "\(san)?? is a blunder — \(bestSAN) was much better (\(evalBefore.formattedLabel) -> \(evalAfter.formattedLabel))."
            }
        }
        switch cls {
        case .book:
            if let op = openingName { return "\(san) teori hamlesi (\(op))." }
            return "\(san) bilinen bir açılış hamlesi."
        case .brilliant:
            return "\(san)!! Parlak fedakârlık — üstünlüğü koruyan yaratıcı hamle."
        case .great:
            return "\(san)! Harika — konumu tutan tek kritik hamle."
        case .best:
            return "\(san) motorun seçtiği en iyi hamle."
        case .excellent:
            return "\(san) çok güçlü bir hamle."
        case .good:
            return "\(san) sağlam bir hamle (\(bestSAN) biraz daha iyiydi)."
        case .inaccuracy:
            return "\(san)?! küçük bir kusur — en iyi devam \(bestSAN) idi (\(evalBefore.formattedLabel) → \(evalAfter.formattedLabel))."
        case .mistake:
            return "\(san)? hata — \(bestSAN) oynanmalıydı (\(evalBefore.formattedLabel) → \(evalAfter.formattedLabel))."
        case .blunder:
            return "\(san)?? büyük hata! \(bestSAN) çok daha iyiydi (\(evalBefore.formattedLabel) → \(evalAfter.formattedLabel))."
        }
    }
}
