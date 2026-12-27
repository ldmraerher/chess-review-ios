import Foundation

struct ChessPosition: Equatable {
    static let startFEN = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

    var squares: [ChessPiece?]
    var sideToMove: PieceColor
    var castleWK: Bool
    var castleWQ: Bool
    var castleBK: Bool
    var castleBQ: Bool
    var epSquare: Int?
    var halfmoveClock: Int
    var fullmoveNumber: Int

    init(fen: String = ChessPosition.startFEN) {
        var sqs = [ChessPiece?](repeating: nil, count: 64)
        let parts = fen.split(separator: " ", omittingEmptySubsequences: true)
        if let placement = parts.first {
            var sq = 56
            for ch in placement {
                if ch == "/" {
                    sq -= 16
                } else if let n = Int(String(ch)), n >= 1 && n <= 8 {
                    sq += n
                } else if let p = ChessPiece.from(fenChar: ch) {
                    if sq >= 0 && sq < 64 { sqs[sq] = p }
                    sq += 1
                }
            }
        }
        self.squares = sqs
        self.sideToMove = (parts.count > 1 && parts[1].lowercased() == "b") ? .black : .white
        let cas = parts.count > 2 ? String(parts[2]) : "KQkq"
        self.castleWK = cas.contains("K")
        self.castleWQ = cas.contains("Q")
        self.castleBK = cas.contains("k")
        self.castleBQ = cas.contains("q")
        if parts.count > 3 && parts[3] != "-" {
            self.epSquare = ChessMove.squareIndex(String(parts[3]))
        } else {
            self.epSquare = nil
        }
        self.halfmoveClock = parts.count > 4 ? (Int(parts[4]) ?? 0) : 0
        self.fullmoveNumber = parts.count > 5 ? max(1, Int(parts[5]) ?? 1) : 1
    }

    func toFEN() -> String {
        var out = ""
        for r in stride(from: 7, through: 0, by: -1) {
            var empty = 0
            for f in 0..<8 {
                if let p = squares[r * 8 + f] {
                    if empty > 0 { out.append(String(empty)); empty = 0 }
                    out.append(p.fenChar)
                } else {
                    empty += 1
                }
            }
            if empty > 0 { out.append(String(empty)) }
            if r > 0 { out.append("/") }
        }
        out.append(sideToMove == .white ? " w " : " b ")
        var cas = ""
        if castleWK { cas.append("K") }
        if castleWQ { cas.append("Q") }
        if castleBK { cas.append("k") }
        if castleBQ { cas.append("q") }
        out.append(cas.isEmpty ? "-" : cas)
        out.append(" ")
        if let ep = epSquare {
            out.append(ChessMove.squareName(ep))
        } else {
            out.append("-")
        }
        out.append(" \(halfmoveClock) \(fullmoveNumber)")
        return out
    }

    func kingSquare(for color: PieceColor) -> Int? {
        for sq in 0..<64 {
            if let p = squares[sq], p.color == color && p.type == .king {
                return sq
            }
        }
        return nil
    }

