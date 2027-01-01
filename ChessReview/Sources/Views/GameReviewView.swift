import SwiftUI

struct GameReviewView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: AppStore

    let initialRecord: ChessGameRecord

    @State private var currentPlyIndex: Int = -1
    @State private var flipped: Bool = false
    @State private var showSummarySheet: Bool = false
    @State private var showBestArrow: Bool = true
    @State private var copiedToast: String? = nil

    // Sub-modes: Follow-Up, Retry, Explore
    @State private var followUpMovesUCI: [String] = []
    @State private var followUpIndex: Int = 0

    @State private var retryTargetPly: Int? = nil
    @State private var retryFeedback: RetryState = .none
    @State private var retryHintSquare: Int? = nil

    @State private var customMoves: [(pos: ChessPosition, move: ChessMove, san: String)] = []
    @State private var playbackTask: Task<Void, Never>? = nil
    @State private var steppingTargetPly: Int? = nil
    @State private var lastStepDirection: Int = 1
    @State private var followUpTask: Task<Void, Never>? = nil
    @State private var isPlayingFollowUp: Bool = false

    private enum RetryState {
        case none, waiting, correct(String), wrong(String)
    }

    private var t: L10n { store.l10n }

    private var record: ChessGameRecord {
        store.games.first(where: { $0.id == initialRecord.id }) ?? initialRecord
    }

    private var parsedGame: ParsedPGNGame? {
        PGNParser.parse(pgn: record.pgn)
    }

    private var analyzedMoves: [AnalyzedMove] {
        if let report = record.review { return report.analyzedMoves }
        if store.reviewEngine.isAnalyzing { return store.reviewEngine.liveAnalyzedMoves }
        return []
    }

    private var totalPlies: Int {
        parsedGame?.steps.count ?? 0
    }

    private var isInFollowUpMode: Bool {
        !followUpMovesUCI.isEmpty && followUpIndex > 0
    }

    private var isInRetryMode: Bool {
        retryTargetPly != nil
    }

    private var isInExploreMode: Bool {
        !customMoves.isEmpty && !isInRetryMode
    }

    private var currentAnalyzedMove: AnalyzedMove? {
        guard currentPlyIndex >= 0 && currentPlyIndex < analyzedMoves.count else { return nil }
        return analyzedMoves[currentPlyIndex]
    }

    private var baseGamePosition: ChessPosition {
        if currentPlyIndex < 0 { return ChessPosition(fen: record.initialFEN) }
        if let steps = parsedGame?.steps, currentPlyIndex < steps.count {
            return ChessPosition(fen: steps[currentPlyIndex].fenAfter)
        }
        return ChessPosition(fen: record.initialFEN)
    }

    private var displayedPosition: ChessPosition {
        if let rPly = retryTargetPly, rPly < analyzedMoves.count {
            if let last = customMoves.last { return last.pos }
            return ChessPosition(fen: analyzedMoves[rPly].fenBefore)
        }
        if isInExploreMode, let last = customMoves.last {
            return last.pos
        }
        if isInFollowUpMode {
            let startPos = currentAnalyzedMove.map { ChessPosition(fen: $0.fenBefore) } ?? baseGamePosition
            var pos = startPos
            for i in 0..<min(followUpIndex, followUpMovesUCI.count) {
                if let (next, _) = pos.applying(uci: followUpMovesUCI[i]) {
                    pos = next
                } else {
                    break
                }
            }
            return pos
        }
        return baseGamePosition
    }

    private var currentEval: EngineEval {
        if isInExploreMode || isInRetryMode {
            return store.reviewEngine.exploreEval ?? currentAnalyzedMove?.evalAfter ?? .start
        }
        if isInFollowUpMode {
            return store.reviewEngine.exploreEval ?? currentAnalyzedMove?.topLines.first?.eval ?? currentAnalyzedMove?.evalBefore ?? .start
        }
        return currentAnalyzedMove?.evalAfter ?? .start
    }

    private var activeLastMove: ChessMove? {
        if isInRetryMode { return customMoves.last?.move }
        if isInExploreMode { return customMoves.last?.move }
        if isInFollowUpMode, followUpIndex > 0 {
            return ChessMove(uci: followUpMovesUCI[followUpIndex - 1])
        }
        if currentPlyIndex >= 0, let steps = parsedGame?.steps, currentPlyIndex < steps.count {
            return steps[currentPlyIndex].move
        }
        return nil
    }

    private var activeArrows: [BoardArrow] {
        var list: [BoardArrow] = []
        if isInRetryMode {
            if case .correct = retryFeedback, let last = customMoves.last?.move {
                list.append(BoardArrow(from: last.from, to: last.to, color: Color(red: 0.51, green: 0.71, blue: 0.30)))
            }
            return list
        }
        if isInExploreMode {
            if let top = store.reviewEngine.exploreLines.first, let m = ChessMove(uci: top.bestMoveUCI) {
                list.append(BoardArrow(from: m.from, to: m.to, color: Color(red: 0.21, green: 0.58, blue: 0.91)))
            }
            return list
        }
        if isInFollowUpMode {
            if followUpIndex < followUpMovesUCI.count, let nextMove = ChessMove(uci: followUpMovesUCI[followUpIndex]) {
                list.append(BoardArrow(from: nextMove.from, to: nextMove.to, color: Color(red: 0.21, green: 0.58, blue: 0.91)))
            }
            return list
        }
        if showBestArrow, let am = currentAnalyzedMove, am.classification != .best && am.classification != .book {
            if let bm = ChessMove(uci: am.bestMoveUCI), bm.uci != am.uci {
                list.append(BoardArrow(from: bm.from, to: bm.to, color: Color(red: 0.51, green: 0.71, blue: 0.30)))
            }
        }
        return list
    }

    private var nextKeyMomentPly: Int? {
        guard !analyzedMoves.isEmpty else { return nil }
        let start = currentPlyIndex + 1
        guard start < analyzedMoves.count else { return nil }
        for i in start..<analyzedMoves.count {
            let cls = analyzedMoves[i].classification
            if cls == .brilliant || cls == .great || cls == .inaccuracy || cls == .missed || cls == .mistake || cls == .blunder {
                return i
            }
        }
        if !store.reviewEngine.isAnalyzing && currentPlyIndex < totalPlies - 1 {
            return totalPlies - 1
        }
        return nil
    }

    var body: some View {
        ZStack {
            Color(red: 0.118, green: 0.114, blue: 0.106).ignoresSafeArea()

            GeometryReader { screen in
                let boardSide = min(screen.size.width - 34, screen.size.height * 0.50)

                VStack(spacing: 8) {
                    topHeaderBar

                    if store.reviewEngine.isAnalyzing {
                        analysisProgressBanner
                    }

                    VStack(spacing: 5) {
                        playerRow(isTop: true)

                        HStack(spacing: 6) {
                            EvalBarView(eval: currentEval, flipped: flipped, height: boardSide)
                            ChessBoardView(
                                boardSize: boardSide,
                                position: displayedPosition,
                                theme: store.boardTheme,
                                flipped: flipped,
                                lastMove: activeLastMove,
                                badgeSquare: (!isInExploreMode && !isInFollowUpMode && !isInRetryMode) ? currentAnalyzedMove?.toSquare : nil,
                                badgeClassification: (!isInExploreMode && !isInFollowUpMode && !isInRetryMode) ? currentAnalyzedMove?.classification : nil,
                                hintSquare: retryHintSquare,
                                arrows: activeArrows,
                                interactiveEnabled: true,
                                animationDuration: store.playbackSpeed.glideDurationSeconds,
                                shouldAnimateLastMove: lastStepDirection >= 0 || isInFollowUpMode || isInExploreMode || isInRetryMode,
                                onUserMove: handleBoardMove
                            )
                        }

                        playerRow(isTop: false)
                    }
                    .padding(.horizontal, 6)

                    coachBannerCard
                        .padding(.horizontal, 10)

                    moveRibbonStrip
                        .padding(.horizontal, 10)

                    Spacer(minLength: 0)

                    bottomActionBar
                }
            }

            if let toast = copiedToast {
                VStack {
                    Spacer()
                    Text(toast)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(Color(red: 0.51, green: 0.71, blue: 0.30))
                        .cornerRadius(20)
                        .padding(.bottom, 76)
                }
                .transition(.opacity)
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showSummarySheet) {
            ReviewSummarySheet(
                record: record,
                parsedGame: parsedGame,
                analyzedMoves: analyzedMoves,
                currentPlyIndex: currentPlyIndex,
                t: t,
                onSelectPly: { ply in
                    showSummarySheet = false
                    exitSubModes()
                    navigateStepByStep(to: ply)
                }
            )
        }
        .onAppear {
            autoFlipForSavedUser()
            if record.review == nil && !store.reviewEngine.isAnalyzing {
                store.openAndAnalyze(game: record)
            }
        }
        .onDisappear {
            cancelPlayback()
            store.reviewEngine.cancelExplore()
        }
    }

    // MARK: - Header

    private var topHeaderBar: some View {
        HStack(spacing: 10) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 34, height: 34)
                    .background(Color.white.opacity(0.09))
                    .clipShape(Circle())
            }

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(t.gameReviewTitle)
                        .font(.headline.weight(.bold))
                        .foregroundColor(.white)
                    Text("SF19")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundColor(.black)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Color(red: 0.51, green: 0.71, blue: 0.30))
                        .cornerRadius(4)
                }
                if let op = record.review?.openingName ?? record.openingName {
                    Text(op)
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.65))
                        .lineLimit(1)
                }
            }

            Spacer()

            Button {
                showSummarySheet = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.system(size: 12, weight: .bold))
                    Text(t.isTR ? "Özet" : "Summary")
                        .font(.caption.weight(.bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.11))
                .cornerRadius(8)
            }

            Menu {
                Button {
                    UIPasteboard.general.string = record.pgn
                    showToast(t.pgnCopied)
                } label: {
                    Label(t.copyPGN, systemImage: "doc.on.doc")
                }
                Button {
                    UIPasteboard.general.string = displayedPosition.toFEN()
                    showToast(t.fenCopied)
                } label: {
                    Label(t.copyFEN, systemImage: "square.grid.3x3")
                }
                Button {
                    showBestArrow.toggle()
                } label: {
                    Label(showBestArrow ? t.hideBestArrow : t.showBestArrow, systemImage: "arrow.up.right")
                }
                Button {
                    currentPlyIndex = -1
                    exitSubModes()
                    store.reanalyze(game: record)
                } label: {
                    Label("\(t.reanalyze) (D\(store.analysisDepth))", systemImage: "arrow.clockwise")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 20))
                    .foregroundColor(.white.opacity(0.85))
                    .frame(width: 32, height: 32)
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 2)
    }

    private var analysisProgressBanner: some View {
        let total = max(1, store.reviewEngine.progressTotal)
        let cur = store.reviewEngine.progressCurrent
        return HStack(spacing: 8) {
            ProgressView()
                .tint(Color(red: 0.51, green: 0.71, blue: 0.30))
                .scaleEffect(0.75)
            Text(t.isTR ? "Analiz: \(cur)/\(total)" : "Analyzing: \(cur)/\(total)")
                .font(.caption2.weight(.semibold))
                .foregroundColor(.white.opacity(0.85))
            ProgressView(value: Double(cur), total: Double(total))
                .tint(Color(red: 0.51, green: 0.71, blue: 0.30))
            Button(t.stop) {
                store.reviewEngine.cancelAnalysis()
            }
            .font(.caption2.weight(.bold))
            .foregroundColor(.orange)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Color.white.opacity(0.06))
        .cornerRadius(8)
        .padding(.horizontal, 10)
    }

    // MARK: - Player Row

    private func playerRow(isTop: Bool) -> some View {
        let color: PieceColor = isTop ? (flipped ? .white : .black) : (flipped ? .black : .white)
        let name = (color == .white) ? record.whiteName : record.blackName
        let elo = (color == .white) ? record.whiteRating : record.blackRating
        let capInfo = displayedPosition.capturedPieces()
        let captured = (color == .white) ? capInfo.whiteCaptured : capInfo.blackCaptured
        let adv = (color == .white) ? capInfo.whiteAdvantage : -capInfo.whiteAdvantage
        let clock = clockFor(color: color)

        let isTurnToMove = (displayedPosition.sideToMove == color)
        return HStack(spacing: 7) {
            ZStack {
                RoundedRectangle(cornerRadius: 4)
                    .fill(color == .white ? Color.white : Color(red: 0.24, green: 0.23, blue: 0.21))
                    .frame(width: 16, height: 16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(isTurnToMove ? Color(red: 0.51, green: 0.71, blue: 0.30) : Color.white.opacity(0.25), lineWidth: isTurnToMove ? 2 : 1)
                    )
            }

            Text(name)
                .font(.caption.weight(.bold))
                .foregroundColor(.white)
                .lineLimit(1)

            if let elo = elo {
                Text("(\(elo))")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.55))
            }

            if !captured.isEmpty {
                Text(captured.prefix(6).map { symbolUnicode($0) }.joined() + (adv > 0 ? " +\(adv)" : ""))
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.75))
                    .lineLimit(1)
            }

            Spacer()

            if let clk = clock {
                Text(clk)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.9))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Color.white.opacity(0.10))
                    .cornerRadius(5)
            }
        }
        .padding(.horizontal, 4)
    }

    // MARK: - Modern Coach Card

    @ViewBuilder
    private var coachBannerCard: some View {
        if isInRetryMode {
            let promptText: String = {
                switch retryFeedback {
                case .none, .waiting: return t.retryPrompt
                case .correct(let s): return "\(s) — \(t.retryCorrect)"
                case .wrong(let s): return "\(s) — \(t.retryWrong)"
                }
            }()
            let accent: Color = {
                switch retryFeedback {
                case .correct: return Color(red: 0.51, green: 0.71, blue: 0.30)
                case .wrong: return Color(red: 0.90, green: 0.57, blue: 0.17)
                default: return Color(red: 0.21, green: 0.58, blue: 0.91)
                }
            }()

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "target")
                        .foregroundColor(accent)
                        .font(.title3)
                    Text(promptText)
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.white)
                    Spacer()
                }
                HStack(spacing: 8) {
                    if let rPly = retryTargetPly, rPly < analyzedMoves.count,
                       let bm = ChessMove(uci: analyzedMoves[rPly].bestMoveUCI) {
                        Button {
                            retryHintSquare = bm.from
                        } label: {
                            Label(t.hintBtn, systemImage: "lightbulb.fill")
                                .font(.caption2.weight(.bold))
                                .foregroundColor(.black)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color(red: 0.97, green: 0.78, blue: 0.19))
                                .cornerRadius(7)
                        }
                    }
                    if case .correct = retryFeedback, let rPly = retryTargetPly, rPly < analyzedMoves.count {
                        let am = analyzedMoves[rPly]
                        Button {
                            exitSubModes()
                            followUpMovesUCI = am.bestLineUCI
                            followUpIndex = 1
                        } label: {
                            Label(t.showFollowUp, systemImage: "play.circle.fill")
                                .font(.caption2.weight(.bold))
                                .foregroundColor(.black)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color(red: 0.51, green: 0.71, blue: 0.30))
                                .cornerRadius(7)
                        }
                    }
                    Spacer()
                    Button(t.backToGame) {
                        exitSubModes()
                    }
                    .font(.caption2.weight(.bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.14))
                    .cornerRadius(7)
                }
            }
            .padding(10)
            .background(Color(red: 0.17, green: 0.165, blue: 0.155))
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(accent.opacity(0.55), lineWidth: 1))
        } else if isInExploreMode {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "flask.fill").foregroundColor(.cyan)
                    Text(t.exploreMode).font(.caption.weight(.bold)).foregroundColor(.white)
                    Spacer()
                    Button(t.undo) { undoCustomMove() }
                        .font(.caption2.weight(.bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Color.white.opacity(0.14)).cornerRadius(6)
                    Button(t.backToGame) { exitSubModes() }
                        .font(.caption2.weight(.bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Color(red: 0.51, green: 0.71, blue: 0.30)).cornerRadius(6)
                }
                if store.reviewEngine.isExploringLive {
                    Text(t.calculating).font(.caption2).foregroundColor(.white.opacity(0.7))
                } else {
                    ForEach(store.reviewEngine.exploreLines.prefix(2)) { line in
                        HStack(spacing: 6) {
                            Text(line.eval.formattedLabel)
                                .font(.caption2.weight(.bold).monospaced())
                                .foregroundColor(.black)
                                .padding(.horizontal, 5).padding(.vertical, 2)
                                .background(Color.white.opacity(0.9)).cornerRadius(4)
                            Text(line.pvSAN.prefix(6).joined(separator: " "))
                                .font(.caption2.monospaced())
                                .foregroundColor(.white.opacity(0.85))
                                .lineLimit(1)
                        }
                    }
                }
            }
            .padding(10)
            .background(Color(red: 0.16, green: 0.21, blue: 0.26))
            .cornerRadius(12)
        } else if isInFollowUpMode {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "sparkles").foregroundColor(Color(red: 0.51, green: 0.71, blue: 0.30))
                    Text("\(t.followUpMode) (\(followUpIndex)/\(followUpMovesUCI.count))")
                        .font(.caption.weight(.bold)).foregroundColor(.white)
                    Spacer()
                    Button {
                        toggleFollowUpAutoPlay()
                    } label: {
                        Image(systemName: isPlayingFollowUp ? "pause.fill" : "play.fill")
                            .foregroundColor(.white)
                            .padding(5).background(Color.white.opacity(0.14)).cornerRadius(6)
                    }
                    Button {
                        stopFollowUpAutoPlay()
                        if followUpIndex > 1 { followUpIndex -= 1 } else { exitSubModes() }
                    } label: {
                        Image(systemName: "chevron.left").foregroundColor(.white)
                            .padding(5).background(Color.white.opacity(0.14)).cornerRadius(6)
                    }
                    Button {
                        stopFollowUpAutoPlay()
                        if followUpIndex < followUpMovesUCI.count { followUpIndex += 1 }
                    } label: {
                        Image(systemName: "chevron.right")
                            .foregroundColor(followUpIndex >= followUpMovesUCI.count ? .white.opacity(0.3) : .white)
                            .padding(5).background(Color.white.opacity(0.14)).cornerRadius(6)
                    }
                    .disabled(followUpIndex >= followUpMovesUCI.count)
                    Button(t.backToGame) { exitSubModes() }
                        .font(.caption2.weight(.bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Color(red: 0.51, green: 0.71, blue: 0.30)).cornerRadius(6)
                }
                if let am = currentAnalyzedMove {
                    Text("\(t.bestLineLabel): \(am.bestLineSAN.prefix(6).joined(separator: " "))")
                        .font(.caption2.monospaced())
                        .foregroundColor(.white.opacity(0.8))
                        .lineLimit(1)
                }
            }
            .padding(10)
            .background(Color(red: 0.17, green: 0.22, blue: 0.16))
            .cornerRadius(12)
        } else if let am = currentAnalyzedMove {
            let canRetry = (am.classification == .inaccuracy || am.classification == .missed || am.classification == .mistake || am.classification == .blunder)
            let coachContent = VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 8) {
                    Text(am.classification.badgeText)
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .frame(width: 28, height: 28)
                        .background(am.classification.color)
                        .clipShape(Circle())
                        .shadow(color: am.classification.color.opacity(0.45), radius: 4)

                    Text("\(am.moveNumber).\(am.color == .black ? ".." : "") \(am.san) · \(am.classification.title(isTR: t.isTR))")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.white)

                    Spacer()

                    Text("\(am.evalBefore.formattedLabel) → \(am.evalAfter.formattedLabel)")
                        .font(.caption2.weight(.bold).monospaced())
                        .foregroundColor(.white.opacity(0.85))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.white.opacity(0.09))
                        .cornerRadius(5)
                }

                Text(am.commentTR)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.92))
                    .fixedSize(horizontal: false, vertical: true)

                if let oppPlan = am.opponentPlan, !oppPlan.isEmpty {
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption2)
                            .foregroundColor(Color(red: 0.95, green: 0.52, blue: 0.22))
                            .padding(.top, 2)
                        Text(oppPlan)
                            .font(.caption2)
                            .foregroundColor(Color(red: 1.0, green: 0.86, blue: 0.72))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(7)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(red: 0.90, green: 0.45, blue: 0.17).opacity(0.14))
                    .cornerRadius(8)
                }

                if let better = am.betterIdea, !better.isEmpty {
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.caption2)
                            .foregroundColor(Color(red: 0.51, green: 0.71, blue: 0.30))
                            .padding(.top, 2)
                        Text(better)
                            .font(.caption2)
                            .foregroundColor(Color(red: 0.85, green: 0.95, blue: 0.75))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(7)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(red: 0.51, green: 0.71, blue: 0.30).opacity(0.14))
                    .cornerRadius(8)
                }

                if canRetry || (!am.bestLineUCI.isEmpty && am.classification != .book) {
                    HStack(spacing: 8) {
                        if canRetry {
                            Button {
                                cancelPlayback()
                                retryTargetPly = am.ply
                                retryFeedback = .waiting
                                retryHintSquare = nil
                                customMoves = []
                            } label: {
                                Label(t.retryMove, systemImage: "arrow.uturn.backward.circle.fill")
                                    .font(.caption2.weight(.bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color(red: 0.21, green: 0.58, blue: 0.91))
                                    .cornerRadius(7)
                            }
                        }

                        if !am.bestLineUCI.isEmpty && am.classification != .book {
                            Button {
                                cancelPlayback()
                                followUpMovesUCI = am.bestLineUCI
                                followUpIndex = 1
                                toggleFollowUpAutoPlay()
                            } label: {
                                Label(t.showFollowUp, systemImage: "play.circle.fill")
                                    .font(.caption2.weight(.bold))
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color(red: 0.51, green: 0.71, blue: 0.30))
                                    .cornerRadius(7)
                            }
                        }
                        Spacer()
                    }
                }
            }

            ViewThatFits(in: .vertical) {
                coachContent
                ScrollView(.vertical, showsIndicators: false) {
                    coachContent
                }
                .frame(maxHeight: 155)
            }
            .padding(10)
            .background(Color(red: 0.175, green: 0.170, blue: 0.160))
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(am.classification.color.opacity(0.45), lineWidth: 1))
        } else {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundColor(Color(red: 0.51, green: 0.71, blue: 0.30))
                Text(t.startPosHint)
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.78))
                Spacer()
            }
            .padding(10)
            .background(Color(red: 0.175, green: 0.170, blue: 0.160))
            .cornerRadius(12)
        }
    }

    // MARK: - Auto-Scrolling Horizontal Move Strip

    private var moveRibbonStrip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 6) {
                    if let steps = parsedGame?.steps {
                        ForEach(steps, id: \.ply) { step in
                            let am = step.ply < analyzedMoves.count ? analyzedMoves[step.ply] : nil
                            let selected = (currentPlyIndex == step.ply)
                            Button {
                                exitSubModes()
                                navigateStepByStep(to: step.ply)
                            } label: {
                                HStack(spacing: 4) {
                                    if step.color == .white {
                                        Text("\(step.moveNumber).")
                                            .foregroundColor(.white.opacity(0.45))
                                    }
                                    Text(step.san)
                                        .fontWeight(selected ? .bold : .medium)
                                        .foregroundColor(.white)
                                    if let cls = am?.classification, cls != .good && cls != .excellent {
                                        Text(cls.badgeText)
                                            .font(.system(size: 9, weight: .black))
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 4)
                                            .padding(.vertical, 1)
                                            .background(cls.color)
                                            .cornerRadius(4)
                                    }
                                }
                                .font(.caption)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 6)
                                .background(selected ? Color(red: 0.51, green: 0.71, blue: 0.30).opacity(0.32) : Color.white.opacity(0.06))
                                .cornerRadius(8)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(selected ? Color(red: 0.51, green: 0.71, blue: 0.30) : Color.clear, lineWidth: 1.2)
                                )
                            }
                            .id(step.ply)
                        }
                    }
                }
            }
            .frame(height: 34)
            .onChange(of: currentPlyIndex) { newIdx in
                if newIdx >= 0 {
                    withAnimation(.easeOut(duration: 0.2)) {
                        proxy.scrollTo(newIdx, anchor: .center)
                    }
                }
            }
        }
    }

    // MARK: - Modern Chess.com Bottom Bar

    private var bottomActionBar: some View {
        HStack(spacing: 8) {
            Button {
                flipped.toggle()
            } label: {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white.opacity(0.85))
                    .frame(width: 42, height: 42)
                    .background(Color.white.opacity(0.08))
                    .cornerRadius(10)
            }

            Button {
                stepBackward()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor((currentPlyIndex < 0 && !isInExploreMode && !isInFollowUpMode && !isInRetryMode) ? .white.opacity(0.25) : .white)
                    .frame(width: 44, height: 42)
                    .background(Color.white.opacity(0.08))
                    .cornerRadius(10)
            }
            .disabled(currentPlyIndex < 0 && !isInExploreMode && !isInFollowUpMode && !isInRetryMode)

            // Big Chess.com Green Key-Moments Button
            Button {
                if let activeTarget = steppingTargetPly {
                    cancelPlayback()
                    lastStepDirection = (activeTarget >= currentPlyIndex ? 1 : -1)
                    currentPlyIndex = activeTarget
                } else if let nextKey = nextKeyMomentPly {
                    exitSubModes()
                    navigateStepByStep(to: nextKey)
                } else {
                    showSummarySheet = true
                }
            } label: {
                HStack(spacing: 6) {
                    Text(steppingTargetPly != nil ? t.steppingStatus : (nextKeyMomentPly != nil ? t.nextKeyMoment : t.allMovesDone))
                        .font(.subheadline.weight(.bold))
                        .lineLimit(1)
                    Image(systemName: steppingTargetPly != nil ? "forward.end.fill" : (nextKeyMomentPly != nil ? "chevron.forward.2" : "chart.bar.fill"))
                        .font(.system(size: 13, weight: .bold))
                }
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .frame(height: 42)
                .background(Color(red: 0.51, green: 0.71, blue: 0.30))
                .cornerRadius(10)
            }

            Button {
                stepForward()
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor((currentPlyIndex >= totalPlies - 1 && !isInFollowUpMode) ? .white.opacity(0.25) : .white)
                    .frame(width: 44, height: 42)
                    .background(Color.white.opacity(0.08))
                    .cornerRadius(10)
            }
            .disabled(currentPlyIndex >= totalPlies - 1 && !isInFollowUpMode)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color(red: 0.09, green: 0.085, blue: 0.08))
    }

    // MARK: - Helpers

    private func stepForward() {
        cancelPlayback()
        if isInFollowUpMode {
            if followUpIndex < followUpMovesUCI.count { followUpIndex += 1 }
            return
        }
        exitSubModes()
        lastStepDirection = 1
        if currentPlyIndex < totalPlies - 1 { currentPlyIndex += 1 }
    }

    private func stepBackward() {
        cancelPlayback()
        if isInRetryMode {
            exitSubModes()
            return
        }
        if isInExploreMode {
            undoCustomMove()
            return
        }
        if isInFollowUpMode {
            if followUpIndex > 1 { followUpIndex -= 1 } else { exitSubModes() }
            return
        }
        lastStepDirection = -1
        if currentPlyIndex >= 0 { currentPlyIndex -= 1 }
    }

    private func cancelPlayback() {
        playbackTask?.cancel()
        playbackTask = nil
        steppingTargetPly = nil
        stopFollowUpAutoPlay()
    }

    private func stopFollowUpAutoPlay() {
        followUpTask?.cancel()
        followUpTask = nil
        isPlayingFollowUp = false
    }

    private func toggleFollowUpAutoPlay() {
        if isPlayingFollowUp {
            stopFollowUpAutoPlay()
            return
        }
        guard !followUpMovesUCI.isEmpty else { return }
        if followUpIndex >= followUpMovesUCI.count {
            followUpIndex = 1
        }
        let delayNs = max(UInt64(260_000_000), store.playbackSpeed.stepDelayNanoseconds)
        isPlayingFollowUp = true
        followUpTask = Task { @MainActor in
            while !Task.isCancelled && followUpIndex < followUpMovesUCI.count {
                try? await Task.sleep(nanoseconds: delayNs)
                if Task.isCancelled { break }
                if followUpIndex < followUpMovesUCI.count {
                    followUpIndex += 1
                }
            }
            isPlayingFollowUp = false
        }
    }

    private func navigateStepByStep(to targetPly: Int) {
        cancelPlayback()
        let clamped = max(-1, min(totalPlies - 1, targetPly))
        let glideNs = UInt64(store.playbackSpeed.glideDurationSeconds * 1_000_000_000)
        let rawDelayNs = store.playbackSpeed.stepDelayNanoseconds
        let stepNs = max(rawDelayNs, glideNs > 0 ? glideNs + 150_000_000 : 0)
        if rawDelayNs == 0 || abs(clamped - currentPlyIndex) <= 1 {
            lastStepDirection = (clamped >= currentPlyIndex) ? 1 : -1
            currentPlyIndex = clamped
            return
        }

        steppingTargetPly = clamped
        playbackTask = Task { @MainActor in
            while !Task.isCancelled && currentPlyIndex != clamped {
                let dir = clamped > currentPlyIndex ? 1 : -1
                lastStepDirection = dir
                currentPlyIndex += dir
                if currentPlyIndex == clamped { break }
                try? await Task.sleep(nanoseconds: stepNs)
            }
            steppingTargetPly = nil
            playbackTask = nil
        }
    }

    private func exitSubModes() {
        cancelPlayback()
        followUpMovesUCI = []
        followUpIndex = 0
        retryTargetPly = nil
        retryFeedback = .none
        retryHintSquare = nil
        customMoves = []
        store.reviewEngine.cancelExplore()
    }

    private func undoCustomMove() {
        guard !customMoves.isEmpty else { return }
        customMoves.removeLast()
        if let last = customMoves.last {
            store.reviewEngine.analyzePositionLive(fen: last.pos.toFEN(), depth: max(12, store.analysisDepth - 1), multiPV: 3)
        } else {
            store.reviewEngine.cancelExplore()
        }
    }

    private func handleBoardMove(_ move: ChessMove) {
        if let rPly = retryTargetPly, rPly < analyzedMoves.count {
            let am = analyzedMoves[rPly]
            let posBefore = ChessPosition(fen: am.fenBefore)
            let nextPos = posBefore.applyingUnsafe(move)
            let san = posBefore.san(for: move)
            customMoves = [(nextPos, move, san)]
            retryHintSquare = nil
            if move.uci == am.bestMoveUCI {
                retryFeedback = .correct(san)
            } else {
                retryFeedback = .wrong(san)
            }
            store.reviewEngine.analyzePositionLive(fen: nextPos.toFEN(), depth: max(12, store.analysisDepth - 1), multiPV: 3)
            return
        }

        if isInFollowUpMode {
            followUpMovesUCI = []
            followUpIndex = 0
        }
        let posBefore = displayedPosition
        let nextPos = posBefore.applyingUnsafe(move)
        let san = posBefore.san(for: move)
        customMoves.append((nextPos, move, san))
        store.reviewEngine.analyzePositionLive(fen: nextPos.toFEN(), depth: max(12, store.analysisDepth - 1), multiPV: 3)
    }

    private func autoFlipForSavedUser() {
        let userLow = store.username.trimmingCharacters(in: .whitespaces).lowercased()
        if !userLow.isEmpty && record.blackName.lowercased() == userLow {
            flipped = true
        }
    }

    private func clockFor(color: PieceColor) -> String? {
        guard let steps = parsedGame?.steps, !steps.isEmpty else { return nil }
        let idxLimit = max(0, currentPlyIndex)
        for i in stride(from: min(idxLimit, steps.count - 1), through: 0, by: -1) {
            if steps[i].color == color, let c = steps[i].clockText { return c }
        }
        return nil
    }

    private func symbolUnicode(_ pt: PieceType) -> String {
        switch pt {
        case .pawn: return "♟"
        case .knight: return "♞"
        case .bishop: return "♝"
        case .rook: return "♜"
        case .queen: return "♛"
        case .king: return "♚"
        }
    }

    private func showToast(_ msg: String) {
        withAnimation { copiedToast = msg }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation { copiedToast = nil }
        }
    }
}

