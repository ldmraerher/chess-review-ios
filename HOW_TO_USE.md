# How to Use — ChessReview iOS

[Türkçe Rehber](HOW_TO_USE.tr.md) | [Back to README](README.md)

## 1. Installing the IPA

1. Download `ChessReview-iOS.ipa` from the [latest release](https://github.com/ldmraerher/chess-review-ios/releases/latest).
2. Install it on your iPhone using one of the following:
   - **SideStore / AltStore:** Share or open the `.ipa` inside SideStore/AltStore to sign with your Apple ID and install.
   - **Sideloadly (PC/Mac):** Connect your iPhone, drop `ChessReview-iOS.ipa` into Sideloadly, enter your Apple ID, and click Start.
   - **TrollStore:** Open the `.ipa` in TrollStore and tap Install (no 7-day expiry).

## 2. Reviewing Your Chess.com Games

1. Open **ChessReview** and enter your Chess.com username in the **Games** tab (or **Settings**).
2. Tap **Fetch** (or **Review Latest Game**) to pull your latest completed games from Chess.com's public archive.
3. Tap any game to start the on-device Stockfish 19 analysis.

> **Note about Chess.com Public API delay:** Chess.com's public read-only archive usually takes a couple of minutes to index a newly finished live game. If your game just ended seconds ago and hasn't appeared yet, use the **Copy PGN** method below for zero wait.

## 3. Instant Zero-Wait Method (Clipboard / Shortcuts)

- **Via Clipboard:** After finishing a game in Chess.com, tap **Share -> Copy PGN**, then switch to **ChessReview**. A top banner appears immediately — tap **Analyze**.
- **Via iOS Shortcuts (Auto-open on leaving Chess.com):**
  1. Open the iOS **Shortcuts** app -> **Automation** -> **+**.
  2. Choose **App** -> select **Chess** -> check **Is Closed** -> select **Run Immediately**.
  3. Add action **Open URL** and set it to `chessreview://latest`.
- **Background Alerts:** Enable **Background Match Alerts** in Settings and grant notification permission. iOS decides when to run background app refresh (`BGAppRefreshTask`) automatically.

## 4. Using the Analysis Board

- **Bottom Controls:** Flip board, Jump to start, Previous move, Auto-play, Next move, Jump to end.
- **Show Follow-Up:** Tap on any analyzed move to step forward through Stockfish 19's recommended continuation line.
- **Try What-If Moves:** Tap any piece on the board and move it to a legal square to evaluate custom variations live. Tap **Back to Game** anytime to return.
- **Summary Tab:** View White and Black overall Accuracy % and move classification counts (`!!` down to `??`).

## 5. Adjusting Speed vs Strength

In **Settings**, you can adjust **Analysis Depth** (`10` to `20`) and **Engine Threads** (`1` to `4`). Depth `12–14` reviews a full game quickly (~10–20s); `16–18` takes longer for deeper lines.
