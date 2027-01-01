import SwiftUI

struct BoardArrow: Identifiable, Equatable {
    let id: String
    let from: Int
    let to: Int
    let color: Color
    let opacity: Double
    let scale: CGFloat

    init(from: Int, to: Int, color: Color, opacity: Double = 0.88, scale: CGFloat = 1.0) {
        self.id = "\(from)-\(to)-\(color.description)"
        self.from = from
        self.to = to
        self.color = color
        self.opacity = opacity
        self.scale = scale
    }
}

private struct GlideOverlay: Equatable {
    let token: Int
    let fen: String
    let move: ChessMove
    let piece: ChessPiece
    let rookMove: ChessMove?
    let rookPiece: ChessPiece?
}

private struct MovingPieceOverlay: View {
    let piece: ChessPiece
    let size: CGFloat
    let fromPt: CGPoint
    let toPt: CGPoint
    let duration: Double

    @State private var atEnd = false

    var body: some View {
        ChessPieceView(piece: piece, size: size)
            .position(atEnd ? toPt : fromPt)
            .onAppear {
                withAnimation(.easeInOut(duration: duration)) {
                    atEnd = true
                }
            }
            .allowsHitTesting(false)
    }
}

struct ChessBoardView: View {
    let boardSize: CGFloat
    let position: ChessPosition
    let theme: BoardTheme
    let flipped: Bool
    let lastMove: ChessMove?
    let badgeSquare: Int?
    let badgeClassification: MoveClassification?
    let hintSquare: Int?
    let arrows: [BoardArrow]
    let interactiveEnabled: Bool
    let animationDuration: Double
    let shouldAnimateLastMove: Bool
    let onUserMove: ((ChessMove) -> Void)?

    @State private var selectedSquare: Int? = nil
    @State private var pendingPromotion: (from: Int, to: Int)? = nil
    @State private var settledFEN: String = ""
    @State private var activeOverlay: GlideOverlay? = nil
    @State private var overlayToken: Int = 0

    init(
        boardSize: CGFloat,
        position: ChessPosition,
        theme: BoardTheme,
        flipped: Bool,
        lastMove: ChessMove?,
        badgeSquare: Int?,
        badgeClassification: MoveClassification?,
        hintSquare: Int?,
        arrows: [BoardArrow],
        interactiveEnabled: Bool,
        animationDuration: Double = 0.24,
        shouldAnimateLastMove: Bool = true,
        onUserMove: ((ChessMove) -> Void)?
    ) {
        self.boardSize = boardSize
        self.position = position
        self.theme = theme
        self.flipped = flipped
        self.lastMove = lastMove
        self.badgeSquare = badgeSquare
        self.badgeClassification = badgeClassification
        self.hintSquare = hintSquare
        self.arrows = arrows
        self.interactiveEnabled = interactiveEnabled
        self.animationDuration = animationDuration
        self.shouldAnimateLastMove = shouldAnimateLastMove
        self.onUserMove = onUserMove
    }

    private var legalFromSelected: [ChessMove] {
        guard let sel = selectedSquare, interactiveEnabled else { return [] }
        return position.legalMoves().filter { $0.from == sel }
    }

    private func castlingRookDest(for mv: ChessMove?) -> Int? {
        guard let mv = mv,
              let piece = position.squares[mv.to],
              piece.type == .king,
              abs((mv.to % 8) - (mv.from % 8)) == 2 else { return nil }
        let rankBase = (mv.from / 8) * 8
        if mv.to % 8 == 6 { return rankBase + 5 }
        if mv.to % 8 == 2 { return rankBase + 3 }
        return nil
    }

