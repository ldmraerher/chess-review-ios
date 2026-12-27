import SwiftUI

struct EvalBarView: View {
    let eval: EngineEval
    let flipped: Bool

    var body: some View {
        GeometryReader { geo in
            let h = geo.size.height
            let whiteFrac = CGFloat(eval.barWhiteFraction)
            let whiteHeight = h * whiteFrac
            let blackHeight = h - whiteHeight

            ZStack {
                VStack(spacing: 0) {
                    if flipped {
                        Rectangle()
                            .fill(Color(red: 0.94, green: 0.94, blue: 0.93))
                            .frame(height: whiteHeight)
                        Rectangle()
                            .fill(Color(red: 0.17, green: 0.16, blue: 0.15))
                            .frame(height: blackHeight)
                    } else {
                        Rectangle()
                            .fill(Color(red: 0.17, green: 0.16, blue: 0.15))
                            .frame(height: blackHeight)
                        Rectangle()
                            .fill(Color(red: 0.94, green: 0.94, blue: 0.93))
                            .frame(height: whiteHeight)
                    }
                }
                .animation(.easeInOut(duration: 0.25), value: eval.barWhiteFraction)

                VStack {
                    if whiteFrac >= 0.5 {
                        Spacer()
                        Text(eval.formattedLabel)
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundColor(Color(red: 0.15, green: 0.14, blue: 0.13))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .padding(.vertical, 4)
                    } else {
                        Text(eval.formattedLabel)
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .padding(.vertical, 4)
                        Spacer()
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )
        }
        .frame(width: 24)
    }
}

struct EvalGraphView: View {
    let moves: [AnalyzedMove]
    let currentPlyIndex: Int
    let onSelectPly: (Int) -> Void

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let midY = h / 2.0
            let totalPoints = max(1, moves.count)

            ZStack {
                Color(red: 0.14, green: 0.13, blue: 0.12)

                // Center equilibrium line
                Path { p in
                    p.move(to: CGPoint(x: 0, y: midY))
                    p.addLine(to: CGPoint(x: w, y: midY))
                }
                .stroke(Color.white.opacity(0.18), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))

                if !moves.isEmpty {
                    // White advantage filled area
                    Path { p in
                        p.move(to: CGPoint(x: 0, y: h))
                        p.addLine(to: CGPoint(x: 0, y: yPos(for: .start, height: h)))
                        for (idx, m) in moves.enumerated() {
                            let x = w * CGFloat(idx + 1) / CGFloat(totalPoints)
                            let y = yPos(for: m.evalAfter, height: h)
                            p.addLine(to: CGPoint(x: x, y: y))
                        }
                        p.addLine(to: CGPoint(x: w, y: h))
                        p.closeSubpath()
                    }
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.88), Color.white.opacity(0.55)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    // Key move markers (blunders, mistakes, brilliant, great)
                    ForEach(moves) { m in
                        if m.classification == .blunder || m.classification == .mistake || m.classification == .brilliant || m.classification == .great {
                            let x = w * CGFloat(m.ply + 1) / CGFloat(totalPoints)
                            let y = yPos(for: m.evalAfter, height: h)
                            Circle()
                                .fill(m.classification.color)
                                .frame(width: 6, height: 6)
                                .overlay(Circle().stroke(.white, lineWidth: 0.8))
                                .position(x: x, y: y)
                        }
                    }

                    // Current ply vertical indicator
                    let clampedIdx = max(-1, min(moves.count - 1, currentPlyIndex))
                    let curX = w * CGFloat(clampedIdx + 1) / CGFloat(totalPoints)
                    Path { p in
                        p.move(to: CGPoint(x: curX, y: 0))
                        p.addLine(to: CGPoint(x: curX, y: h))
                    }
                    .stroke(Color(red: 0.51, green: 0.71, blue: 0.30), lineWidth: 2)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { val in
                        guard !moves.isEmpty else { return }
                        let frac = max(0, min(1, val.location.x / max(1, w)))
                        let idx = Int(round(frac * CGFloat(moves.count))) - 1
                        onSelectPly(max(-1, min(moves.count - 1, idx)))
                    }
            )
        }
        .frame(height: 68)
    }

    private func yPos(for eval: EngineEval, height: CGFloat) -> CGFloat {
        // 1.0 means white completely winning (top y = 0), 0.0 means black winning (bottom y = height)
        let frac = CGFloat(eval.barWhiteFraction)
        return height * (1.0 - frac)
    }
}
