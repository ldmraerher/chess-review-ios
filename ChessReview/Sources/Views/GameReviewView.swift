import SwiftUI

struct GameReviewView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: AppStore

    let initialRecord: ChessGameRecord

    @State private var currentPlyIndex: Int = -1 // -1 = start position
    @State private var flipped: Bool = false
    @State private var selectedTab: Int = 0 // 0 = İnceleme, 1 = Özet
    @State private var isAutoPlaying: Bool = false
    @State private var autoPlayTimer: Timer? = nil

    // Follow-up ("En İyi Devamı Gör") & Explore ("Alternatif Hamle Dene") states
    @State private var showBestArrow: Bool = true
    @State private var followUpMovesUCI: [String] = []
    @State private var followUpIndex: Int = 0
    @State private var customMoves: [(pos: ChessPosition, move: ChessMove, san: String)] = []
    @State private var copiedToast: String? = nil

    private var record: ChessGameRecord {
        store.games.first(where: { $0.id == initialRecord.id }) ?? initialRecord
    }

    private var parsedGame: ParsedPGNGame? {
        PGNParser.parse(pgn: record.pgn)
    }

    private var analyzedMoves: [AnalyzedMove] {
        if let report = record.review {
            return report.analyzedMoves
        }
        if store.reviewEngine.isAnalyzing {
            return store.reviewEngine.liveAnalyzedMoves
        }
        return []
    }

    private var totalPlies: Int {
        parsedGame?.steps.count ?? 0
    }

    private var isInFollowUpMode: Bool {
        !followUpMovesUCI.isEmpty && followUpIndex > 0
    }

    private var isInExploreMode: Bool {
        !customMoves.isEmpty
    }

    private var baseGamePosition: ChessPosition {
        if currentPlyIndex < 0 {
            return ChessPosition(fen: record.initialFEN)
        }
        if let steps = parsedGame?.steps, currentPlyIndex < steps.count {
            return ChessPosition(fen: steps[currentPlyIndex].fenAfter)
        }
        return ChessPosition(fen: record.initialFEN)
    }

    private var displayedPosition: ChessPosition {
        if isInExploreMode, let last = customMoves.last {
            return last.pos
        }
        if isInFollowUpMode {
            // Follow-up starts from position BEFORE current move (showing best continuation!)
            let startPos: ChessPosition
            if let am = currentAnalyzedMove {
                startPos = ChessPosition(fen: am.fenBefore)
            } else {
                startPos = baseGamePosition
            }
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

    private var currentAnalyzedMove: AnalyzedMove? {
        guard currentPlyIndex >= 0 && currentPlyIndex < analyzedMoves.count else { return nil }
        return analyzedMoves[currentPlyIndex]
    }

    private var currentEval: EngineEval {
        if isInExploreMode {
            return store.reviewEngine.exploreEval ?? currentAnalyzedMove?.evalAfter ?? .start
        }
        if isInFollowUpMode {
            return store.reviewEngine.exploreEval ?? currentAnalyzedMove?.topLines.first?.eval ?? currentAnalyzedMove?.evalBefore ?? .start
        }
        if let am = currentAnalyzedMove {
            return am.evalAfter
        }
        return .start
    }

    private var activeLastMove: ChessMove? {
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
        if isInExploreMode {
            if let top = store.reviewEngine.exploreLines.first,
               let m = ChessMove(uci: top.bestMoveUCI) {
                list.append(BoardArrow(from: m.from, to: m.to, color: Color(red: 0.21, green: 0.58, blue: 0.91), opacity: 0.88))
            }
            return list
        }
        if isInFollowUpMode {
            if followUpIndex < followUpMovesUCI.count,
               let nextMove = ChessMove(uci: followUpMovesUCI[followUpIndex]) {
                list.append(BoardArrow(from: nextMove.from, to: nextMove.to, color: Color(red: 0.21, green: 0.58, blue: 0.91), opacity: 0.88))
            }
            return list
        }
        if showBestArrow, let am = currentAnalyzedMove, am.classification != .best && am.classification != .book {
            if let bm = ChessMove(uci: am.bestMoveUCI), bm.uci != am.uci {
                list.append(BoardArrow(from: bm.from, to: bm.to, color: Color(red: 0.51, green: 0.71, blue: 0.30), opacity: 0.88))
            }
        }
        return list
    }

    var body: some View {
        ZStack {
            Color(red: 0.145, green: 0.137, blue: 0.125).ignoresSafeArea()

            VStack(spacing: 8) {
                topHeaderBar

                if store.reviewEngine.isAnalyzing {
                    analysisProgressBanner
                }

                // Board + Eval Bar + Players
                VStack(spacing: 6) {
                    playerRow(isTop: true)

                    HStack(spacing: 6) {
                        EvalBarView(eval: currentEval, flipped: flipped)
                        ChessBoardView(
                            position: displayedPosition,
                            theme: store.boardTheme,
                            flipped: flipped,
                            lastMove: activeLastMove,
                            badgeSquare: (!isInExploreMode && !isInFollowUpMode) ? currentAnalyzedMove?.toSquare : nil,
                            badgeClassification: (!isInExploreMode && !isInFollowUpMode) ? currentAnalyzedMove?.classification : nil,
                            arrows: activeArrows,
                            interactiveEnabled: true,
                            onUserMove: handleExploreUserMove
                        )
                    }

                    playerRow(isTop: false)
                }
                .padding(.horizontal, 10)

                // Coach / Follow-up / Explore Banner
                coachOrExploreBanner
                    .padding(.horizontal, 10)

                // Tabs: İnceleme vs Özet
                Picker("Görünüm", selection: $selectedTab) {
                    Text("İnceleme").tag(0)
                    Text("Özet & Doğruluk").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 10)

                if selectedTab == 0 {
                    reviewDetailScroll
                } else {
                    summaryScrollView
                }

                bottomControlsBar
            }

            if let toast = copiedToast {
                VStack {
                    Spacer()
                    Text(toast)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color(red: 0.51, green: 0.71, blue: 0.30))
                        .cornerRadius(20)
                        .padding(.bottom, 76)
                }
                .transition(.opacity)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            autoFlipForSavedUser()
            if record.review == nil && !store.reviewEngine.isAnalyzing {
                store.openAndAnalyze(game: record)
            }
        }
        .onDisappear {
            stopAutoPlay()
            store.reviewEngine.cancelExplore()
        }
    }

    // MARK: - Header

    private var topHeaderBar: some View {
        HStack(spacing: 10) {
            Button {
                stopAutoPlay()
                dismiss()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 34, height: 34)
                    .background(Color.white.opacity(0.1))
                    .clipShape(Circle())
            }

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text("Oyun İncelemesi")
                        .font(.headline.weight(.bold))
                        .foregroundColor(.white)
                    Text("SF19")
                        .font(.caption2.weight(.heavy))
                        .foregroundColor(.black)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color(red: 0.51, green: 0.71, blue: 0.30))
                        .cornerRadius(4)
                }
                if let op = record.review?.openingName ?? record.openingName {
                    Text(op)
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.68))
                        .lineLimit(1)
                }
            }

            Spacer()

            Menu {
                Button {
                    UIPasteboard.general.string = record.pgn
                    showToast("PGN panoya kopyalandı")
                } label: {
                    Label("PGN Kopyala", systemImage: "doc.on.doc")
                }
                Button {
                    UIPasteboard.general.string = displayedPosition.toFEN()
                    showToast("FEN panoya kopyalandı")
                } label: {
                    Label("Konum FEN Kopyala", systemImage: "square.grid.3x3")
                }
                Button {
                    showBestArrow.toggle()
                } label: {
                    Label(showBestArrow ? "En İyi Okunu Gizle" : "En İyi Okunu Göster", systemImage: "arrow.up.right")
                }
                Button {
                    currentPlyIndex = -1
                    exitSubModes()
                    store.reanalyze(game: record)
                } label: {
                    Label("Yeniden Analiz Et (Derinlik \(store.analysisDepth))", systemImage: "arrow.clockwise")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 20))
                    .foregroundColor(.white.opacity(0.85))
                    .frame(width: 34, height: 34)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
    }

    private var analysisProgressBanner: some View {
        let total = max(1, store.reviewEngine.progressTotal)
        let cur = store.reviewEngine.progressCurrent
        return VStack(spacing: 4) {
            HStack {
                ProgressView()
                    .tint(Color(red: 0.51, green: 0.71, blue: 0.30))
                    .scaleEffect(0.8)
                Text("Stockfish 19 analiz ediyor: \(cur) / \(total) hamle (Derinlik \(store.analysisDepth))")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.white.opacity(0.9))
                Spacer()
                Button("Durdur") {
                    store.reviewEngine.cancelAnalysis()
                }
                .font(.caption.weight(.bold))
                .foregroundColor(.orange)
            }
            ProgressView(value: Double(cur), total: Double(total))
                .tint(Color(red: 0.51, green: 0.71, blue: 0.30))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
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

        return HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 4)
                .fill(color == .white ? Color.white : Color(red: 0.23, green: 0.22, blue: 0.20))
                .frame(width: 18, height: 18)
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(Color.white.opacity(0.25), lineWidth: 1)
                )

            Text(name)
                .font(.subheadline.weight(.bold))
                .foregroundColor(.white)
                .lineLimit(1)

            if let elo = elo {
                Text("(\(elo))")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
            }

            if !captured.isEmpty {
                HStack(spacing: 1) {
                    ForEach(Array(captured.prefix(8).enumerated()), id: \.offset) { _, pt in
                        Text(symbolUnicode(pt))
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.72))
                    }
                    if adv > 0 {
                        Text("+\(adv)")
                            .font(.caption2.weight(.bold))
                            .foregroundColor(.white.opacity(0.8))
                            .padding(.leading, 2)
                    }
                }
            }

            Spacer()

            if let clk = clock {
                Text(clk)
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.9))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(5)
            }
        }
        .padding(.horizontal, 4)
    }

    // MARK: - Coach / Follow-up / Explore Banner

    @ViewBuilder
    private var coachOrExploreBanner: some View {
        if isInExploreMode {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "flask.fill")
                        .foregroundColor(.cyan)
                    Text("Alternatif Hamle Modu")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.white)
                    Spacer()
                    Button("Geri Al") {
                        undoCustomMove()
                    }
                    .font(.caption.weight(.bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.15))
                    .cornerRadius(6)

                    Button("Ana Maça Dön") {
                        exitSubModes()
                    }
                    .font(.caption.weight(.bold))
                    .foregroundColor(.black)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(red: 0.51, green: 0.71, blue: 0.30))
                    .cornerRadius(6)
                }

                if store.reviewEngine.isExploringLive {
                    Text("Stockfish 19 konumu hesaplıyor...")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                } else if !store.reviewEngine.exploreLines.isEmpty {
                    ForEach(store.reviewEngine.exploreLines.prefix(2)) { line in
                        HStack(spacing: 6) {
                            Text(line.eval.formattedLabel)
                                .font(.caption.weight(.bold).monospaced())
                                .foregroundColor(.black)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Color.white.opacity(0.88))
                                .cornerRadius(4)
                            Text(line.pvSAN.prefix(6).joined(separator: " "))
                                .font(.caption.monospaced())
                                .foregroundColor(.white.opacity(0.85))
                                .lineLimit(1)
                        }
                    }
                }
            }
            .padding(10)
            .background(Color(red: 0.16, green: 0.21, blue: 0.26))
            .cornerRadius(10)
        } else if isInFollowUpMode {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "sparkles")
                        .foregroundColor(Color(red: 0.51, green: 0.71, blue: 0.30))
                    Text("En İyi Devam Yolu (\(followUpIndex)/\(followUpMovesUCI.count))")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.white)
                    Spacer()
                    Button {
                        if followUpIndex > 1 { followUpIndex -= 1 }
                        else { exitSubModes() }
                    } label: {
                        Image(systemName: "chevron.left")
                            .foregroundColor(.white)
                            .padding(6)
                            .background(Color.white.opacity(0.14))
                            .cornerRadius(6)
                    }
                    Button {
                        if followUpIndex < followUpMovesUCI.count { followUpIndex += 1 }
                    } label: {
                        Image(systemName: "chevron.right")
                            .foregroundColor(followUpIndex >= followUpMovesUCI.count ? .white.opacity(0.3) : .white)
                            .padding(6)
                            .background(Color.white.opacity(0.14))
                            .cornerRadius(6)
                    }
                    .disabled(followUpIndex >= followUpMovesUCI.count)

                    Button("Ana Maça Dön") {
                        exitSubModes()
                    }
                    .font(.caption.weight(.bold))
                    .foregroundColor(.black)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Color(red: 0.51, green: 0.71, blue: 0.30))
                    .cornerRadius(6)
                }

                if let am = currentAnalyzedMove {
                    Text("Önerilen hat: \(am.bestLineSAN.prefix(6).joined(separator: " "))")
                        .font(.caption.monospaced())
                        .foregroundColor(.white.opacity(0.8))
                        .lineLimit(1)
                }
            }
            .padding(10)
            .background(Color(red: 0.18, green: 0.23, blue: 0.17))
            .cornerRadius(10)
        } else if let am = currentAnalyzedMove {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(am.classification.badgeText)
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .frame(width: 28, height: 28)
                        .background(am.classification.color)
                        .clipShape(Circle())

                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(am.moveNumber). \(am.color == .black ? "... " : "")\(am.san) — \(am.classification.titleTR)")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.white)
                        Text(am.commentTR)
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.78))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                }

                // Action buttons: Show Best / Follow-up + Hint to try move on board
                HStack(spacing: 8) {
                    if !am.bestLineUCI.isEmpty {
                        Button {
                            followUpMovesUCI = am.bestLineUCI
                            followUpIndex = 1
                        } label: {
                            Label("En İyi Devamı Gör", systemImage: "play.circle.fill")
                                .font(.caption.weight(.bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color(red: 0.51, green: 0.71, blue: 0.30))
                                .cornerRadius(7)
                        }
                    }

                    if am.topLines.count > 1 {
                        let alt = am.topLines[1]
                        Button {
                            if let pos = ChessPosition(fen: am.fenBefore).applying(uci: alt.bestMoveUCI) {
                                customMoves = [(pos.0, pos.1, pos.0.san(for: pos.1))]
                                store.reviewEngine.analyzePositionLive(fen: pos.0.toFEN(), depth: max(12, store.analysisDepth - 1), multiPV: 3)
                            }
                        } label: {
                            Text("Alt: \(alt.pvSAN.first ?? alt.bestMoveUCI) (\(alt.eval.formattedLabel))")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.white.opacity(0.9))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.white.opacity(0.12))
                                .cornerRadius(7)
                        }
                    }

                    Spacer()
                }
            }
            .padding(10)
            .background(Color(red: 0.19, green: 0.18, blue: 0.165))
            .cornerRadius(10)
        } else {
            HStack {
                Image(systemName: "hand.tap")
                    .foregroundColor(Color(red: 0.51, green: 0.71, blue: 0.30))
                Text("Başlangıç konumu. İleri butonuna bas veya tahtada taş oynatarak alternatif hamle dene.")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.75))
                Spacer()
            }
            .padding(10)
            .background(Color(red: 0.19, green: 0.18, blue: 0.165))
            .cornerRadius(10)
        }
    }

    // MARK: - Review Moves & Graph

    private var reviewDetailScroll: some View {
        ScrollView {
            VStack(spacing: 10) {
                if !analyzedMoves.isEmpty {
                    EvalGraphView(moves: analyzedMoves, currentPlyIndex: currentPlyIndex) { selected in
                        stopAutoPlay()
                        exitSubModes()
                        currentPlyIndex = selected
                    }
                    .padding(.horizontal, 10)
                }

                // Move list (2 columns per move number)
                if let steps = parsedGame?.steps, !steps.isEmpty {
                    let pairs = stride(from: 0, to: steps.count, by: 2).map { i in
                        MoveRowPair(id: i, white: steps[i], black: (i + 1 < steps.count) ? steps[i + 1] : nil)
                    }
                    LazyVStack(spacing: 4) {
                        ForEach(pairs) { pair in
                            HStack(spacing: 6) {
                                Text("\(pair.white.moveNumber).")
                                    .font(.caption.monospacedDigit())
                                    .foregroundColor(.white.opacity(0.45))
                                    .frame(width: 28, alignment: .trailing)

                                movePill(step: pair.white, ply: pair.id)

                                if let bStep = pair.black {
                                    movePill(step: bStep, ply: pair.id + 1)
                                } else {
                                    Spacer().frame(maxWidth: .infinity)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 10)
                }
            }
            .padding(.bottom, 8)
        }
    }

    private func movePill(step: ParsedMoveStep, ply: Int) -> some View {
        let am = (ply < analyzedMoves.count) ? analyzedMoves[ply] : nil
        let isSelected = (currentPlyIndex == ply)
        return Button {
            stopAutoPlay()
            exitSubModes()
            currentPlyIndex = ply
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
                    .font(.subheadline.weight(isSelected ? .bold : .medium))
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
            .background(isSelected ? Color(red: 0.51, green: 0.71, blue: 0.30).opacity(0.32) : Color.white.opacity(0.05))
            .cornerRadius(6)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(isSelected ? Color(red: 0.51, green: 0.71, blue: 0.30) : Color.clear, lineWidth: 1.2)
            )
        }
    }

    // MARK: - Summary Tab

    private var summaryScrollView: some View {
        ScrollView {
            VStack(spacing: 12) {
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
                                    .frame(width: 36, alignment: .center)

                                Spacer()

                                HStack(spacing: 6) {
                                    Text(cls.badgeText)
                                        .font(.system(size: 11, weight: .black))
                                        .foregroundColor(.white)
                                        .frame(width: 22, height: 22)
                                        .background(cls.color)
                                        .clipShape(Circle())
                                    Text(cls.titleTR)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundColor(.white.opacity(0.9))
                                }

                                Spacer()

                                Text("\(report.blackStats.count(for: cls))")
                                    .font(.subheadline.weight(.bold).monospacedDigit())
                                    .foregroundColor(.white)
                                    .frame(width: 36, alignment: .center)
                            }
                            .padding(.vertical, 3)
                            if cls != .blunder {
                                Divider().background(Color.white.opacity(0.08))
                            }
                        }
                    }
                    .padding(14)
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(12)
                } else {
                    Text("Tam analiz tamamlandığında doğruluk oranları ve hamle dökümü burada görünecek.")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.7))
                        .padding(20)
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 12)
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
            Text(isWhite ? "Beyaz Doğruluk" : "Siyah Doğruluk")
                .font(.caption2)
                .foregroundColor(.white.opacity(0.55))
        }
        .frame(maxWidth: .infinity)
        .padding(12)
        .background(Color.white.opacity(0.06))
        .cornerRadius(12)
    }

    // MARK: - Bottom Bar

    private var bottomControlsBar: some View {
        HStack(spacing: 0) {
            controlBtn(icon: "arrow.triangle.2.circlepath") {
                flipped.toggle()
            }
            controlBtn(icon: "backward.end.fill", disabled: currentPlyIndex < 0 && !isInExploreMode && !isInFollowUpMode) {
                stopAutoPlay()
                exitSubModes()
                currentPlyIndex = -1
            }
            controlBtn(icon: "chevron.left", disabled: currentPlyIndex < 0 && !isInExploreMode && !isInFollowUpMode) {
                stopAutoPlay()
                stepBackward()
            }
            controlBtn(icon: isAutoPlaying ? "pause.fill" : "play.fill", tint: Color(red: 0.51, green: 0.71, blue: 0.30)) {
                toggleAutoPlay()
            }
            controlBtn(icon: "chevron.right", disabled: currentPlyIndex >= totalPlies - 1 && !isInFollowUpMode) {
                stopAutoPlay()
                stepForward()
            }
            controlBtn(icon: "forward.end.fill", disabled: currentPlyIndex >= totalPlies - 1) {
                stopAutoPlay()
                exitSubModes()
                currentPlyIndex = max(-1, totalPlies - 1)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 6)
        .background(Color(red: 0.11, green: 0.105, blue: 0.095))
    }

    private func controlBtn(icon: String, tint: Color = .white, disabled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(disabled ? .white.opacity(0.25) : tint)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
        }
        .disabled(disabled)
    }

    // MARK: - Actions & Helpers

    private func stepForward() {
        if isInFollowUpMode {
            if followUpIndex < followUpMovesUCI.count { followUpIndex += 1 }
            return
        }
        exitSubModes()
        if currentPlyIndex < totalPlies - 1 {
            currentPlyIndex += 1
        }
    }

    private func stepBackward() {
        if isInExploreMode {
            undoCustomMove()
            return
        }
        if isInFollowUpMode {
            if followUpIndex > 1 { followUpIndex -= 1 }
            else { exitSubModes() }
            return
        }
        if currentPlyIndex >= 0 {
            currentPlyIndex -= 1
        }
    }

    private func toggleAutoPlay() {
        if isAutoPlaying {
            stopAutoPlay()
        } else {
            exitSubModes()
            if currentPlyIndex >= totalPlies - 1 { currentPlyIndex = -1 }
            isAutoPlaying = true
            autoPlayTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
                Task { @MainActor in
                    if currentPlyIndex < totalPlies - 1 {
                        currentPlyIndex += 1
                    } else {
                        stopAutoPlay()
                    }
                }
            }
        }
    }

    private func stopAutoPlay() {
        autoPlayTimer?.invalidate()
        autoPlayTimer = nil
        isAutoPlaying = false
    }

    private func exitSubModes() {
        followUpMovesUCI = []
        followUpIndex = 0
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

    private func handleExploreUserMove(_ move: ChessMove) {
        stopAutoPlay()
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
            if steps[i].color == color, let c = steps[i].clockText {
                return c
            }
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

private struct MoveRowPair: Identifiable {
    let id: Int
    let white: ParsedMoveStep
    let black: ParsedMoveStep?
}
