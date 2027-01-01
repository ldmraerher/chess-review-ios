# How to Use — ChessReview iOS

[Türkçe Rehber](HOW_TO_USE.tr.md) | [Back to README](README.md)

## 1. Installing the IPA

1. Download `ChessReview-iOS.ipa` (includes the Share Sheet extension, **Signulous** & **AltStore** ready with zero App Group entitlements) or `ChessReview-iOS-NoExtensions.ipa` (single App ID variant) from the [latest release](https://github.com/ldmraerher/chess-review-ios/releases/latest).
2. Install it on your iPhone using one of the following:
   - **Signulous:** Upload `ChessReview-iOS.ipa` in Signulous **Upload App -> Sign App**. No App Group entitlement is needed, so standard & wildcard certificates work cleanly. (If your Signulous profile strips extensions on a game/app, you can also sign `ChessReview-iOS-NoExtensions.ipa` and use Copy Link / PGN.)
   - **AltStore / SideStore:** Open `ChessReview-iOS.ipa` inside AltStore/SideStore and tap **Keep Extensions** for the Chess.com Share Sheet (uses 2 of 10 weekly App IDs), or **Remove Extensions** (1 App ID) to use clipboard/Shortcuts.
   - **Sideloadly (PC/Mac):** Connect your iPhone, drop the `.ipa` into Sideloadly, enter your Apple ID, and click Start.
   - **TrollStore:** Open `ChessReview-iOS.ipa` in TrollStore and tap Install (no 7-day expiry).

## 2. Reviewing Your Chess.com Games

1. Open **ChessReview** and enter your Chess.com username in the **Games** tab (or **Settings**).
2. Tap **Fetch** (or **Review Latest Game**) to pull your latest completed games from Chess.com's public archive.
3. Tap any game to start the on-device Stockfish 19 analysis.

> **Note about Chess.com Public API delay:** Chess.com's public read-only archive usually takes a couple of minutes to index a newly finished live game. If your game just ended seconds ago and hasn't appeared yet, use the **Copy PGN** method below for zero wait.

## 3. Instant Zero-Wait Method (Share Sheet / Clipboard / Shortcuts)

- **Via iOS Share Sheet (Recommended):** After finishing a game on Chess.com, tap **Share Game** -> select **ChessReview** from the Share Sheet. Shared Chess.com game URLs and PGNs open automatically without waiting for archive indexing.
- **Via Clipboard:** Tap **Share -> Copy Link** or **Copy PGN**, then switch to **ChessReview**. A top banner appears immediately — tap **Review**.
- **Via iOS Shortcuts (Auto-open on leaving Chess.com):**
  1. Open the iOS **Shortcuts** app -> **Automation** -> **+**.
  2. Choose **App** -> select **Chess** -> check **Is Closed** -> select **Run Immediately**.
  3. Add action **Open URL** and set it to `chessreview://latest`.
- **Background Alerts:** Enable **Background Match Alerts** in Settings and grant notification permission. iOS decides when to run background app refresh (`BGAppRefreshTask`) automatically.

## 4. Using the Analysis Board

- **Next Key Moment & Animated Stepping:** Tap the green bottom button to step move by move smoothly toward the next critical turning point (`!!`, `!`, `?!`, `?`, `??`). Change the stepping speed in **Settings -> Move Playback Speed** (`Slow`, `Normal`, `Fast`, `Instant`).
- **Tactical Coach Card:** Explains why strong moves work, why mistakes weaken the position, how the opponent could punish errors, and why Stockfish preferred another line.
- **Retry & Follow-Up:** Tap **Retry** on mistakes/blunders to find the best move with hints, or **Show Follow-Up** to watch the engine line play on the board.
- **Explore Variations & Summary:** Drag/tap any legal move to explore custom lines live; tap **Summary** in the top bar for accuracy scores and move breakdown.

## 5. Adjusting Speed vs Strength

In **Settings**, you can adjust **Analysis Depth** (`10` to `20`) and **Engine Threads** (`1` to `4`). Depth `12–14` reviews a full game quickly (~10–20s); `16–18` takes longer for deeper lines.
