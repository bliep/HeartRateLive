# HeartRateLive

Shows live heart rate from a Polar H7 (or any standard BLE heart rate strap)
in the Dynamic Island and on the Lock Screen.

Needs: a Mac with Xcode 15 or newer, an iPhone on iOS 17+ (iPhone 14 Pro or newer
for the Dynamic Island; older models show it on the Lock Screen only).

## Option A: generate the project (fastest)

1. `brew install xcodegen`
2. Create `Config/Local.xcconfig` (git-ignored) with your team ID and a unique
   bundle ID prefix:
   ```
   DEVELOPMENT_TEAM = ABCDE12345
   BUNDLE_ID_PREFIX = com.yourname
   ```
   Your team ID is in Xcode > Settings > Accounts, or in Keychain Access under
   your "Apple Development" certificate (Organizational Unit).
3. In this folder: `xcodegen generate`
4. Open `HeartRateLive.xcodeproj`.
5. Plug in your iPhone, select it as the run destination, press Run (⌘R).

## Option B: set it up by hand in Xcode

1. File > New > Project > iOS App (SwiftUI). Name it HeartRateLive.
2. File > New > Target > Widget Extension. Name it HeartRateWidget,
   tick "Include Live Activity", untick "Include Configuration App Intent".
3. Delete the template Swift files Xcode created in both targets.
4. Drag in the files from this folder:
   - `HeartRateLive/*.swift` → app target
   - `HeartRateWidget/*.swift` → widget target
   - `Shared/HeartRateAttributes.swift` → tick BOTH targets
5. App target > Info tab, add:
   - `Supports Live Activities` (NSSupportsLiveActivities) = YES
   - `Privacy - Bluetooth Always Usage Description` = any explanation text
6. App target > Signing & Capabilities > + Capability > Background Modes >
   tick "Uses Bluetooth LE accessories".
7. Set the deployment target to iOS 17.0 for both targets, pick your team, and run.

## First run on the iPhone

- Settings > Privacy & Security > Developer Mode → on (phone restarts).
- If iOS says "Untrusted Developer": Settings > General > VPN & Device Management
  → trust your Apple ID.
- Allow Bluetooth when asked.

## Using it

1. Put the strap on and wet the electrodes (the H7 only wakes up with skin contact).
2. Open the app: it finds and connects to the strap.
3. Tap "Show in Dynamic Island", then leave the app.

## Good to know

- The H7 accepts only one Bluetooth connection at a time: close Polar Beat/Flow,
  Strava, etc. if the app can't find it.
- iOS ends a Live Activity after at most 8 hours; open the app and tap the
  button again to start a new one.
- If the strap goes out of range, the app reconnects automatically when it's back,
  even in the background. After 30 s without data the island shows "--".
- With a free Apple ID the app stops opening after 7 days; run it again from Xcode.

update email address