// MARK: - Full Summary & Eval Graph Sheet

private struct ReviewSummarySheet: View {
    @Environment(\.dismiss) private var dismiss
    let record: ChessGameRecord
    let parsedGame: ParsedPGNGame?
    let analyzedMoves: [AnalyzedMove]
    let currentPlyIndex: Int
    let t: L10n
    let onSelectPly: (Int) -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.12, green: 0.115, blue: 0.108).ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 14) {
                        if !analyzedMoves.isEmpty {
                            EvalGraphView(moves: analyzedMoves, currentPlyIndex: currentPlyIndex) { ply in
                                onSelectPly(ply)
                            }
                        }

                        if let report = record.review {
                            HStack(spacing: 12) {
                                accuracyCard(title: record.whiteName, accuracy: report.whiteStats.accuracy, isWhite: true)
                                accuracyCard(title: record.blackName, accuracy: report.blackStats.accuracy, isWhite: false)
                            }

                            VStack(spacing: 8) {
                                ForEach(MoveClassification.allCases) { cls in
                                    HStack {
                                        Text("\(report.whiteStats.count(for: cls))")
                                            .font(.subheadline.weight(.bold).monospacedDigit())
                                            .foregroundColor(.white)
                                            .frame(width: 36)
                                        Spacer()
                                        HStack(spacing: 6) {
                                            Text(cls.badgeText)
                                                .font(.system(size: 11, weight: .black))
                                                .foregroundColor(.white)
                                                .frame(width: 22, height: 22)
                                                .background(cls.color)
                                                .clipShape(Circle())
                                            Text(cls.title(isTR: t.isTR))
                                                .font(.subheadline.weight(.medium))
                                                .foregroundColor(.white.opacity(0.9))
                                        }
                                        Spacer()
                                        Text("\(report.blackStats.count(for: cls))")
                                            .font(.subheadline.weight(.bold).monospacedDigit())
                                            .foregroundColor(.white)
                                            .frame(width: 36)
                                    }
                                    if cls != .blunder { Divider().background(Color.white.opacity(0.08)) }
                                }
                            }
                            .padding(14)
                            .background(Color.white.opacity(0.06))
                            .cornerRadius(12)
                        } else {
                            Text(t.waitingSummary)
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.7))
                                .padding()
                        }

                        if let steps = parsedGame?.steps, !steps.isEmpty {
                            let pairs = stride(from: 0, to: steps.count, by: 2).map { i in
                                SheetMovePair(id: i, white: steps[i], black: (i + 1 < steps.count) ? steps[i + 1] : nil)
                            }
                            VStack(spacing: 4) {
                                ForEach(pairs) { pair in
                                    HStack(spacing: 6) {
                                        Text("\(pair.white.moveNumber).")
                                            .font(.caption.monospacedDigit())
                                            .foregroundColor(.white.opacity(0.45))
                                            .frame(width: 28, alignment: .trailing)
                                        sheetMovePill(step: pair.white, ply: pair.id)
                                        if let bStep = pair.black {
                                            sheetMovePill(step: bStep, ply: pair.id + 1)
                                        } else {
                                            Spacer().frame(maxWidth: .infinity)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(14)
                }
            }
            .navigationTitle(t.viewSummary)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(t.close) { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func sheetMovePill(step: ParsedMoveStep, ply: Int) -> some View {
        let am = (ply < analyzedMoves.count) ? analyzedMoves[ply] : nil
        let selected = (currentPlyIndex == ply)
        return Button {
            onSelectPly(ply)
        } label: {
            HStack(spacing: 5) {
                if let cls = am?.classification {
                    Text(cls.badgeText)
                        .font(.system(size: 10, weight: .black))
                        .foregroundColor(.white)
                        .frame(width: 18, height: 18)
                        .background(cls.color)
                        .clipShape(Circle())
                }
                Text(step.san)
                    .font(.subheadline.weight(selected ? .bold : .medium))
                    .foregroundColor(.white)
                Spacer()
                if let am = am {
                    Text(am.evalAfter.formattedLabel)
                        .font(.caption2.monospaced())
                        .foregroundColor(.white.opacity(0.55))
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            .background(selected ? Color(red: 0.51, green: 0.71, blue: 0.30).opacity(0.30) : Color.white.opacity(0.05))
            .cornerRadius(7)
        }
    }

    private func accuracyCard(title: String, accuracy: Double, isWhite: Bool) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundColor(.white.opacity(0.8))
                .lineLimit(1)
            Text(String(format: "%.1f%%", accuracy))
                .font(.system(size: 28, weight: .heavy, design: .rounded))
                .foregroundColor(isWhite ? .black : .white)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(isWhite ? Color.white : Color(red: 0.25, green: 0.24, blue: 0.22))
                .cornerRadius(10)
            Text(isWhite ? t.whiteAccuracy : t.blackAccuracy)
                .font(.caption2)
                .foregroundColor(.white.opacity(0.55))
        }
        .frame(maxWidth: .infinity)
        .padding(12)
        .background(Color.white.opacity(0.06))
        .cornerRadius(12)
    }
}

private struct SheetMovePair: Identifiable {
    let id: Int
    let white: ParsedMoveStep
    let black: ParsedMoveStep?
}
