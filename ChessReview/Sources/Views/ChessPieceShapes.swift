import SwiftUI

struct ChessPieceView: View {
    let piece: ChessPiece
    let size: CGFloat

    private var fillColor: Color {
        piece.color == .white
            ? Color(red: 0.98, green: 0.97, blue: 0.94)
            : Color(red: 0.19, green: 0.18, blue: 0.17)
    }

    private var strokeColor: Color {
        piece.color == .white
            ? Color(red: 0.18, green: 0.17, blue: 0.16)
            : Color(red: 0.08, green: 0.08, blue: 0.08)
    }

    private var detailColor: Color {
        piece.color == .white
            ? Color(red: 0.22, green: 0.21, blue: 0.20)
            : Color(red: 0.78, green: 0.77, blue: 0.75)
    }

    var body: some View {
        ZStack {
            pieceBodyShape
                .fill(fillColor)
            pieceBodyShape
                .stroke(strokeColor, style: StrokeStyle(lineWidth: max(1.2, size * 0.042), lineCap: .round, lineJoin: .round))
            pieceDetailShape
                .stroke(detailColor, style: StrokeStyle(lineWidth: max(1.0, size * 0.032), lineCap: .round, lineJoin: .round))
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.22), radius: max(1, size * 0.03), x: 0, y: max(1, size * 0.03))
    }

    private var pieceBodyShape: AnyShape {
        switch piece.type {
        case .pawn: return AnyShape(PawnBodyShape())
        case .rook: return AnyShape(RookBodyShape())
        case .knight: return AnyShape(KnightBodyShape())
        case .bishop: return AnyShape(BishopBodyShape())
        case .queen: return AnyShape(QueenBodyShape())
        case .king: return AnyShape(KingBodyShape())
        }
    }

    private var pieceDetailShape: AnyShape {
        switch piece.type {
        case .pawn: return AnyShape(PawnDetailShape())
        case .rook: return AnyShape(RookDetailShape())
        case .knight: return AnyShape(KnightDetailShape())
        case .bishop: return AnyShape(BishopDetailShape())
        case .queen: return AnyShape(QueenDetailShape())
        case .king: return AnyShape(KingDetailShape())
        }
    }
}

private struct PawnBodyShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.addEllipse(in: CGRect(x: w * 0.35, y: h * 0.16, width: w * 0.30, height: h * 0.24))
        p.move(to: CGPoint(x: w * 0.38, y: h * 0.40))
        p.addLine(to: CGPoint(x: w * 0.62, y: h * 0.40))
        p.addQuadCurve(to: CGPoint(x: w * 0.68, y: h * 0.72), control: CGPoint(x: w * 0.60, y: h * 0.56))
        p.addLine(to: CGPoint(x: w * 0.75, y: h * 0.78))
        p.addLine(to: CGPoint(x: w * 0.75, y: h * 0.87))
        p.addLine(to: CGPoint(x: w * 0.25, y: h * 0.87))
        p.addLine(to: CGPoint(x: w * 0.25, y: h * 0.78))
        p.addLine(to: CGPoint(x: w * 0.32, y: h * 0.72))
        p.addQuadCurve(to: CGPoint(x: w * 0.38, y: h * 0.40), control: CGPoint(x: w * 0.40, y: h * 0.56))
        p.closeSubpath()
        return p
    }
}

private struct PawnDetailShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: w * 0.34, y: h * 0.43))
        p.addLine(to: CGPoint(x: w * 0.66, y: h * 0.43))
        p.move(to: CGPoint(x: w * 0.28, y: h * 0.78))
        p.addLine(to: CGPoint(x: w * 0.72, y: h * 0.78))
        return p
    }
}

private struct RookBodyShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: w * 0.26, y: h * 0.16))
        p.addLine(to: CGPoint(x: w * 0.36, y: h * 0.16))
        p.addLine(to: CGPoint(x: w * 0.36, y: h * 0.24))
        p.addLine(to: CGPoint(x: w * 0.45, y: h * 0.24))
        p.addLine(to: CGPoint(x: w * 0.45, y: h * 0.16))
        p.addLine(to: CGPoint(x: w * 0.55, y: h * 0.16))
        p.addLine(to: CGPoint(x: w * 0.55, y: h * 0.24))
        p.addLine(to: CGPoint(x: w * 0.64, y: h * 0.24))
        p.addLine(to: CGPoint(x: w * 0.64, y: h * 0.16))
        p.addLine(to: CGPoint(x: w * 0.74, y: h * 0.16))
        p.addLine(to: CGPoint(x: w * 0.74, y: h * 0.32))
        p.addLine(to: CGPoint(x: w * 0.66, y: h * 0.38))
        p.addLine(to: CGPoint(x: w * 0.66, y: h * 0.70))
        p.addLine(to: CGPoint(x: w * 0.76, y: h * 0.77))
        p.addLine(to: CGPoint(x: w * 0.76, y: h * 0.87))
        p.addLine(to: CGPoint(x: w * 0.24, y: h * 0.87))
        p.addLine(to: CGPoint(x: w * 0.24, y: h * 0.77))
        p.addLine(to: CGPoint(x: w * 0.34, y: h * 0.70))
        p.addLine(to: CGPoint(x: w * 0.34, y: h * 0.38))
        p.addLine(to: CGPoint(x: w * 0.26, y: h * 0.32))
        p.closeSubpath()
        return p
    }
}