    func isSquareAttacked(_ sq: Int, by attacker: PieceColor) -> Bool {
        let f = sq % 8
        let r = sq / 8

        let pawnDir = (attacker == .white) ? -1 : 1
        for df in [-1, 1] {
            let pf = f + df
            let pr = r + pawnDir
            if pf >= 0 && pf < 8 && pr >= 0 && pr < 8 {
                if let p = squares[pr * 8 + pf], p.color == attacker && p.type == .pawn {
                    return true
                }
            }
        }

        let knightOffsets = [(-2,-1),(-2,1),(-1,-2),(-1,2),(1,-2),(1,2),(2,-1),(2,1)]
        for (df, dr) in knightOffsets {
            let nf = f + df, nr = r + dr
            if nf >= 0 && nf < 8 && nr >= 0 && nr < 8 {
                if let p = squares[nr * 8 + nf], p.color == attacker && p.type == .knight {
                    return true
                }
            }
        }

        for dr in -1...1 {
            for df in -1...1 where !(dr == 0 && df == 0) {
                let kf = f + df, kr = r + dr
                if kf >= 0 && kf < 8 && kr >= 0 && kr < 8 {
                    if let p = squares[kr * 8 + kf], p.color == attacker && p.type == .king {
                        return true
                    }
                }
            }
        }

        let orthoDirs = [(1,0),(-1,0),(0,1),(0,-1)]
        for (df, dr) in orthoDirs {
            var cf = f + df, cr = r + dr
            while cf >= 0 && cf < 8 && cr >= 0 && cr < 8 {
                if let p = squares[cr * 8 + cf] {
                    if p.color == attacker && (p.type == .rook || p.type == .queen) {
                        return true
                    }
                    break
                }
                cf += df; cr += dr
            }
        }

        let diagDirs = [(1,1),(1,-1),(-1,1),(-1,-1)]
        for (df, dr) in diagDirs {
            var cf = f + df, cr = r + dr
            while cf >= 0 && cf < 8 && cr >= 0 && cr < 8 {
                if let p = squares[cr * 8 + cf] {
                    if p.color == attacker && (p.type == .bishop || p.type == .queen) {
                        return true
                    }
                    break
                }
                cf += df; cr += dr
            }
        }

        return false
    }

    func isInCheck(_ color: PieceColor) -> Bool {
        guard let kSq = kingSquare(for: color) else { return false }
        return isSquareAttacked(kSq, by: color.opposite)
    }

    func legalMoves() -> [ChessMove] {
        var moves: [ChessMove] = []
        moves.reserveCapacity(40)
        let us = sideToMove
        let them = us.opposite

        for sq in 0..<64 {
            guard let piece = squares[sq], piece.color == us else { continue }
            let f = sq % 8
            let r = sq / 8

            switch piece.type {
            case .pawn:
                let dir = (us == .white) ? 1 : -1
                let startRank = (us == .white) ? 1 : 6
                let promoRank = (us == .white) ? 7 : 0
                let oneRank = r + dir
                if oneRank >= 0 && oneRank < 8 {
                    let fwd = oneRank * 8 + f
                    if squares[fwd] == nil {
                        if oneRank == promoRank {
                            for pt in [PieceType.queen, .rook, .bishop, .knight] {
                                appendIfLegal(ChessMove(from: sq, to: fwd, promotion: pt), into: &moves)
                            }
                        } else {
                            appendIfLegal(ChessMove(from: sq, to: fwd), into: &moves)
                            if r == startRank {
                                let twoSq = (r + 2 * dir) * 8 + f
                                if squares[twoSq] == nil {
                                    appendIfLegal(ChessMove(from: sq, to: twoSq), into: &moves)
                                }
                            }
                        }
                    }
                    for df in [-1, 1] {
                        let cf = f + df
                        guard cf >= 0 && cf < 8 else { continue }
                        let capSq = oneRank * 8 + cf
                        if let target = squares[capSq], target.color == them {
                            if oneRank == promoRank {
                                for pt in [PieceType.queen, .rook, .bishop, .knight] {
                                    appendIfLegal(ChessMove(from: sq, to: capSq, promotion: pt), into: &moves)
                                }
                            } else {
                                appendIfLegal(ChessMove(from: sq, to: capSq), into: &moves)
                            }
                        } else if epSquare == capSq {
                            appendIfLegal(ChessMove(from: sq, to: capSq), into: &moves)
                        }
                    }
                }

            case .knight:
                for (df, dr) in [(-2,-1),(-2,1),(-1,-2),(-1,2),(1,-2),(1,2),(2,-1),(2,1)] {
                    let nf = f + df, nr = r + dr
                    guard nf >= 0 && nf < 8 && nr >= 0 && nr < 8 else { continue }
                    let to = nr * 8 + nf
                    if squares[to]?.color != us {
                        appendIfLegal(ChessMove(from: sq, to: to), into: &moves)
                    }
                }

            case .bishop:
                addSlidingMoves(from: sq, dirs: [(1,1),(1,-1),(-1,1),(-1,-1)], us: us, into: &moves)

            case .rook:
                addSlidingMoves(from: sq, dirs: [(1,0),(-1,0),(0,1),(0,-1)], us: us, into: &moves)

            case .queen:
                addSlidingMoves(from: sq, dirs: [(1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)], us: us, into: &moves)

            case .king:
                for dr in -1...1 {
                    for df in -1...1 where !(dr == 0 && df == 0) {
                        let nf = f + df, nr = r + dr
                        guard nf >= 0 && nf < 8 && nr >= 0 && nr < 8 else { continue }
                        let to = nr * 8 + nf
                        if squares[to]?.color != us {
                            appendIfLegal(ChessMove(from: sq, to: to), into: &moves)
                        }
                    }
                }
                if us == .white && sq == 4 {
                    if castleWK && squares[5] == nil && squares[6] == nil,
                       let rPiece = squares[7], rPiece == ChessPiece(color: .white, type: .rook),
                       !isSquareAttacked(4, by: .black) && !isSquareAttacked(5, by: .black) && !isSquareAttacked(6, by: .black) {
                        moves.append(ChessMove(from: 4, to: 6))
                    }
                    if castleWQ && squares[3] == nil && squares[2] == nil && squares[1] == nil,
                       let rPiece = squares[0], rPiece == ChessPiece(color: .white, type: .rook),
                       !isSquareAttacked(4, by: .black) && !isSquareAttacked(3, by: .black) && !isSquareAttacked(2, by: .black) {
                        moves.append(ChessMove(from: 4, to: 2))
                    }
                } else if us == .black && sq == 60 {
                    if castleBK && squares[61] == nil && squares[62] == nil,
                       let rPiece = squares[63], rPiece == ChessPiece(color: .black, type: .rook),
                       !isSquareAttacked(60, by: .white) && !isSquareAttacked(61, by: .white) && !isSquareAttacked(62, by: .white) {
                        moves.append(ChessMove(from: 60, to: 62))
                    }
                    if castleBQ && squares[59] == nil && squares[58] == nil && squares[57] == nil,
                       let rPiece = squares[56], rPiece == ChessPiece(color: .black, type: .rook),
                       !isSquareAttacked(60, by: .white) && !isSquareAttacked(59, by: .white) && !isSquareAttacked(58, by: .white) {
                        moves.append(ChessMove(from: 60, to: 58))
                    }
                }
            }
        }
        return moves
    }

