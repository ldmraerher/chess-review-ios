import Foundation

enum ChessComAPIError: LocalizedError {
    case invalidUsername
    case playerNotFound
    case networkError(String)
    case decodingError
    case noGamesFound

    var errorDescription: String? {
        switch self {
        case .invalidUsername: return "Geçerli bir Chess.com kullanıcı adı girin."
        case .playerNotFound: return "Chess.com kullanıcısı bulunamadı."
        case .networkError(let msg): return "Ağ hatası: \(msg)"
        case .decodingError: return "Chess.com yanıtı çözümlenemedi."
        case .noGamesFound: return "Bu kullanıcıya ait tamamlanmış standart satranç maçı bulunamadı."
        }
    }
}

struct ChessComPlayerProfile: Codable {
    let username: String
    let avatar: String?
    let title: String?
    let url: String?
}

private struct ArchivesResponse: Codable {
    let archives: [String]
}

private struct MonthlyGamesResponse: Codable {
    let games: [MonthlyGameDTO]
}

private struct MonthlyGameDTO: Codable {
    let url: String
    let pgn: String?
    let time_control: String?
    let end_time: TimeInterval?
    let rated: Bool?
    let time_class: String?
    let rules: String?
    let white: PlayerSideDTO?
    let black: PlayerSideDTO?
}

private struct PlayerSideDTO: Codable {
    let username: String?
    let rating: Int?
    let result: String?
}

final class ChessComAPI {
    static let shared = ChessComAPI()

    private let session: URLSession
    private let userAgent = "ChessReviewIOS/1.0 (https://github.com/ldmraerher/chess-review-ios)"

