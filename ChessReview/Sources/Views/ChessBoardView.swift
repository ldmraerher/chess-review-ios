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
    @State private var glideMove: ChessMove? = nil
    @State private var glidePiece: ChessPiece? = nil
    @State private var glideRookMove: ChessMove? = nil
    @State private var glideRookPiece: ChessPiece? = nil
    @State private var glideProgress: Bool = true
    @State private var glideToken: Int = 0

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
        animationDuration: Double = 0.25,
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

    var body: some View {
        let sqSize = boardSize / 8.0
        let kingInCheckSq: Int? = position.isInCheck(position.sideToMove)
            ? position.kingSquare(for: position.sideToMove)
            : nil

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

                                if let piece = position.squares[sq] {
                                    let hidePrimary = (glideMove?.to == sq)
                                    let hideRook = (glideRookMove?.to == sq)
                                    if !hidePrimary && !hideRook {
                                        ChessPieceView(piece: piece, size: sqSize * 0.86)
                                    }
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

            if let gm = glideMove, let gp = glidePiece {
                let startPt = squareCenter(gm.from, sqSize: sqSize)
                let endPt = squareCenter(gm.to, sqSize: sqSize)
                ChessPieceView(piece: gp, size: sqSize * 0.86)
                    .position(glideProgress ? endPt : startPt)
                    .allowsHitTesting(false)
            }

            if let rm = glideRookMove, let rp = glideRookPiece {
                let startPt = squareCenter(rm.from, sqSize: sqSize)
                let endPt = squareCenter(rm.to, sqSize: sqSize)
                ChessPieceView(piece: rp, size: sqSize * 0.86)
                    .position(glideProgress ? endPt : startPt)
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
        .onChange(of: position.toFEN()) { _ in
            selectedSquare = nil
            pendingPromotion = nil
            triggerGlideIfNeeded()
        }
    }

    private func triggerGlideIfNeeded() {
        guard shouldAnimateLastMove,
              animationDuration > 0.01,
              let mv = lastMove,
              mv.from != mv.to,
              let movingPiece = position.squares[mv.to] else {
            glideMove = nil
            glidePiece = nil
            glideRookMove = nil
            glideRookPiece = nil
            return
        }

        glideToken += 1
        let activeToken = glideToken

        glideMove = mv
        glidePiece = movingPiece

        if movingPiece.type == .king && abs((mv.to % 8) - (mv.from % 8)) == 2 {
            let rankBase = (mv.from / 8) * 8
            if mv.to % 8 == 6, let rp = position.squares[rankBase + 5] {
                glideRookMove = ChessMove(from: rankBase + 7, to: rankBase + 5)
                glideRookPiece = rp
            } else if mv.to % 8 == 2, let rp = position.squares[rankBase + 3] {
                glideRookMove = ChessMove(from: rankBase + 0, to: rankBase + 3)
                glideRookPiece = rp
            } else {
                glideRookMove = nil; glideRookPiece = nil
            }
        } else {
            glideRookMove = nil
            glideRookPiece = nil
        }

        glideProgress = false
        withAnimation(.easeInOut(duration: animationDuration)) {
            glideProgress = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + animationDuration + 0.03) {
            if glideToken == activeToken {
                glideMove = nil
                glidePiece = nil
                glideRookMove = nil
                glideRookPiece = nil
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
