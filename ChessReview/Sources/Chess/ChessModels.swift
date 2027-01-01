import SwiftUI

enum PieceColor: Int, Codable, CaseIterable {
    case white = 0
    case black = 1

    var opposite: PieceColor {
        self == .white ? .black : .white
    }

    var displayNameTR: String {
        self == .white ? "Beyaz" : "Siyah"
    }
}

enum PieceType: Int, Codable, CaseIterable {
    case pawn = 1
    case knight = 2
    case bishop = 3
    case rook = 4
    case queen = 5
    case king = 6

    var materialValue: Int {
        switch self {
        case .pawn: return 1
        case .knight, .bishop: return 3
        case .rook: return 5
        case .queen: return 9
        case .king: return 0
        }
    }

    var fenCharUpper: Character {
        switch self {
        case .pawn: return "P"
        case .knight: return "N"
        case .bishop: return "B"
        case .rook: return "R"
        case .queen: return "Q"
        case .king: return "K"
        }
    }

    var sanLetter: String {
        switch self {
        case .pawn: return ""
        case .knight: return "N"
        case .bishop: return "B"
        case .rook: return "R"
        case .queen: return "Q"
        case .king: return "K"
        }
    }

    var uciPromoChar: Character {
        switch self {
        case .queen: return "q"
        case .rook: return "r"
        case .bishop: return "b"
        case .knight: return "n"
        default: return "q"
        }
    }

    static func from(promoChar: Character) -> PieceType? {
        switch promoChar.lowercased().first {
        case "q": return .queen
        case "r": return .rook
        case "b": return .bishop
        case "n": return .knight
        default: return nil
        }
    }
}

struct ChessPiece: Equatable, Codable, Hashable {
    let color: PieceColor
    let type: PieceType

    var fenChar: Character {
        let ch = type.fenCharUpper
        return color == .white ? ch : Character(ch.lowercased())
    }

    static func from(fenChar: Character) -> ChessPiece? {
        let isWhite = fenChar.isUppercase
        let color: PieceColor = isWhite ? .white : .black
        let type: PieceType
        switch fenChar.uppercased().first {
        case "P": type = .pawn
        case "N": type = .knight
        case "B": type = .bishop
        case "R": type = .rook
        case "Q": type = .queen
        case "K": type = .king
        default: return nil
        }
        return ChessPiece(color: color, type: type)
    }
}

struct ChessMove: Equatable, Hashable, Codable {
    let from: Int
    let to: Int
    let promotion: PieceType?

    var uci: String {
        var s = Self.squareName(from) + Self.squareName(to)
        if let p = promotion {
            s.append(p.uciPromoChar)
        }
        return s
    }

    init(from: Int, to: Int, promotion: PieceType? = nil) {
        self.from = from
        self.to = to
        self.promotion = promotion
    }

    init?(uci: String) {
        let chars = Array(uci.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())
        guard chars.count >= 4,
              let ff = Self.fileIndex(chars[0]),
              let fr = Self.rankIndex(chars[1]),
              let tf = Self.fileIndex(chars[2]),
              let tr = Self.rankIndex(chars[3]) else { return nil }
        self.from = fr * 8 + ff
        self.to = tr * 8 + tf
        self.promotion = chars.count >= 5 ? PieceType.from(promoChar: chars[4]) : nil
    }

    static func squareName(_ sq: Int) -> String {
        let f = sq % 8
        let r = sq / 8
        let fc = Character(UnicodeScalar(97 + f)!)
        let rc = Character(UnicodeScalar(49 + r)!)
        return "\(fc)\(rc)"
    }

    static func squareIndex(_ name: String) -> Int? {
        let chars = Array(name.lowercased())
        guard chars.count == 2,
              let f = fileIndex(chars[0]),
              let r = rankIndex(chars[1]) else { return nil }
        return r * 8 + f
    }

    static func fileIndex(_ c: Character) -> Int? {
        guard let v = c.asciiValue, v >= 97 && v <= 104 else { return nil }
        return Int(v - 97)
    }

    static func rankIndex(_ c: Character) -> Int? {
        guard let v = c.asciiValue, v >= 49 && v <= 56 else { return nil }
        return Int(v - 49)
    }
}