    private init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 15
        cfg.timeoutIntervalForResource = 25
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        self.session = URLSession(configuration: cfg)
    }

    private func makeRequest(url: URL) -> URLRequest {
        var req = URLRequest(url: url)
        req.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        return req
    }

    func fetchProfile(username: String) async throws -> ChessComPlayerProfile {
        let clean = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !clean.isEmpty,
              let url = URL(string: "https://api.chess.com/pub/player/\(clean)") else {
            throw ChessComAPIError.invalidUsername
        }
        let (data, resp) = try await session.data(for: makeRequest(url: url))
        if let http = resp as? HTTPURLResponse {
            if http.statusCode == 404 { throw ChessComAPIError.playerNotFound }
            if http.statusCode >= 400 { throw ChessComAPIError.networkError("HTTP \(http.statusCode)") }
        }
        return try JSONDecoder().decode(ChessComPlayerProfile.self, from: data)
    }

    func fetchRecentGames(username: String, limit: Int = 30) async throws -> [ChessGameRecord] {
        let clean = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !clean.isEmpty,
              let archURL = URL(string: "https://api.chess.com/pub/player/\(clean)/games/archives") else {
            throw ChessComAPIError.invalidUsername
        }

        let (archData, archResp) = try await session.data(for: makeRequest(url: archURL))
        if let http = archResp as? HTTPURLResponse {
            if http.statusCode == 404 { throw ChessComAPIError.playerNotFound }
            if http.statusCode >= 400 { throw ChessComAPIError.networkError("HTTP \(http.statusCode)") }
        }

        guard let archives = try? JSONDecoder().decode(ArchivesResponse.self, from: archData),
              !archives.archives.isEmpty else {
            throw ChessComAPIError.noGamesFound
        }

        var records: [ChessGameRecord] = []
        let recentArchiveURLs = archives.archives.suffix(2).reversed()

        for urlString in recentArchiveURLs {
            guard let monthURL = URL(string: urlString) else { continue }
            let (mData, mResp) = try await session.data(for: makeRequest(url: monthURL))
            if let http = mResp as? HTTPURLResponse, http.statusCode >= 400 { continue }
            guard let monthly = try? JSONDecoder().decode(MonthlyGamesResponse.self, from: mData) else { continue }

            for dto in monthly.games.reversed() {
                if let rules = dto.rules, rules != "chess" { continue }
                guard let pgn = dto.pgn, !pgn.isEmpty else { continue }
                let endDate = Date(timeIntervalSince1970: dto.end_time ?? Date().timeIntervalSince1970)
                if let rec = PGNParser.makeRecord(
                    fromPGN: pgn,
                    sourceURL: dto.url,
                    timeClass: dto.time_class ?? "live",
                    endTime: endDate,
                    id: dto.url
                ) {
                    let enriched = ChessGameRecord(
                        id: dto.url,
                        sourceURL: dto.url,
                        whiteName: dto.white?.username ?? rec.whiteName,
                        blackName: dto.black?.username ?? rec.blackName,
                        whiteRating: dto.white?.rating ?? rec.whiteRating,
                        blackRating: dto.black?.rating ?? rec.blackRating,
                        result: rec.result,
                        timeClass: dto.time_class ?? rec.timeClass,
                        timeControl: dto.time_control ?? rec.timeControl,
                        endTime: endDate,
                        initialFEN: rec.initialFEN,
                        pgn: pgn,
                        openingName: rec.openingName,
                        ecoCode: rec.ecoCode,
                        review: nil
                    )
                    records.append(enriched)
                    if records.count >= limit { break }
                }
            }
            if records.count >= limit { break }
        }

        if records.isEmpty {
            throw ChessComAPIError.noGamesFound
        }
        return records
    }

    // MARK: - Single Game Fetch from Share Link / Callback / TCN

    static func extractChessComGameURL(from text: String) -> URL? {
        let pattern = #"https?://(?:www\.|m\.|link\.)?chess\.com/[^\s<>"]+"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return nil }
        let ns = text as NSString
        guard let match = regex.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)) else { return nil }
        var raw = ns.substring(with: match.range)
        raw = raw.trimmingCharacters(in: CharacterSet(charactersIn: ".,;:!?)"))
        return URL(string: raw)
    }

    func fetchGame(fromSharedText text: String, usernameFallback: String = "") async throws -> ChessGameRecord {
        guard var gameURL = Self.extractChessComGameURL(from: text) else {
            throw ChessComAPIError.noGamesFound
        }

        if gameURL.host?.lowercased().contains("link.chess.com") == true {
            var req = makeRequest(url: gameURL)
            req.setValue("text/html", forHTTPHeaderField: "Accept")
            if let (_, resp) = try? await session.data(for: req), let finalURL = resp.url {
                gameURL = finalURL
            }
        }

        guard let parsedID = extractGameKindAndId(from: gameURL) else {
            throw ChessComAPIError.noGamesFound
        }

        let kindsToTry = parsedID.kindExplicit ? [parsedID.kind] : [parsedID.kind, (parsedID.kind == "live" ? "daily" : "live")]

        for k in kindsToTry {
            if let cbURL = URL(string: "https://www.chess.com/callback/\(k)/game/\(parsedID.id)") {
                var cbReq = makeRequest(url: cbURL)
                cbReq.setValue("application/json", forHTTPHeaderField: "Accept")
                if let (data, resp) = try? await session.data(for: cbReq),
                   let http = resp as? HTTPURLResponse, http.statusCode == 200,
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let gameObj = json["game"] as? [String: Any] {
                    if let record = await buildRecordFromCallback(gameObj: gameObj, root: json, kind: k, originalId: parsedID.id) {
                        return record
                    }
                }
            }
        }

        var candidateUsers: [String] = []
        let trimmedUser = usernameFallback.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedUser.isEmpty { candidateUsers.append(trimmedUser) }
        if let comp = URLComponents(url: gameURL, resolvingAgainstBaseURL: false),
           let qUser = comp.queryItems?.first(where: { $0.name.lowercased() == "username" || $0.name.lowercased() == "player" })?.value {
            candidateUsers.append(qUser)
        }
        candidateUsers.append(contentsOf: extractVsUsernames(from: text))

        for candidate in candidateUsers {
            if let games = try? await fetchRecentGames(username: candidate, limit: 40),
               let found = games.first(where: { $0.id.contains(parsedID.id) || $0.pgn.contains(parsedID.id) }) {
                return found
            }
        }

        throw ChessComAPIError.noGamesFound
    }

    private func extractGameKindAndId(from url: URL) -> (kind: String, id: String, kindExplicit: Bool)? {
        let path = url.path
        let patterns = [
            #"(?i)/(live|daily)/game/([a-zA-Z0-9-]+)"#,
            #"(?i)/game/(live|daily)/([a-zA-Z0-9-]+)"#,
            #"(?i)/analysis/game/(live|daily)/([a-zA-Z0-9-]+)"#
        ]
        for pat in patterns {
            if let rx = try? NSRegularExpression(pattern: pat),
               let m = rx.firstMatch(in: path, range: NSRange(location: 0, length: (path as NSString).length)),
               m.numberOfRanges >= 3 {
                let ns = path as NSString
                let k = ns.substring(with: m.range(at: 1)).lowercased()
                let id = ns.substring(with: m.range(at: 2))
                return (k, id, true)
            }
        }
        if let rx = try? NSRegularExpression(pattern: #"(?i)/game/([a-zA-Z0-9-]+)"#),
           let m = rx.firstMatch(in: path, range: NSRange(location: 0, length: (path as NSString).length)),
           m.numberOfRanges >= 2 {
            let id = (path as NSString).substring(with: m.range(at: 1))
            return ("live", id, false)
        }
        return nil
    }

    private func buildRecordFromCallback(gameObj: [String: Any], root: [String: Any], kind: String, originalId: String) async -> ChessGameRecord? {
        let headers = gameObj["pgnHeaders"] as? [String: Any] ?? [:]
        let players = root["players"] as? [String: Any]
        let topPlayer = players?["top"] as? [String: Any]
        let bottomPlayer = players?["bottom"] as? [String: Any]

        var whiteName = headers["White"] as? String ?? ""
        var blackName = headers["Black"] as? String ?? ""
        var whiteElo = headers["WhiteElo"] as? Int ?? Int(headers["WhiteElo"] as? String ?? "")
        var blackElo = headers["BlackElo"] as? Int ?? Int(headers["BlackElo"] as? String ?? "")

        for p in [topPlayer, bottomPlayer].compactMap({ $0 }) {
            let color = (p["color"] as? String ?? "").lowercased()
            let uname = p["username"] as? String ?? ""
            let rating = p["rating"] as? Int
            if color == "white" {
                if whiteName.isEmpty { whiteName = uname }
                if whiteElo == nil { whiteElo = rating }
            } else if color == "black" {
                if blackName.isEmpty { blackName = uname }
                if blackElo == nil { blackElo = rating }
            }
        }

        let numericId: String = {
            if let num = gameObj["id"] as? Int64 { return String(num) }
            if let num = gameObj["id"] as? Int { return String(num) }
            if let str = gameObj["id"] as? String { return str }
            return originalId
        }()
        let uuidStr = gameObj["uuid"] as? String ?? ""

        if let dateStr = headers["Date"] as? String {
            let parts = dateStr.split(separator: ".")
            if parts.count >= 2 {
                let yyyy = String(parts[0])
                let mm = String(parts[1])
                for candidate in [whiteName, blackName] where !candidate.isEmpty {
                    let clean = candidate.lowercased()
                    if let url = URL(string: "https://api.chess.com/pub/player/\(clean)/games/\(yyyy)/\(mm)") {
                        if let (mData, mResp) = try? await session.data(for: makeRequest(url: url)),
                           let http = mResp as? HTTPURLResponse, http.statusCode == 200,
                           let monthly = try? JSONDecoder().decode(MonthlyGamesResponse.self, from: mData) {
                            if let matched = monthly.games.first(where: {
                                $0.url.contains(numericId) ||
                                $0.url.contains(originalId) ||
                                (!uuidStr.isEmpty && ($0.pgn?.contains(uuidStr) == true || $0.url.contains(uuidStr)))
                            }), let pgn = matched.pgn, !pgn.isEmpty {
                                let endDate = Date(timeIntervalSince1970: matched.end_time ?? Date().timeIntervalSince1970)
                                if let rec = PGNParser.makeRecord(
                                    fromPGN: pgn,
                                    sourceURL: matched.url,
                                    timeClass: matched.time_class ?? kind,
                                    endTime: endDate,
                                    id: matched.url
                                ) {
                                    return ChessGameRecord(
                                        id: matched.url,
                                        sourceURL: matched.url,
                                        whiteName: matched.white?.username ?? rec.whiteName,
                                        blackName: matched.black?.username ?? rec.blackName,
                                        whiteRating: matched.white?.rating ?? rec.whiteRating,
                                        blackRating: matched.black?.rating ?? rec.blackRating,
                                        result: rec.result,
                                        timeClass: matched.time_class ?? rec.timeClass,
                                        timeControl: matched.time_control ?? rec.timeControl,
                                        endTime: endDate,
                                        initialFEN: rec.initialFEN,
                                        pgn: pgn,
                                        openingName: rec.openingName,
                                        ecoCode: rec.ecoCode,
                                        review: nil
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }

        guard let moveList = gameObj["moveList"] as? String, !moveList.isEmpty else { return nil }
        let startFEN = (gameObj["initialSetup"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let effectiveFEN = (startFEN?.isEmpty == false) ? startFEN! : (headers["FEN"] as? String ?? ChessPosition.startFEN)
        guard let moveText = Self.decodeTCNToSANMoves(tcn: moveList, startFEN: effectiveFEN) else { return nil }

        let resultStr = headers["Result"] as? String ?? "*"
        let timeControlStr: String = {
            if let s = headers["TimeControl"] as? String { return s }
            if let n = gameObj["timeControl"] as? Int { return String(n) }
            return kind
        }()
        let typeName = (gameObj["typeName"] as? String ?? kind).lowercased()
        let timeClass: String = {
            if typeName.contains("bullet") || typeName.contains("lightning") { return "bullet" }
            if typeName.contains("blitz") { return "blitz" }
            if typeName.contains("rapid") { return "rapid" }
            if typeName.contains("daily") { return "daily" }
            return kind
        }()
        let endSec = (gameObj["endTime"] as? TimeInterval) ?? Date().timeIntervalSince1970
        let canonicalURL = "https://www.chess.com/game/\(kind)/\(numericId)"

        var pgnLines: [String] = []
        pgnLines.append("[Event \"\(headers["Event"] as? String ?? "Chess.com Game")\"]")
        pgnLines.append("[Site \"Chess.com\"]")
        pgnLines.append("[Date \"\(headers["Date"] as? String ?? "")\"]")
        pgnLines.append("[White \"\(whiteName.isEmpty ? "White" : whiteName)\"]")
        pgnLines.append("[Black \"\(blackName.isEmpty ? "Black" : blackName)\"]")
        pgnLines.append("[Result \"\(resultStr)\"]")
        if let wElo = whiteElo { pgnLines.append("[WhiteElo \"\(wElo)\"]") }
        if let bElo = blackElo { pgnLines.append("[BlackElo \"\(bElo)\"]") }
        if effectiveFEN != ChessPosition.startFEN {
            pgnLines.append("[SetUp \"1\"]")
            pgnLines.append("[FEN \"\(effectiveFEN)\"]")
        }
        pgnLines.append("")
        pgnLines.append("\(moveText) \(resultStr)")

        let fullPGN = pgnLines.joined(separator: "\n")
        return PGNParser.makeRecord(
            fromPGN: fullPGN,
            sourceURL: canonicalURL,
            timeClass: timeClass,
            endTime: Date(timeIntervalSince1970: endSec),
            id: canonicalURL
        )
    }

    private func extractVsUsernames(from text: String) -> [String] {
        let pattern = #"([A-Za-z0-9_-]{2,})\s+vs\.?\s+([A-Za-z0-9_-]{2,})"#
        guard let rx = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let m = rx.firstMatch(in: text, range: NSRange(location: 0, length: (text as NSString).length)),
              m.numberOfRanges >= 3 else { return [] }
        let ns = text as NSString
        return [ns.substring(with: m.range(at: 1)), ns.substring(with: m.range(at: 2))]
    }

    static func decodeTCNToSANMoves(tcn: String, startFEN: String = ChessPosition.startFEN) -> String? {
        let alphabet = Array("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!?{~}(^)[_]@#$,./&-*++=")
        let promoChars: [PieceType] = [.queen, .knight, .rook, .bishop, .king, .pawn]
        var indexMap: [Character: Int] = [:]
        for (i, ch) in alphabet.enumerated() {
            if indexMap[ch] == nil { indexMap[ch] = i }
        }

        let chars = Array(tcn)
        guard chars.count >= 2 else { return nil }
        var pos = ChessPosition(fen: startFEN)
        var tokens: [String] = []

        var i = 0
        while i + 1 < chars.count {
            guard let c1 = indexMap[chars[i]], var c2 = indexMap[chars[i + 1]] else { return nil }
            i += 2
            var promo: PieceType? = nil
            if c2 > 63 {
                let promoIdx = (c2 - 64) / 3
                if promoIdx >= 0 && promoIdx < promoChars.count {
                    promo = promoChars[promoIdx]
                }
                let offset = ((c2 - 1) % 3) - 1
                let dir = (c1 < 16) ? -8 : 8
                c2 = c1 + dir + offset
            }
            guard c1 >= 0 && c1 < 64 && c2 >= 0 && c2 < 64 else { return nil }
            var uci = ChessMove.squareName(c1) + ChessMove.squareName(c2)
            if let p = promo { uci.append(p.uciPromoChar) }

            guard let (nextPos, move) = pos.applying(uci: uci) else { return nil }
            let san = pos.san(for: move)
            if pos.sideToMove == .white {
                tokens.append("\(pos.fullmoveNumber). \(san)")
            } else if tokens.isEmpty {
                tokens.append("\(pos.fullmoveNumber)... \(san)")
            } else {
                tokens.append(san)
            }
            pos = nextPos
        }

        return tokens.isEmpty ? nil : tokens.joined(separator: " ")
    }
}