private struct RookDetailShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: w * 0.34, y: h * 0.38))
        p.addLine(to: CGPoint(x: w * 0.66, y: h * 0.38))
        p.move(to: CGPoint(x: w * 0.34, y: h * 0.70))
        p.addLine(to: CGPoint(x: w * 0.66, y: h * 0.70))
        p.move(to: CGPoint(x: w * 0.27, y: h * 0.78))
        p.addLine(to: CGPoint(x: w * 0.73, y: h * 0.78))
        return p
    }
}

private struct KnightBodyShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: w * 0.26, y: h * 0.87))
        p.addLine(to: CGPoint(x: w * 0.76, y: h * 0.87))
        p.addLine(to: CGPoint(x: w * 0.76, y: h * 0.77))
        p.addQuadCurve(to: CGPoint(x: w * 0.74, y: h * 0.34), control: CGPoint(x: w * 0.79, y: h * 0.56))
        p.addQuadCurve(to: CGPoint(x: w * 0.56, y: h * 0.14), control: CGPoint(x: w * 0.69, y: h * 0.18))
        p.addLine(to: CGPoint(x: w * 0.50, y: h * 0.11))
        p.addLine(to: CGPoint(x: w * 0.45, y: h * 0.19))
        p.addQuadCurve(to: CGPoint(x: w * 0.22, y: h * 0.45), control: CGPoint(x: w * 0.31, y: h * 0.25))
        p.addQuadCurve(to: CGPoint(x: w * 0.29, y: h * 0.54), control: CGPoint(x: w * 0.20, y: h * 0.53))
        p.addLine(to: CGPoint(x: w * 0.45, y: h * 0.46))
        p.addQuadCurve(to: CGPoint(x: w * 0.34, y: h * 0.72), control: CGPoint(x: w * 0.52, y: h * 0.56))
        p.addLine(to: CGPoint(x: w * 0.26, y: h * 0.77))
        p.closeSubpath()
        return p
    }
}

private struct KnightDetailShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.addEllipse(in: CGRect(x: w * 0.38, y: h * 0.30, width: w * 0.06, height: h * 0.06))
        p.move(to: CGPoint(x: w * 0.29, y: h * 0.78))
        p.addLine(to: CGPoint(x: w * 0.73, y: h * 0.78))
        return p
    }
}

private struct BishopBodyShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.addEllipse(in: CGRect(x: w * 0.44, y: h * 0.11, width: w * 0.12, height: h * 0.10))
        p.move(to: CGPoint(x: w * 0.50, y: h * 0.21))
        p.addQuadCurve(to: CGPoint(x: w * 0.67, y: h * 0.52), control: CGPoint(x: w * 0.70, y: h * 0.34))
        p.addQuadCurve(to: CGPoint(x: w * 0.62, y: h * 0.70), control: CGPoint(x: w * 0.66, y: h * 0.63))
        p.addLine(to: CGPoint(x: w * 0.76, y: h * 0.78))
        p.addLine(to: CGPoint(x: w * 0.76, y: h * 0.87))
        p.addLine(to: CGPoint(x: w * 0.24, y: h * 0.87))
        p.addLine(to: CGPoint(x: w * 0.24, y: h * 0.78))
        p.addLine(to: CGPoint(x: w * 0.38, y: h * 0.70))
        p.addQuadCurve(to: CGPoint(x: w * 0.33, y: h * 0.52), control: CGPoint(x: w * 0.34, y: h * 0.63))
        p.addQuadCurve(to: CGPoint(x: w * 0.50, y: h * 0.21), control: CGPoint(x: w * 0.30, y: h * 0.34))
        p.closeSubpath()
        return p
    }
}

