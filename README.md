# ChessReview iOS

[Türkçe](README.tr.md) | [How to Use](HOW_TO_USE.md) | [Changelog](CHANGELOG.md) | [Android Version](https://github.com/ldmraerher/chess-review-android)

An **unofficial, completely free, open-source** iOS post-game chess analyzer powered by a locally bundled **Stockfish 19 (NNUE)** engine. Review unlimited games right on your iPhone without subscriptions, ads, or external servers.

> **Disclaimer:** This is an independent open-source project. It is **not affiliated with, endorsed by, or officially connected to Chess.com** in any way. It only reads publicly available game archives via Chess.com's public read-only PubAPI or PGNs you import yourself.

---

## Features

- **Unlimited Local Reviews:** Stockfish 19 (`sf_19`) runs directly on your iPhone CPU (`arm64` NEON) with its NNUE network embedded. No cloud server or PC required.
- **Move Classifications & Accuracy:**
  - `!!` Brilliant, `!` Great, `★` Best, `✓` Excellent, `•` Good, `📖` Book, `?!` Inaccuracy, `?` Mistake, `??` Blunder
  - Separate White and Black accuracy percentages and per-category counts
- **Step-by-Step Analysis Board:**
  - Played move and best move arrows with square classification badges
  - Interactive **Evaluation Bar** and clickable **Advantage Graph**
  - **Show Follow-Up:** Step through Stockfish 19's recommended continuation move by move
  - **Explore Mode:** Move any piece on the board to test "what-if" lines with live MultiPV evaluation
- **Zero-Server Match Import:**
  - Fetch recent games from your Chess.com username
  - Automatic clipboard PGN detection when returning to the app
  - `.pgn` file opening & iOS Shortcuts support (`chessreview://latest`)
  - Background refresh notifications (`BGAppRefreshTask`)
- **Bilingual UI:** Supports **English** and **Turkish** (follows system language or manual switch in Settings).

## Installation

Download the latest unsigned `ChessReview-iOS.ipa` from [Releases](https://github.com/ldmraerher/chess-review-ios/releases) and install it with **AltStore**, **SideStore**, **Sideloadly**, or **TrollStore**.

See [HOW_TO_USE.md](HOW_TO_USE.md) for detailed install and setup instructions.

## Building from Source

The GitHub Actions workflow in [build-ipa.yml](.github/workflows/build-ipa.yml) automatically clones Stockfish 19, compiles `libstockfish.a` for iOS `arm64`, generates the Xcode project with `XcodeGen`, and packages the `.ipa`.

## License

Licensed under the **GNU General Public License v3.0 (GPL v3)** because it statically links with [Stockfish](https://stockfishchess.org). Always free and open source.
