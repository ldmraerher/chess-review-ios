import Foundation

struct ParsedMoveStep: Equatable {
    let ply: Int
    let color: PieceColor
    let moveNumber: Int
    let move: ChessMove
    let san: String
    let fenBefore: String
    let fenAfter: String
    let clockText: String?
}

struct ParsedPGNGame {
    let headers: [String: String]
    let startFEN: String
    let steps: [ParsedMoveStep]
    let result: String
}

enum PGNParser {
    static func parse(pgn: String) -> ParsedPGNGame? {
        let normalized = pgn.replacingOccurrences(of: "\r\n", with: "\n")
        var headers: [String: String] = [:]
        var bodyLines: [String] = []

        for line in normalized.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("[") && trimmed.hasSuffix("]") {
                if let (k, v) = parseHeaderLine(trimmed) {
                    headers[k] = v
                }
            } else {
                bodyLines.append(line)
            }
        }

        let startFEN = headers["FEN"] ?? ChessPosition.startFEN
        var pos = ChessPosition(fen: startFEN)
        let body = bodyLines.joined(separator: " ")
        let tokens = tokenizeMoves(body)

        var steps: [ParsedMoveStep] = []
        var ply = 0
        var lastClock: String? = nil

        for tok in tokens {
            switch tok {
            case .clock(let clk):
                if !steps.isEmpty {
                    let last = steps.removeLast()
                    steps.append(ParsedMoveStep(
                        ply: last.ply,
                        color: last.color,
                        moveNumber: last.moveNumber,
                        move: last.move,
                        san: last.san,
                        fenBefore: last.fenBefore,
                        fenAfter: last.fenAfter,
                        clockText: clk
                    ))
                } else {
                    lastClock = clk
                }
            case .san(let sanText):
                if sanText == "1-0" || sanText == "0-1" || sanText == "1/2-1/2" || sanText == "*" {
                    continue
                }
                if let move = pos.findMove(matchingSAN: sanText) {
                    let fenBefore = pos.toFEN()
                    let canonicalSAN = pos.san(for: move)
                    let moverColor = pos.sideToMove
                    let moveNum = pos.fullmoveNumber
                    pos = pos.applyingUnsafe(move)
                    let fenAfter = pos.toFEN()
                    steps.append(ParsedMoveStep(
                        ply: ply,
                        color: moverColor,
                        moveNumber: moveNum,
                        move: move,
                        san: canonicalSAN,
                        fenBefore: fenBefore,
                        fenAfter: fenAfter,
                        clockText: lastClock
                    ))
                    lastClock = nil
                    ply += 1
                }
            }
        }

        guard !steps.isEmpty || headers["FEN"] != nil else { return nil }
        let res = headers["Result"] ?? "*"
        return ParsedPGNGame(headers: headers, startFEN: startFEN, steps: steps, result: res)
    }

    static func makeRecord(fromPGN pgn: String, sourceURL: String? = nil, timeClass: String = "pgn", endTime: Date = Date(), id: String? = nil) -> ChessGameRecord? {
        guard let parsed = parse(pgn: pgn) else { return nil }
        let ucis = parsed.steps.map { $0.move.uci }
        let matchedOpening = OpeningBook.match(uciMoves: ucis)
        let ecoNameFromHeader = parsed.headers["ECOUrl"]?
            .components(separatedBy: "/").last?
            .replacingOccurrences(of: "-", with: " ")
        let opening = matchedOpening?.name ?? ecoNameFromHeader

        let white = parsed.headers["White"] ?? "Beyaz"
        let black = parsed.headers["Black"] ?? "Siyah"
        let wElo = parsed.headers["WhiteElo"].flatMap(Int.init)
        let bElo = parsed.headers["BlackElo"].flatMap(Int.init)
        let tc = parsed.headers["TimeControl"] ?? "-"
        let eco = parsed.headers["ECO"] ?? matchedOpening?.eco

        let stableID = id ?? sourceURL ?? "\(white)-\(black)-\(pgn.hashValue)"
        return ChessGameRecord(
            id: stableID,
            sourceURL: sourceURL ?? parsed.headers["Link"],
            whiteName: white,
            blackName: black,
            whiteRating: wElo,
            blackRating: bElo,
            result: parsed.result,
            timeClass: timeClass,
            timeControl: tc,
            endTime: endTime,
            initialFEN: parsed.startFEN,
            pgn: pgn,
            openingName: opening,
            ecoCode: eco,
            review: nil
        )
    }

    private static func parseHeaderLine(_ line: String) -> (String, String)? {
        let inner = line.dropFirst().dropLast().trimmingCharacters(in: .whitespaces)
        guard let spaceIdx = inner.firstIndex(of: " ") else { return nil }
        let key = String(inner[..<spaceIdx])
        var val = String(inner[inner.index(after: spaceIdx)...]).trimmingCharacters(in: .whitespaces)
        if val.hasPrefix("\"") && val.hasSuffix("\"") && val.count >= 2 {
            val = String(val.dropFirst().dropLast())
        }
        return (key, val)
    }

    private enum MoveToken {
        case san(String)
        case clock(String)
    }

    private static func tokenizeMoves(_ body: String) -> [MoveToken] {
        var result: [MoveToken] = []
        var i = body.startIndex
        var parenDepth = 0

        while i < body.endIndex {
            let c = body[i]
            if c == "{" {
                let start = body.index(after: i)
                if let end = body[start...].firstIndex(of: "}") {
                    let comment = String(body[start..<end])
                    if parenDepth == 0, let clk = extractClock(from: comment) {
                        result.append(.clock(clk))
                    }
                    i = body.index(after: end)
                } else {
                    break
                }
            } else if c == ";" {
                if let nl = body[i...].firstIndex(of: "\n") {
                    i = body.index(after: nl)
                } else {
                    break
                }
            } else if c == "(" {
                parenDepth += 1
                i = body.index(after: i)
            } else if c == ")" {
                parenDepth = max(0, parenDepth - 1)
                i = body.index(after: i)
            } else if parenDepth > 0 || c.isWhitespace {
                i = body.index(after: i)
            } else {
                var end = i
                while end < body.endIndex && !body[end].isWhitespace && !"{}();".contains(body[end]) {
                    end = body.index(after: end)
                }
                var word = String(body[i..<end])
                i = end
                if word.hasPrefix("$") { continue }
                if let dotIdx = word.lastIndex(of: ".") {
                    let afterDot = String(word[word.index(after: dotIdx)...])
                    if afterDot.isEmpty { continue }
                    word = afterDot
                }
                if word.allSatisfy({ $0.isNumber || $0 == "." }) { continue }
                if !word.isEmpty {
                    result.append(.san(word))
                }
            }
        }
        return result
    }

    private static func extractClock(from comment: String) -> String? {
        guard let range = comment.range(of: #"%clk\s+([0-9:.]+)"#, options: .regularExpression) else {
            return nil
        }
        let sub = String(comment[range])
        let comps = sub.split(separator: " ", omittingEmptySubsequences: true)
        guard let raw = comps.last else { return nil }
        var s = String(raw)
        if s.hasPrefix("0:") && s.count > 4 {
            s = String(s.dropFirst(2))
        }
        if let dot = s.firstIndex(of: ".") {
            let secsPart = s[..<dot]
            if secsPart.count > 2 {
                s = String(secsPart)
            }
        }
        return s
    }
}