enum MoveClassification: String, Codable, CaseIterable, Identifiable {
    case brilliant
    case great
    case best
    case excellent
    case good
    case book
    case inaccuracy
    case missed
    case mistake
    case blunder

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .brilliant: return "!!"
        case .great: return "!"
        case .best: return "★"
        case .excellent: return "✓"
        case .good: return "•"
        case .book: return "📖"
        case .inaccuracy: return "?!"
        case .missed: return "⊘"
        case .mistake: return "?"
        case .blunder: return "??"
        }
    }

    var badgeText: String {
        switch self {
        case .brilliant: return "!!"
        case .great: return "!"
        case .best: return "★"
        case .excellent: return "✓"
        case .good: return "✓"
        case .book: return "📖"
        case .inaccuracy: return "?!"
        case .missed: return "⊘"
        case .mistake: return "?"
        case .blunder: return "??"
        }
    }

    func title(isTR: Bool) -> String {
        switch self {
        case .brilliant: return isTR ? "Parlak" : "Brilliant"
        case .great: return isTR ? "Harika" : "Great"
        case .best: return isTR ? "En İyi" : "Best"
        case .excellent: return isTR ? "Mükemmel" : "Excellent"
        case .good: return isTR ? "İyi" : "Good"
        case .book: return isTR ? "Kitap" : "Book"
        case .inaccuracy: return isTR ? "Kusur" : "Inaccuracy"
        case .missed: return isTR ? "Kaçırılan Fırsat" : "Missed Win"
        case .mistake: return isTR ? "Hata" : "Mistake"
        case .blunder: return isTR ? "Büyük Hata" : "Blunder"
        }
    }

    var titleTR: String { title(isTR: true) }

    var color: Color {
        switch self {
        case .brilliant: return Color(red: 0.11, green: 0.68, blue: 0.65)
        case .great: return Color(red: 0.36, green: 0.55, blue: 0.69)
        case .best: return Color(red: 0.59, green: 0.74, blue: 0.29)
        case .excellent: return Color(red: 0.59, green: 0.74, blue: 0.29)
        case .good: return Color(red: 0.50, green: 0.65, blue: 0.31)
        case .book: return Color(red: 0.66, green: 0.55, blue: 0.39)
        case .inaccuracy: return Color(red: 0.97, green: 0.78, blue: 0.19)
        case .missed: return Color(red: 0.91, green: 0.38, blue: 0.25)
        case .mistake: return Color(red: 0.90, green: 0.57, blue: 0.17)
        case .blunder: return Color(red: 0.79, green: 0.20, blue: 0.19)
        }
    }
}

struct EngineEval: Equatable, Codable {
    var whiteCP: Int
    var isMate: Bool
    var mateWhite: Int

    static let start = EngineEval(whiteCP: 20, isMate: false, mateWhite: 0)

    var whitePawns: Double {
        Double(whiteCP) / 100.0
    }

    func winProbability(for color: PieceColor) -> Double {
        if isMate {
            if mateWhite == 0 { return 50.0 }
            let whiteWins = mateWhite > 0
            return (color == .white) ? (whiteWins ? 100.0 : 0.0) : (whiteWins ? 0.0 : 100.0)
        }
        let cp = Double(color == .white ? whiteCP : -whiteCP)
        let w = 50.0 + 50.0 * (2.0 / (1.0 + exp(-0.00368208 * cp)) - 1.0)
        return min(100.0, max(0.0, w))
    }

    var formattedLabel: String {
        if isMate {
            return mateWhite > 0 ? "M\(mateWhite)" : "-M\(abs(mateWhite))"
        }
        let p = whitePawns
        if abs(p) < 0.05 { return "0.0" }
        return String(format: "%+.1f", p)
    }

    var barWhiteFraction: Double {
        if isMate {
            return mateWhite > 0 ? 0.97 : 0.03
        }
        return min(0.96, max(0.04, winProbability(for: .white) / 100.0))
    }
}

struct EngineLineInfo: Equatable, Codable, Identifiable {
    var id: Int { rank }
    let rank: Int
    let bestMoveUCI: String
    let pvUCI: [String]
    let pvSAN: [String]
    let eval: EngineEval
}

struct AnalyzedMove: Equatable, Codable, Identifiable {
    var id: Int { ply }
    let ply: Int
    let color: PieceColor
    let moveNumber: Int
    let san: String
    let uci: String
    let fromSquare: Int
    let toSquare: Int
    let fenBefore: String
    let fenAfter: String
    let clockText: String?
    let evalBefore: EngineEval
    let evalAfter: EngineEval
    let bestMoveUCI: String
    let bestMoveSAN: String
    let bestLineUCI: [String]
    let bestLineSAN: [String]
    let topLines: [EngineLineInfo]
    let winPctLoss: Double
    let accuracy: Double
    let classification: MoveClassification
    let commentTR: String
    let opponentPlan: String?
    let betterIdea: String?
    let openingName: String?

    init(
        ply: Int,
        color: PieceColor,
        moveNumber: Int,
        san: String,
        uci: String,
        fromSquare: Int,
        toSquare: Int,
        fenBefore: String,
        fenAfter: String,
        clockText: String?,
        evalBefore: EngineEval,
        evalAfter: EngineEval,
        bestMoveUCI: String,
        bestMoveSAN: String,
        bestLineUCI: [String],
        bestLineSAN: [String],
        topLines: [EngineLineInfo],
        winPctLoss: Double,
        accuracy: Double,
        classification: MoveClassification,
        commentTR: String,
        opponentPlan: String? = nil,
        betterIdea: String? = nil,
        openingName: String?
    ) {
        self.ply = ply
        self.color = color
        self.moveNumber = moveNumber
        self.san = san
        self.uci = uci
        self.fromSquare = fromSquare
        self.toSquare = toSquare
        self.fenBefore = fenBefore
        self.fenAfter = fenAfter
        self.clockText = clockText
        self.evalBefore = evalBefore
        self.evalAfter = evalAfter
        self.bestMoveUCI = bestMoveUCI
        self.bestMoveSAN = bestMoveSAN
        self.bestLineUCI = bestLineUCI
        self.bestLineSAN = bestLineSAN
        self.topLines = topLines
        self.winPctLoss = winPctLoss
        self.accuracy = accuracy
        self.classification = classification
        self.commentTR = commentTR
        self.opponentPlan = opponentPlan
        self.betterIdea = betterIdea
        self.openingName = openingName
    }
}

