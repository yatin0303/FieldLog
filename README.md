# FieldLog

FieldLog lets field agents log shop visits without a signal. Saved visits survive an app restart. When the connection returns, FieldLog syncs pending visits automatically while the app is open.

[Watch the simulator screen recording](docs/fieldlog-demo.mp4)

## Run the app

You'll need Xcode with Swift 6 and an iPhone simulator running iOS 17 or later. I used Xcode 27.0. No backend setup, API keys, or third-party packages are required.

**In Xcode**, open `FieldLog.xcodeproj`, select the **FieldLog** scheme and an iPhone simulator, then press **⌘R**.

**From Terminal**, start one iPhone simulator and run this command from the repository root. If several simulators are running, replace both occurrences of `booted` with the same device ID from `xcrun simctl list devices booted`.

```sh
xcodebuild -quiet -project FieldLog.xcodeproj -scheme FieldLog -configuration Debug \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath DerivedData/FieldLog build && \
xcrun simctl install booted DerivedData/FieldLog/Build/Products/Debug-iphonesimulator/FieldLog.app && \
xcrun simctl launch booted com.yatinchugh.FieldLog
```

## Try it without a signal

Use the default Debug build with the simulator online. The switches under **Settings → Developer options** affect only FieldLog.

1. Turn on **Simulate offline**.
2. On **Home**, enter a shop name and select an outcome. A note and shopfront photo are optional. Use **Gallery** on the simulator. Tap **Save visit** and repeat for a second shop.
3. Tap the daily summary to open **Today's Visits**. Both visits should show **Pending sync**, newest first.
4. Force-quit and reopen FieldLog. The offline setting persists. Check that both visits, including any notes and photos, are still there.
5. In **Settings**, turn on **Fail next request**, then turn off **Simulate offline**. Keep the app open. The first visit waits for a retry while the second can sync.
6. After a few seconds, **Awaiting sync** should disappear and **Last sync** should update. In **Today's Visits**, each shop should appear once with a small cloud icon.

For **manual recovery**, turn on **Server unavailable** while online and save another visit. After about 18 seconds, the visit shows **Sync failed**. Turn **Server unavailable** off, then tap **Retry** beside the visit in Settings or **Sync now** for the entire queue.

## How it works

FieldLog uses SwiftUI and MVVM. [Views](FieldLog/Views) render the three tabs, [view models](FieldLog/ViewModels) handle the visit draft and outcome filter, and [services](FieldLog/Services) handle storage, photos, and sync.

- [VisitStore](FieldLog/Services/VisitStore.swift) writes to SwiftData and verifies the visit's UUID in a separate context before clearing the form. If verification fails, the draft stays available. A retry checks the same UUID to avoid duplicates.
- Each [Visit](FieldLog/Models/Visit.swift) doubles as its own queue entry. Its sync timestamp, failure count, and next retry date survive restarts. Today's list uses the device's local calendar. Settings includes unsynced visits from every date.
- [SyncCoordinator](FieldLog/Services/SyncCoordinator.swift) monitors connectivity and sends one visit at a time. It retries after 2, 4, and 8 seconds, then waits for manual retry. Going offline pauses uploads without consuming retries.

**The cloud icon means the local mock acknowledged the visit.** [MockVisitAPI](FieldLog/Services/MockVisitAPI.swift) receives the visit and any compressed JPEG, waits one second, and keeps accepted UUIDs in memory. No visit data leaves the device. There is no remote backup.

## Tests

Press **⌘U** in Xcode to run all five tests. [VisitStoreTests](FieldLogTests/VisitStoreTests.swift) checks persistence after reopening the database. [SyncCoordinatorTests](FieldLogTests/SyncCoordinatorTests.swift) covers reconnection, automatic retry, manual recovery, and duplicate prevention after sync.

I also checked offline relaunch, gallery attachments, interrupted uploads, and visits dated on either side of midnight in the simulator. I verified camera permissions and cancellation. Photo capture still needs a physical iPhone check.

## What I'd change next

I'd add voice logging for agents moving between shops. An agent could say “Maple Market, follow up on Friday” and review a prefilled draft before saving. I'd use on-device speech recognition where available so the shortcut works without a signal.