    private func addSlidingMoves(from sq: Int, dirs: [(Int, Int)], us: PieceColor, into moves: inout [ChessMove]) {
        let f = sq % 8, r = sq / 8
        for (df, dr) in dirs {
            var cf = f + df, cr = r + dr
            while cf >= 0 && cf < 8 && cr >= 0 && cr < 8 {
                let to = cr * 8 + cf
                if let p = squares[to] {
                    if p.color != us {
                        appendIfLegal(ChessMove(from: sq, to: to), into: &moves)
                    }
                    break
                } else {
                    appendIfLegal(ChessMove(from: sq, to: to), into: &moves)
                }
                cf += df; cr += dr
            }
        }
    }

    private func appendIfLegal(_ move: ChessMove, into moves: inout [ChessMove]) {
        let next = applyingUnsafe(move)
        if !next.isInCheck(sideToMove) {
            moves.append(move)
        }
    }

    func applyingUnsafe(_ move: ChessMove) -> ChessPosition {
        var next = self
        guard let piece = next.squares[move.from] else { return next }
        let captured = next.squares[move.to]
        let isEnPassant = (piece.type == .pawn && move.to == epSquare && captured == nil)

        next.squares[move.from] = nil
        if isEnPassant {
            let capSq = (piece.color == .white) ? move.to - 8 : move.to + 8
            if capSq >= 0 && capSq < 64 { next.squares[capSq] = nil }
        }

        if piece.type == .king {
            if move.from == 4 && move.to == 6 {
                next.squares[5] = next.squares[7]; next.squares[7] = nil
            } else if move.from == 4 && move.to == 2 {
                next.squares[3] = next.squares[0]; next.squares[0] = nil
            } else if move.from == 60 && move.to == 62 {
                next.squares[61] = next.squares[63]; next.squares[63] = nil
            } else if move.from == 60 && move.to == 58 {
                next.squares[59] = next.squares[56]; next.squares[56] = nil
            }
            if piece.color == .white { next.castleWK = false; next.castleWQ = false }
            else { next.castleBK = false; next.castleBQ = false }
        }

        if move.from == 0 || move.to == 0 { next.castleWQ = false }
        if move.from == 7 || move.to == 7 { next.castleWK = false }
        if move.from == 56 || move.to == 56 { next.castleBQ = false }
        if move.from == 63 || move.to == 63 { next.castleBK = false }

        if let promo = move.promotion, piece.type == .pawn {
            next.squares[move.to] = ChessPiece(color: piece.color, type: promo)
        } else {
            next.squares[move.to] = piece
        }

        if piece.type == .pawn && abs(move.to - move.from) == 16 {
            next.epSquare = (move.from + move.to) / 2
        } else {
            next.epSquare = nil
        }

        if piece.type == .pawn || captured != nil || isEnPassant {
            next.halfmoveClock = 0
        } else {
            next.halfmoveClock += 1
        }
        if sideToMove == .black {
            next.fullmoveNumber += 1
        }
        next.sideToMove = sideToMove.opposite
        return next
    }

