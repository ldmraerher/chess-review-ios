import SwiftUI

struct BoardArrow: Identifiable, Equatable {
    let id: String
    let from: Int
    let to: Int
    let color: Color
    let opacity: Double
    let scale: CGFloat

    init(from: Int, to: Int, color: Color, opacity: Double = 0.85, scale: CGFloat = 1.0) {
        self.id = "\(from)-\(to)-\(color.description)"
        self.from = from
        self.to = to
        self.color = color
        self.opacity = opacity
        self.scale = scale
    }
}

struct ChessBoardView: View {
    let position: ChessPosition
    let theme: BoardTheme
    let flipped: Bool
    let lastMove: ChessMove?
    let badgeSquare: Int?
    let badgeClassification: MoveClassification?
    let arrows: [BoardArrow]
    let interactiveEnabled: Bool
    let onUserMove: ((ChessMove) -> Void)?

    @State private var selectedSquare: Int? = nil
    @State private var pendingPromotion: (from: Int, to: Int)? = nil

    private var legalFromSelected: [ChessMove] {
        guard let sel = selectedSquare, interactiveEnabled else { return [] }
        return position.legalMoves().filter { $0.from == sel }
    }

    var body: some View {
        GeometryReader { geo in
            let boardSize = min(geo.size.width, geo.size.height)
            let sqSize = boardSize / 8.0
            let kingInCheckSq: Int? = position.isInCheck(position.sideToMove)
                ? position.kingSquare(for: position.sideToMove)
                : nil

            ZStack(alignment: .topLeading) {
                // 8x8 Squares Grid
                VStack(spacing: 0) {
                    ForEach(0..<8, id: \.self) { visualRow in
                        HStack(spacing: 0) {
                            ForEach(0..<8, id: \.self) { visualCol in
                                let sq = squareFor(visualRow: visualRow, visualCol: visualCol)
                                let isLight = ((sq % 8) + (sq / 8)) % 2 == 1
                                let isLast = (lastMove?.from == sq || lastMove?.to == sq)
                                let isSelected = (selectedSquare == sq)
                                let isCheckedKing = (kingInCheckSq == sq)
                                let legalTargets = legalFromSelected.filter { $0.to == sq }
                                let isLegalDest = !legalTargets.isEmpty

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

                                    if isCheckedKing {
                                        RadialGradient(
                                            colors: [.red.opacity(0.85), .red.opacity(0.0)],
                                            center: .center,
                                            startRadius: 2,
                                            endRadius: sqSize * 0.6
                                        )
                                    }

                                    // Rank / file coordinate labels
                                    if visualCol == 0 {
                                        Text("\((sq / 8) + 1)")
                                            .font(.system(size: max(8, sqSize * 0.22), weight: .bold))
                                            .foregroundColor(isLight ? theme.darkColor : theme.lightColor)
                                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                                            .padding(2)
                                    }
                                    if visualRow == 7 {
                                        let fileChar = String(UnicodeScalar(97 + (sq % 8))!)
                                        Text(fileChar)
                                            .font(.system(size: max(8, sqSize * 0.22), weight: .bold))
                                            .foregroundColor(isLight ? theme.darkColor : theme.lightColor)
                                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                                            .padding(2)
                                    }

                                    // Piece
                                    if let piece = position.squares[sq] {
                                        ChessPieceView(piece: piece, size: sqSize * 0.86)
                                    }

                                    // Legal move dots
                                    if isLegalDest {
                                        if position.squares[sq] != nil {
                                            Circle()
                                                .strokeBorder(Color.black.opacity(0.24), lineWidth: max(3, sqSize * 0.09))
                                                .padding(sqSize * 0.06)
                                        } else {
                                            Circle()
                                                .fill(Color.black.opacity(0.22))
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

                // Arrows layer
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

                // Classification Badge pinned on destination square
                if let bSq = badgeSquare, let cls = badgeClassification {
                    let center = squareCenter(bSq, sqSize: sqSize)
                    let badgeSize = max(18, sqSize * 0.44)
                    Text(cls.badgeText)
                        .font(.system(size: badgeSize * 0.54, weight: .black, design: .rounded))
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

                // Promotion overlay
                if let promo = pendingPromotion {
                    Color.black.opacity(0.55)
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
            .onChange(of: position.toFEN()) { _ in
                selectedSquare = nil
                pendingPromotion = nil
            }
        }
        .aspectRatio(1, contentMode: .fit)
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
            if selectedSquare == sq {
                selectedSquare = nil
            } else {
                selectedSquare = sq
            }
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