private struct BishopDetailShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: w * 0.43, y: h * 0.45))
        p.addLine(to: CGPoint(x: w * 0.57, y: h * 0.45))
        p.move(to: CGPoint(x: w * 0.50, y: h * 0.37))
        p.addLine(to: CGPoint(x: w * 0.50, y: h * 0.53))
        p.move(to: CGPoint(x: w * 0.37, y: h * 0.70))
        p.addLine(to: CGPoint(x: w * 0.63, y: h * 0.70))
        p.move(to: CGPoint(x: w * 0.27, y: h * 0.78))
        p.addLine(to: CGPoint(x: w * 0.73, y: h * 0.78))
        return p
    }
}

private struct QueenBodyShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        let tips: [(CGFloat, CGFloat)] = [(0.18, 0.28), (0.33, 0.21), (0.50, 0.17), (0.67, 0.21), (0.82, 0.28)]
        for (tx, ty) in tips {
            p.addEllipse(in: CGRect(x: w * (tx - 0.035), y: h * (ty - 0.035), width: w * 0.07, height: h * 0.07))
        }
        p.move(to: CGPoint(x: w * 0.20, y: h * 0.33))
        p.addLine(to: CGPoint(x: w * 0.33, y: h * 0.52))
        p.addLine(to: CGPoint(x: w * 0.34, y: h * 0.26))
        p.addLine(to: CGPoint(x: w * 0.46, y: h * 0.48))
        p.addLine(to: CGPoint(x: w * 0.50, y: h * 0.22))
        p.addLine(to: CGPoint(x: w * 0.54, y: h * 0.48))
        p.addLine(to: CGPoint(x: w * 0.66, y: h * 0.26))
        p.addLine(to: CGPoint(x: w * 0.67, y: h * 0.52))
        p.addLine(to: CGPoint(x: w * 0.80, y: h * 0.33))
        p.addLine(to: CGPoint(x: w * 0.70, y: h * 0.71))
        p.addLine(to: CGPoint(x: w * 0.77, y: h * 0.78))
        p.addLine(to: CGPoint(x: w * 0.77, y: h * 0.87))
        p.addLine(to: CGPoint(x: w * 0.23, y: h * 0.87))
        p.addLine(to: CGPoint(x: w * 0.23, y: h * 0.78))
        p.addLine(to: CGPoint(x: w * 0.30, y: h * 0.71))
        p.closeSubpath()
        return p
    }
}

private struct QueenDetailShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: w * 0.30, y: h * 0.70))
        p.addLine(to: CGPoint(x: w * 0.70, y: h * 0.70))
        p.move(to: CGPoint(x: w * 0.26, y: h * 0.78))
        p.addLine(to: CGPoint(x: w * 0.74, y: h * 0.78))
        return p
    }
}

private struct KingBodyShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: w * 0.50, y: h * 0.29))
        p.addQuadCurve(to: CGPoint(x: w * 0.79, y: h * 0.44), control: CGPoint(x: w * 0.70, y: h * 0.26))
        p.addQuadCurve(to: CGPoint(x: w * 0.70, y: h * 0.71), control: CGPoint(x: w * 0.80, y: h * 0.58))
        p.addLine(to: CGPoint(x: w * 0.77, y: h * 0.78))
        p.addLine(to: CGPoint(x: w * 0.77, y: h * 0.87))
        p.addLine(to: CGPoint(x: w * 0.23, y: h * 0.87))
        p.addLine(to: CGPoint(x: w * 0.23, y: h * 0.78))
        p.addLine(to: CGPoint(x: w * 0.30, y: h * 0.71))
        p.addQuadCurve(to: CGPoint(x: w * 0.21, y: h * 0.44), control: CGPoint(x: w * 0.20, y: h * 0.58))
        p.addQuadCurve(to: CGPoint(x: w * 0.50, y: h * 0.29), control: CGPoint(x: w * 0.30, y: h * 0.26))
        p.closeSubpath()
        return p
    }
}

private struct KingDetailShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: w * 0.50, y: h * 0.11))
        p.addLine(to: CGPoint(x: w * 0.50, y: h * 0.28))
        p.move(to: CGPoint(x: w * 0.41, y: h * 0.18))
        p.addLine(to: CGPoint(x: w * 0.59, y: h * 0.18))
        p.move(to: CGPoint(x: w * 0.50, y: h * 0.31))
        p.addLine(to: CGPoint(x: w * 0.50, y: h * 0.69))
        p.move(to: CGPoint(x: w * 0.30, y: h * 0.70))
        p.addLine(to: CGPoint(x: w * 0.70, y: h * 0.70))
        p.move(to: CGPoint(x: w * 0.26, y: h * 0.78))
        p.addLine(to: CGPoint(x: w * 0.74, y: h * 0.78))
        return p
    }
}
