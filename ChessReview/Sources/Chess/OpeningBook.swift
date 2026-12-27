import Foundation

struct OpeningEntry {
    let uciPrefix: String
    let eco: String
    let name: String
}

enum OpeningBook {
    static let entries: [OpeningEntry] = [
        OpeningEntry(uciPrefix: "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 f1a4 g8f6 e1g1 f8e7", eco: "C84", name: "İspanyol Açılışı (Ruy Lopez), Kapalı"),
        OpeningEntry(uciPrefix: "e2e4 e7e5 g1f3 b8c6 f1b5 g8f6", eco: "C65", name: "İspanyol Açılışı, Berlin Savunması"),
        OpeningEntry(uciPrefix: "e2e4 e7e5 g1f3 b8c6 f1b5 a7a6", eco: "C70", name: "İspanyol Açılışı (Morphy Savunması)"),
        OpeningEntry(uciPrefix: "e2e4 e7e5 g1f3 b8c6 f1b5", eco: "C60", name: "İspanyol Açılışı (Ruy Lopez)"),
        OpeningEntry(uciPrefix: "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5", eco: "C50", name: "İtalyan Açılışı, Giuoco Piano"),
        OpeningEntry(uciPrefix: "e2e4 e7e5 g1f3 b8c6 f1c4 g8f6", eco: "C55", name: "İtalyan Açılışı, İki At Savunması"),
        OpeningEntry(uciPrefix: "e2e4 e7e5 g1f3 b8c6 f1c4", eco: "C50", name: "İtalyan Açılışı"),
        OpeningEntry(uciPrefix: "e2e4 e7e5 g1f3 b8c6 d2d4", eco: "C44", name: "İskoç Açılışı"),
        OpeningEntry(uciPrefix: "e2e4 e7e5 g1f3 b8c6 b1c3 g8f6", eco: "C47", name: "Dört At Açılışı"),
        OpeningEntry(uciPrefix: "e2e4 e7e5 g1f3 g8f6", eco: "C42", name: "Petrov Savunması"),
        OpeningEntry(uciPrefix: "e2e4 e7e5 g1f3 d7d6", eco: "C41", name: "Philidor Savunması"),
        OpeningEntry(uciPrefix: "e2e4 e7e5 b1c3", eco: "C25", name: "Viyana Açılışı"),
        OpeningEntry(uciPrefix: "e2e4 e7e5 f2f4", eco: "C30", name: "Şah Gambiti"),
        OpeningEntry(uciPrefix: "e2e4 e7e5 f1c4", eco: "C23", name: "Fil Açılışı"),
        OpeningEntry(uciPrefix: "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6", eco: "B90", name: "Sicilya Savunması, Najdorf"),
        OpeningEntry(uciPrefix: "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 g7g6", eco: "B70", name: "Sicilya Savunması, Ejderha"),
        OpeningEntry(uciPrefix: "e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4", eco: "B32", name: "Sicilya Savunması, Açık"),
        OpeningEntry(uciPrefix: "e2e4 c7c5 g1f3 e7e6 d2d4 c5d4 f3d4", eco: "B40", name: "Sicilya Savunması, Taimanov/Kan"),
        OpeningEntry(uciPrefix: "e2e4 c7c5 c2c3", eco: "B22", name: "Sicilya Savunması, Alapin"),
        OpeningEntry(uciPrefix: "e2e4 c7c5 b1c3", eco: "B23", name: "Sicilya Savunması, Kapalı"),
        OpeningEntry(uciPrefix: "e2e4 c7c5 g2g3", eco: "B20", name: "Sicilya Savunması, Fianchetto"),
        OpeningEntry(uciPrefix: "e2e4 c7c5", eco: "B20", name: "Sicilya Savunması"),
        OpeningEntry(uciPrefix: "e2e4 e7e6 d2d4 d7d5 b1c3", eco: "C11", name: "Fransız Savunması, Klasik"),
        OpeningEntry(uciPrefix: "e2e4 e7e6 d2d4 d7d5 e4e5", eco: "C02", name: "Fransız Savunması, İlerleme"),
        OpeningEntry(uciPrefix: "e2e4 e7e6 d2d4 d7d5 e4d5", eco: "C01", name: "Fransız Savunması, Değişim"),
        OpeningEntry(uciPrefix: "e2e4 e7e6", eco: "C00", name: "Fransız Savunması"),
        OpeningEntry(uciPrefix: "e2e4 c7c6 d2d4 d7d5 b1c3", eco: "B12", name: "Caro-Kann Savunması, Klasik"),
        OpeningEntry(uciPrefix: "e2e4 c7c6 d2d4 d7d5 e4e5", eco: "B12", name: "Caro-Kann Savunması, İlerleme"),
        OpeningEntry(uciPrefix: "e2e4 c7c6", eco: "B10", name: "Caro-Kann Savunması"),
        OpeningEntry(uciPrefix: "e2e4 d7d5 e4d5 d8d5", eco: "B01", name: "İskandinav Savunması"),
        OpeningEntry(uciPrefix: "e2e4 d7d5", eco: "B01", name: "İskandinav Savunması"),
        OpeningEntry(uciPrefix: "e2e4 d7d6 d2d4 g8f6 b1c3", eco: "B07", name: "Pirc Savunması"),
        OpeningEntry(uciPrefix: "e2e4 g7g6", eco: "B06", name: "Modern Savunma"),
        OpeningEntry(uciPrefix: "e2e4 g8f6", eco: "B02", name: "Alekhine Savunması"),
        OpeningEntry(uciPrefix: "d2d4 d7d5 c2c4 e7e6 b1c3 g8f6", eco: "D37", name: "Vezir Gambiti Reddedilmiş"),
        OpeningEntry(uciPrefix: "d2d4 d7d5 c2c4 c7c6", eco: "D10", name: "Slav Savunması"),
        OpeningEntry(uciPrefix: "d2d4 d7d5 c2c4 d5c4", eco: "D20", name: "Vezir Gambiti Kabul Edilmiş"),
        OpeningEntry(uciPrefix: "d2d4 d7d5 c2c4 e7e6", eco: "D30", name: "Vezir Gambiti Reddedilmiş"),
        OpeningEntry(uciPrefix: "d2d4 d7d5 c2c4", eco: "D06", name: "Vezir Gambiti"),
        OpeningEntry(uciPrefix: "d2d4 d7d5 c1f4", eco: "D02", name: "Londra Sistemi"),
        OpeningEntry(uciPrefix: "d2d4 g8f6 c2c4 g7g6 b1c3 d7d5", eco: "D85", name: "Grünfeld Savunması"),
        OpeningEntry(uciPrefix: "d2d4 g8f6 c2c4 g7g6 b1c3 f8g7", eco: "E60", name: "Şah Hint Savunması"),
        OpeningEntry(uciPrefix: "d2d4 g8f6 c2c4 e7e6 b1c3 f8b4", eco: "E20", name: "Nimzo-Hint Savunması"),
        OpeningEntry(uciPrefix: "d2d4 g8f6 c2c4 e7e6 g1f3 b7b6", eco: "E12", name: "Vezir Hint Savunması"),
        OpeningEntry(uciPrefix: "d2d4 g8f6 c2c4 c7c5", eco: "A56", name: "Benoni Savunması"),
        OpeningEntry(uciPrefix: "d2d4 g8f6 c1f4", eco: "A45", name: "Londra Sistemi"),
        OpeningEntry(uciPrefix: "d2d4 g8f6", eco: "A45", name: "Hint Savunması"),
        OpeningEntry(uciPrefix: "d2d4 f7f5", eco: "A80", name: "Hollanda Savunması"),
        OpeningEntry(uciPrefix: "c2c4 e7e5", eco: "A20", name: "İngiliz Açılışı, Ters Sicilya"),
        OpeningEntry(uciPrefix: "c2c4 g8f6", eco: "A15", name: "İngiliz Açılışı"),
        OpeningEntry(uciPrefix: "c2c4", eco: "A10", name: "İngiliz Açılışı"),
        OpeningEntry(uciPrefix: "g1f3 d7d5 c2c4", eco: "A09", name: "Réti Açılışı"),
        OpeningEntry(uciPrefix: "g1f3", eco: "A04", name: "Zukertort / Réti Açılışı"),
        OpeningEntry(uciPrefix: "b2b3", eco: "A01", name: "Nimzowitsch-Larsen Atak"),
        OpeningEntry(uciPrefix: "f2f4", eco: "A02", name: "Bird Açılışı"),
        OpeningEntry(uciPrefix: "e2e4", eco: "B00", name: "Şah Piyonu Açılışı"),
        OpeningEntry(uciPrefix: "d2d4", eco: "A40", name: "Vezir Piyonu Açılışı")
    ]

    static func match(uciMoves: [String]) -> OpeningEntry? {
        let joined = uciMoves.joined(separator: " ")
        var best: OpeningEntry? = nil
        var bestLen = 0
        for e in entries {
            if joined == e.uciPrefix || joined.hasPrefix(e.uciPrefix + " ") {
                if e.uciPrefix.count > bestLen {
                    best = e
                    bestLen = e.uciPrefix.count
                }
            }
        }
        return best
    }
}
