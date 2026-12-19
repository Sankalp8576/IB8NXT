# Works without signal

A two-screen SwiftUI visit log. All visit data stays on the device, including the simulated server inbox.

[Watch the simulator recording (MP4)](docs/visits-demo.mp4)

## Run

Use a Mac with Xcode 27.3 in /Applications and an iOS 26 or newer iPhone simulator installed. From the repository root run

```sh
./run.sh
```

The script uses a booted iPhone if available. Set SIMULATOR_ID to select a specific simulator UUID. Alternatively, open IB8NXT.xcodeproj, choose the IB8NXT scheme and an iPhone simulator, then press ⌘R. No account or packages are required.

## Try a dropped connection

1. Open the sync menu in the top bar and enable **Simulate offline**. The stub ignores the actual network, so airplane mode alone won't trigger a failure.
2. Tap **Log visit**, enter a shop and select an outcome. Optionally add a note and a shop-front photo. Save the visit. The row shows **Pending**.
3. Quit and reopen the app. The visit and offline setting persist.
4. Turn off **Simulate offline**. The row changes to **Synced**. Relaunch to check that the status persists.

## Attach a shop-front photo

Take a photo with the Camera app first. On a simulator, drag a JPEG onto the simulator window to add it to Photos. In **Log visit**, tap **Add photo** and choose one image. You can replace or remove it before saving. For offline use, choose an image already downloaded to the phone.

The app stores a JPEG copy sized to fit within 1024 × 1024 pixels. The preview appears alongside the visit, and retries include the saved image even if the original is removed from Photos.

## How it works

The app uses Model–View–ViewModel (MVVM).

- **Model** — Visit and Outcome describe a shop visit. VisitStore handles persistence and pending deliveries. LocalEndpoint simulates the server.
- **View** — ContentView and VisitForm render the two screens and handle presentation and dismissal.
- **ViewModel** — VisitsViewModel filters visits by day, counts pending deliveries and coordinates retries. VisitFormViewModel validates the draft and keeps it available if saving fails.

VisitStore atomically replaces a JSON file in Application Support before the form closes. If saving fails the form keeps its contents. An unreadable log blocks new writes to protect existing records.

Each pending visit doubles as a queue entry. Sync runs on save, on foreground activation, when changing the simulation setting and every five seconds while active. Manual retry is available in the menu. The list follows the local calendar day. The pending count and retries cover all days.

LocalEndpoint writes a receipt per visit UUID under StubInbox. If the app stops after delivery but before recording success, another attempt replaces that same receipt. Synced means the local stub accepted the visit. It provides no off-device backup.

## Checks

The [sync tests](IB8NXTTests/IB8NXTTests.swift) simulate an offline endpoint, reopen the saved log and check that the retry delivers the original photo. A second sync verifies that completed visits are skipped.

Press ⌘U in Xcode. Swift Testing covers form validation, draft recovery, daily filtering, pending counts, partial failure, retry across restarts, skipping delivered records and preserving an unreadable log. The UI test saves a uniquely named visit and checks it survives relaunch. It leaves the test visit on the simulator.

## Next change

For larger logs I'd move photos into separate files and replace whole-file writes on the main actor with transactional per-visit updates in a background database worker. A real service would also need idempotent uploads keyed by visit ID and backoff for repeated failures. This version retries while the app is active.