    func applying(uci: String) -> (ChessPosition, ChessMove)? {
        guard let target = ChessMove(uci: uci) else { return nil }
        for m in legalMoves() {
            if m.from == target.from && m.to == target.to && m.promotion == target.promotion {
                return (applyingUnsafe(m), m)
            }
        }
        return nil
    }

    func san(for move: ChessMove) -> String {
        guard let piece = squares[move.from] else { return move.uci }
        let next = applyingUnsafe(move)
        let inCheck = next.isInCheck(next.sideToMove)
        let hasReply = !next.legalMoves().isEmpty
        let checkSuffix = inCheck ? (hasReply ? "+" : "#") : ""

        if piece.type == .king && abs((move.to % 8) - (move.from % 8)) == 2 {
            return ((move.to % 8) == 6 ? "O-O" : "O-O-O") + checkSuffix
        }

        let isCapture = (squares[move.to] != nil) || (piece.type == .pawn && move.to == epSquare)
        var s = ""
        if piece.type == .pawn {
            if isCapture {
                let fileChar = Character(UnicodeScalar(97 + (move.from % 8))!)
                s.append(fileChar)
            }
        } else {
            s.append(piece.type.sanLetter)
            let peers = legalMoves().filter {
                $0.to == move.to && $0.from != move.from && squares[$0.from] == piece
            }
            if !peers.isEmpty {
                let sameFile = peers.contains { ($0.from % 8) == (move.from % 8) }
                let sameRank = peers.contains { ($0.from / 8) == (move.from / 8) }
                if !sameFile {
                    s.append(Character(UnicodeScalar(97 + (move.from % 8))!))
                } else if !sameRank {
                    s.append(Character(UnicodeScalar(49 + (move.from / 8))!))
                } else {
                    s.append(ChessMove.squareName(move.from))
                }
            }
        }
        if isCapture { s.append("x") }
        s.append(ChessMove.squareName(move.to))
        if let promo = move.promotion {
            s.append("=\(promo.fenCharUpper)")
        }
        s.append(checkSuffix)
        return s
    }

    func sanLine(fromUCI ucis: [String]) -> [String] {
        var pos = self
        var result: [String] = []
        for u in ucis {
            guard let (next, move) = pos.applying(uci: u) else { break }
            result.append(pos.san(for: move))
            pos = next
        }
        return result
    }

    func materialCount(for color: PieceColor) -> Int {
        var sum = 0
        for p in squares {
            if let p = p, p.color == color {
                sum += p.type.materialValue
            }
        }
        return sum
    }