struct SideReviewStats: Equatable, Codable {
    var accuracy: Double
    var counts: [String: Int]

    func count(for cls: MoveClassification) -> Int {
        counts[cls.rawValue] ?? 0
    }
}

struct GameReviewReport: Equatable, Codable {
    let depth: Int
    let whiteStats: SideReviewStats
    let blackStats: SideReviewStats
    let analyzedMoves: [AnalyzedMove]
    let openingName: String?
    let completedAt: Date
}

struct ChessGameRecord: Identifiable, Codable, Equatable {
    let id: String
    let sourceURL: String?
    let whiteName: String
    let blackName: String
    let whiteRating: Int?
    let blackRating: Int?
    let result: String
    let timeClass: String
    let timeControl: String
    let endTime: Date
    let initialFEN: String
    let pgn: String
    let openingName: String?
    let ecoCode: String?
    var review: GameReviewReport?

    func perspectiveResult(for username: String, isTR: Bool = true) -> String {
        let low = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !low.isEmpty else { return result }
        let isWhite = whiteName.lowercased() == low
        let isBlack = blackName.lowercased() == low
        if !isWhite && !isBlack { return result }
        if result == "1/2-1/2" { return isTR ? "Berabere" : "Draw" }
        if result == "1-0" { return isWhite ? (isTR ? "Kazandın" : "Won") : (isTR ? "Kaybettin" : "Lost") }
        if result == "0-1" { return isBlack ? (isTR ? "Kazandın" : "Won") : (isTR ? "Kaybettin" : "Lost") }
        return result
    }

    func userWon(username: String) -> Bool? {
        let low = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !low.isEmpty else { return nil }
        if result == "1/2-1/2" { return nil }
        if whiteName.lowercased() == low { return result == "1-0" }
        if blackName.lowercased() == low { return result == "0-1" }
        return nil
    }
}

enum BoardTheme: String, CaseIterable, Identifiable, Codable {
    case classicGreen = "Klasik Yeşil"
    case tournamentBlue = "Turnuva Mavi"
    case walnut = "Ahşap"
    case darkSlate = "Koyu Taş"

    var id: String { rawValue }

    func displayName(isTR: Bool) -> String {
        switch self {
        case .classicGreen: return isTR ? "Klasik Yeşil" : "Classic Green"
        case .tournamentBlue: return isTR ? "Turnuva Mavi" : "Tournament Blue"
        case .walnut: return isTR ? "Ahşap" : "Wood"
        case .darkSlate: return isTR ? "Koyu Taş" : "Dark Slate"
        }
    }

    var lightColor: Color {
        switch self {
        case .classicGreen: return Color(red: 0.933, green: 0.933, blue: 0.824)
        case .tournamentBlue: return Color(red: 0.918, green: 0.937, blue: 0.957)
        case .walnut: return Color(red: 0.941, green: 0.851, blue: 0.710)
        case .darkSlate: return Color(red: 0.659, green: 0.686, blue: 0.718)
        }
    }

    var darkColor: Color {
        switch self {
        case .classicGreen: return Color(red: 0.463, green: 0.588, blue: 0.337)
        case .tournamentBlue: return Color(red: 0.294, green: 0.451, blue: 0.600)
        case .walnut: return Color(red: 0.710, green: 0.533, blue: 0.388)
        case .darkSlate: return Color(red: 0.369, green: 0.408, blue: 0.451)
        }
    }
}

enum PlaybackSpeed: String, CaseIterable, Identifiable, Codable {
    case slow
    case normal
    case fast
    case instant

    var id: String { rawValue }

    func displayName(isTR: Bool) -> String {
        switch self {
        case .slow: return isTR ? "Yavaş" : "Slow"
        case .normal: return isTR ? "Normal" : "Normal"
        case .fast: return isTR ? "Hızlı" : "Fast"
        case .instant: return isTR ? "Anlık" : "Instant"
        }
    }

    var stepDelayNanoseconds: UInt64 {
        switch self {
        case .slow: return 900_000_000
        case .normal: return 560_000_000
        case .fast: return 310_000_000
        case .instant: return 0
        }
    }

    var glideDurationSeconds: Double {
        switch self {
        case .slow: return 0.38
        case .normal: return 0.24
        case .fast: return 0.13
        case .instant: return 0.0
        }
    }
}