    var body: some View {
        let sqSize = boardSize / 8.0
        let currentFEN = position.toFEN()
        let kingInCheckSq: Int? = position.isInCheck(position.sideToMove)
            ? position.kingSquare(for: position.sideToMove)
            : nil

        let needsTransition = shouldAnimateLastMove &&
            animationDuration > 0.01 &&
            !settledFEN.isEmpty &&
            settledFEN != currentFEN &&
            lastMove != nil &&
            lastMove!.from != lastMove!.to &&
            position.squares[lastMove!.to] != nil

        let rookDest = needsTransition ? castlingRookDest(for: lastMove) : nil

        ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                ForEach(0..<8, id: \.self) { visualRow in
                    HStack(spacing: 0) {
                        ForEach(0..<8, id: \.self) { visualCol in
                            let sq = squareFor(visualRow: visualRow, visualCol: visualCol)
                            let isLight = ((sq % 8) + (sq / 8)) % 2 == 1
                            let isLast = (lastMove?.from == sq || lastMove?.to == sq)
                            let isSelected = (selectedSquare == sq)
                            let isHint = (hintSquare == sq)
                            let isCheckedKing = (kingInCheckSq == sq)
                            let isLegalDest = legalFromSelected.contains { $0.to == sq }

                            let hideDuringTransition = needsTransition && (lastMove?.to == sq || rookDest == sq)
                            let hideDuringOverlay = (activeOverlay?.fen == currentFEN) &&
                                (activeOverlay?.move.to == sq || activeOverlay?.rookMove?.to == sq)

                            ZStack {
                                Rectangle()
                                    .fill(isLight ? theme.lightColor : theme.darkColor)

                                if isLast {
                                    Rectangle()
                                        .fill(Color(red: 0.96, green: 0.96, blue: 0.35).opacity(0.45))
                                }

                                if isSelected {
                                    Rectangle()
                                        .fill(Color(red: 0.98, green: 0.85, blue: 0.25).opacity(0.55))
                                }

                                if isHint {
                                    RoundedRectangle(cornerRadius: 2)
                                        .stroke(Color(red: 0.51, green: 0.71, blue: 0.30), lineWidth: 3)
                                        .background(Color(red: 0.51, green: 0.71, blue: 0.30).opacity(0.28))
                                }

                                if isCheckedKing {
                                    RadialGradient(
                                        colors: [.red.opacity(0.85), .red.opacity(0.0)],
                                        center: .center,
                                        startRadius: 2,
                                        endRadius: sqSize * 0.6
                                    )
                                }

                                if visualCol == 0 {
                                    Text("\((sq / 8) + 1)")
                                        .font(.system(size: max(8, sqSize * 0.21), weight: .bold))
                                        .foregroundColor(isLight ? theme.darkColor : theme.lightColor)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                                        .padding(2)
                                }
                                if visualRow == 7 {
                                    let fileChar = String(UnicodeScalar(97 + (sq % 8))!)
                                    Text(fileChar)
                                        .font(.system(size: max(8, sqSize * 0.21), weight: .bold))
                                        .foregroundColor(isLight ? theme.darkColor : theme.lightColor)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                                        .padding(2)
                                }

                                if let piece = position.squares[sq], !hideDuringTransition, !hideDuringOverlay {
                                    ChessPieceView(piece: piece, size: sqSize * 0.86)
                                }

                                if isLegalDest {
                                    if position.squares[sq] != nil {
                                        Circle()
                                            .strokeBorder(Color.black.opacity(0.26), lineWidth: max(3, sqSize * 0.09))
                                            .padding(sqSize * 0.06)
                                    } else {
                                        Circle()
                                            .fill(Color.black.opacity(0.24))
                                            .frame(width: sqSize * 0.30, height: sqSize * 0.30)
                                    }
                                }
                            }
                            .frame(width: sqSize, height: sqSize)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                handleSquareTap(sq)
                            }
                        }
                    }
                }
            }
            .frame(width: boardSize, height: boardSize)
            .animation(nil, value: currentFEN)

            if let ov = activeOverlay, ov.fen == currentFEN {
                MovingPieceOverlay(
                    piece: ov.piece,
                    size: sqSize * 0.86,
                    fromPt: squareCenter(ov.move.from, sqSize: sqSize),
                    toPt: squareCenter(ov.move.to, sqSize: sqSize),
                    duration: animationDuration
                )
                .id("primary-\(ov.token)")

                if let rm = ov.rookMove, let rp = ov.rookPiece {
                    MovingPieceOverlay(
                        piece: rp,
                        size: sqSize * 0.86,
                        fromPt: squareCenter(rm.from, sqSize: sqSize),
                        toPt: squareCenter(rm.to, sqSize: sqSize),
                        duration: animationDuration
                    )
                    .id("rook-\(ov.token)")
                }
            } else if needsTransition, let mv = lastMove, let gp = position.squares[mv.to] {
                ChessPieceView(piece: gp, size: sqSize * 0.86)
                    .position(squareCenter(mv.from, sqSize: sqSize))
                    .allowsHitTesting(false)
            }

            ForEach(arrows) { arrow in
                BoardArrowShape(
                    from: squareCenter(arrow.from, sqSize: sqSize),
                    to: squareCenter(arrow.to, sqSize: sqSize),
                    headLen: sqSize * 0.42 * arrow.scale,
                    headWidth: sqSize * 0.54 * arrow.scale,
                    shaftWidth: sqSize * 0.20 * arrow.scale
                )
                .fill(arrow.color.opacity(arrow.opacity))
                .allowsHitTesting(false)
            }

            if let bSq = badgeSquare, let cls = badgeClassification {
                let center = squareCenter(bSq, sqSize: sqSize)
                let badgeSize = max(18, sqSize * 0.44)
                Text(cls.badgeText)
                    .font(.system(size: badgeSize * 0.52, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .frame(width: badgeSize, height: badgeSize)
                    .background(cls.color)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                    .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
                    .position(
                        x: min(boardSize - badgeSize * 0.52, center.x + sqSize * 0.34),
                        y: max(badgeSize * 0.52, center.y - sqSize * 0.34)
                    )
                    .allowsHitTesting(false)
            }

            if let promo = pendingPromotion {
                Color.black.opacity(0.55)
                    .frame(width: boardSize, height: boardSize)
                    .onTapGesture { pendingPromotion = nil }
                HStack(spacing: 12) {
                    ForEach([PieceType.queen, .rook, .bishop, .knight], id: \.self) { pt in
                        Button {
                            let move = ChessMove(from: promo.from, to: promo.to, promotion: pt)
                            pendingPromotion = nil
                            selectedSquare = nil
                            onUserMove?(move)
                        } label: {
                            ChessPieceView(piece: ChessPiece(color: position.sideToMove, type: pt), size: sqSize * 0.9)
                                .padding(8)
                                .background(Color(red: 0.22, green: 0.21, blue: 0.19))
                                .cornerRadius(10)
                        }
                    }
                }
                .padding(14)
                .background(Color(red: 0.15, green: 0.14, blue: 0.13))
                .cornerRadius(16)
                .shadow(radius: 10)
                .position(x: boardSize / 2, y: boardSize / 2)
            }
        }
        .frame(width: boardSize, height: boardSize)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .shadow(color: .black.opacity(0.45), radius: 8, y: 3)
        .onAppear {
            if settledFEN.isEmpty {
                settledFEN = currentFEN
            }
        }
        .task(id: currentFEN) {
            selectedSquare = nil
            pendingPromotion = nil

            guard shouldAnimateLastMove,
                  animationDuration > 0.01,
                  !settledFEN.isEmpty,
                  settledFEN != currentFEN,
                  let mv = lastMove,
                  mv.from != mv.to,
                  let gp = position.squares[mv.to] else {
                activeOverlay = nil
                settledFEN = currentFEN
                return
            }

            var rMove: ChessMove? = nil
            var rPiece: ChessPiece? = nil
            if gp.type == .king && abs((mv.to % 8) - (mv.from % 8)) == 2 {
                let rankBase = (mv.from / 8) * 8
                if mv.to % 8 == 6, let rp = position.squares[rankBase + 5] {
                    rMove = ChessMove(from: rankBase + 7, to: rankBase + 5)
                    rPiece = rp
                } else if mv.to % 8 == 2, let rp = position.squares[rankBase + 3] {
                    rMove = ChessMove(from: rankBase, to: rankBase + 3)
                    rPiece = rp
                }
            }

            overlayToken += 1
            let token = overlayToken
            activeOverlay = GlideOverlay(
                token: token,
                fen: currentFEN,
                move: mv,
                piece: gp,
                rookMove: rMove,
                rookPiece: rPiece
            )

            try? await Task.sleep(nanoseconds: UInt64((animationDuration + 0.03) * 1_000_000_000))
            if !Task.isCancelled && overlayToken == token {
                settledFEN = currentFEN
                activeOverlay = nil
            }
        }
    }

    private func squareFor(visualRow: Int, visualCol: Int) -> Int {
        if flipped {
            return visualRow * 8 + (7 - visualCol)
        } else {
            return (7 - visualRow) * 8 + visualCol
        }
    }

    private func squareCenter(_ sq: Int, sqSize: CGFloat) -> CGPoint {
        let f = sq % 8
        let r = sq / 8
        let col = flipped ? (7 - f) : f
        let row = flipped ? r : (7 - r)
        return CGPoint(x: (CGFloat(col) + 0.5) * sqSize, y: (CGFloat(row) + 0.5) * sqSize)
    }

    private func handleSquareTap(_ sq: Int) {
        guard interactiveEnabled else { return }

        if let sel = selectedSquare {
            let matching = position.legalMoves().filter { $0.from == sel && $0.to == sq }
            if let first = matching.first {
                if matching.count > 1 || first.promotion != nil {
                    pendingPromotion = (sel, sq)
                } else {
                    selectedSquare = nil
                    onUserMove?(first)
                }
                return
            }
        }

        if let piece = position.squares[sq], piece.color == position.sideToMove {
            selectedSquare = (selectedSquare == sq) ? nil : sq
        } else {
            selectedSquare = nil
        }
    }
}