    func capturedPieces() -> (whiteCaptured: [PieceType], blackCaptured: [PieceType], whiteAdvantage: Int) {
        let starting: [PieceType: Int] = [.queen: 1, .rook: 2, .bishop: 2, .knight: 2, .pawn: 8]
        var curW: [PieceType: Int] = [:]
        var curB: [PieceType: Int] = [:]
        for p in squares {
            guard let p = p, p.type != .king else { continue }
            if p.color == .white { curW[p.type, default: 0] += 1 }
            else { curB[p.type, default: 0] += 1 }
        }
        var whiteCaptured: [PieceType] = []
        var blackCaptured: [PieceType] = []
        let order: [PieceType] = [.queen, .rook, .bishop, .knight, .pawn]
        for t in order {
            let missingBlack = max(0, (starting[t] ?? 0) - (curB[t] ?? 0))
            for _ in 0..<missingBlack { whiteCaptured.append(t) }
            let missingWhite = max(0, (starting[t] ?? 0) - (curW[t] ?? 0))
            for _ in 0..<missingWhite { blackCaptured.append(t) }
        }
        let adv = materialCount(for: .white) - materialCount(for: .black)
        return (whiteCaptured, blackCaptured, adv)
    }

    func findMove(matchingSAN rawSan: String) -> ChessMove? {
        var cleaned = rawSan.trimmingCharacters(in: .whitespacesAndNewlines)
        while let last = cleaned.last, "+#!?".contains(last) {
            cleaned.removeLast()
        }
        cleaned = cleaned.replacingOccurrences(of: "0-0-0", with: "O-O-O")
        cleaned = cleaned.replacingOccurrences(of: "0-0", with: "O-O")

        let allLegal = legalMoves()
        if cleaned == "O-O" {
            let from = sideToMove == .white ? 4 : 60
            let to = sideToMove == .white ? 6 : 62
            return allLegal.first { $0.from == from && $0.to == to }
        }
        if cleaned == "O-O-O" {
            let from = sideToMove == .white ? 4 : 60
            let to = sideToMove == .white ? 2 : 58
            return allLegal.first { $0.from == from && $0.to == to }
        }

        var promo: PieceType? = nil
        if let eqIdx = cleaned.firstIndex(of: "=") {
            let after = cleaned[cleaned.index(after: eqIdx)...]
            if let pch = after.first {
                promo = PieceType.from(promoChar: pch)
            }
            cleaned = String(cleaned[..<eqIdx])
        } else if let last = cleaned.last, "QRBN".contains(last), cleaned.count >= 3 {
            promo = PieceType.from(promoChar: last)
            cleaned.removeLast()
        }

        cleaned = cleaned.replacingOccurrences(of: "x", with: "")
        guard cleaned.count >= 2 else { return nil }
        let destStr = String(cleaned.suffix(2))
        guard let toSq = ChessMove.squareIndex(destStr) else { return nil }
        var prefix = String(cleaned.dropLast(2))

        let pieceType: PieceType
        if let first = prefix.first, "KQRBN".contains(first) {
            switch first {
            case "K": pieceType = .king
            case "Q": pieceType = .queen
            case "R": pieceType = .rook
            case "B": pieceType = .bishop
            case "N": pieceType = .knight
            default: pieceType = .pawn
            }
            prefix.removeFirst()
        } else {
            pieceType = .pawn
        }

        var reqFile: Int? = nil
        var reqRank: Int? = nil
        for ch in prefix {
            if let f = ChessMove.fileIndex(ch) { reqFile = f }
            else if let r = ChessMove.rankIndex(ch) { reqRank = r }
        }

        return allLegal.first { m in
            guard m.to == toSq else { return false }
            guard let p = squares[m.from], p.color == sideToMove, p.type == pieceType else { return false }
            if m.promotion != promo { return false }
            if let rf = reqFile, (m.from % 8) != rf { return false }
            if let rr = reqRank, (m.from / 8) != rr { return false }
            return true
        }
    }
}
