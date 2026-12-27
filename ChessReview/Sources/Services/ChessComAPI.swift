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
}