private struct BoardArrowShape: Shape {
    let from: CGPoint
    let to: CGPoint
    let headLen: CGFloat
    let headWidth: CGFloat
    let shaftWidth: CGFloat

    func path(in rect: CGRect) -> Path {
        let dx = to.x - from.x
        let dy = to.y - from.y
        let len = hypot(dx, dy)
        guard len > 2 else { return Path() }

        let ux = dx / len
        let uy = dy / len
        let px = -uy
        let py = ux

        let start = CGPoint(x: from.x + ux * (shaftWidth * 0.4), y: from.y + uy * (shaftWidth * 0.4))
        let neckCenter = CGPoint(x: to.x - ux * headLen, y: to.y - uy * headLen)

        var p = Path()
        p.move(to: CGPoint(x: start.x + px * shaftWidth / 2, y: start.y + py * shaftWidth / 2))
        p.addLine(to: CGPoint(x: neckCenter.x + px * shaftWidth / 2, y: neckCenter.y + py * shaftWidth / 2))
        p.addLine(to: CGPoint(x: neckCenter.x + px * headWidth / 2, y: neckCenter.y + py * headWidth / 2))
        p.addLine(to: to)
        p.addLine(to: CGPoint(x: neckCenter.x - px * headWidth / 2, y: neckCenter.y - py * headWidth / 2))
        p.addLine(to: CGPoint(x: neckCenter.x - px * shaftWidth / 2, y: neckCenter.y - py * shaftWidth / 2))
        p.addLine(to: CGPoint(x: start.x - px * shaftWidth / 2, y: start.y - py * shaftWidth / 2))
        p.closeSubpath()
        return p
    }
}
