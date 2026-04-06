# Sports Squares

Native iPhone MVP for running football, basketball, baseball, and hockey squares pools with owner-managed games, text-message invites, square assignment, board lock/randomization, and participant score-watch notifications.

## What the app does

- Create a squares game with an owner, sport, two teams, cost per square, payout split, and start date.
- Store exactly one identifiable owner per game.
- Add participants with phone numbers and mark them as `Invited` or `Validated`.
- Assign any open square on the 10x10 board while the board is still open.
- Trigger a lockdown countdown when the board fills, or let the owner start the countdown before game time.
- Freeze the board during lockdown and randomize once the countdown expires:
  - team placement on rows vs. columns
  - the digits `0...9` on each axis
- Show each validated participant which score endings to watch for after the board locks.
- Launch an SMS composer for the lockdown broadcast so all participants can be notified before randomization.
- Start each sport with a default payout structure that the owner can edit as long as the total stays at 100%:
  - football: 1st quarter, 2nd quarter, 3rd quarter, final score
  - basketball: 1st quarter, halftime, 3rd quarter, final score
  - hockey: 1st period, 2nd period, 3rd period, final score
  - baseball: 3rd inning, 5th inning, 7th inning, final score
- Estimate square value with sport-specific score-ending weights so participants can see a heuristic percentage chance of hitting each sport's scoring checkpoints.
- Launch the Messages composer with prefilled invite or update text.

## Build

```bash
xcodegen generate
xcodebuild -project SuperBowlSquares.xcodeproj -scheme SuperBowlSquares -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' build
```

## Production notes

This repo intentionally starts as a strong client-side MVP. A production release still needs backend infrastructure for a few requirements:

- Real participant accounts and validation state across devices
- Game ownership/authentication
- Deep-link join flows
- Persistent shared storage instead of device-local storage
- Automatic outbound SMS delivery instead of opening the local Messages composer
- Push notifications / scheduled reminders when the board locks or winners are known
- Historical score analytics backed by a real game dataset instead of weighted heuristics

## Current implementation choices

- Persistence: `UserDefaults` JSON store for rapid iteration
- Invites: `MFMessageComposeViewController` with `ShareLink` fallback
- Lockdown flow: open -> lockdown countdown -> locked/final
- Odds: weighted score-ending model with sport-specific presets
- Sample data: football, basketball, baseball, and hockey examples so the app is useful on first launch
