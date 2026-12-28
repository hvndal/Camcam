# Camcam

A calm, offline-first, one-second video diary for iPhone. No servers, no
accounts, no third-party SDKs.

## Open and run

Open `Camcam.xcodeproj` in Xcode 26.3 or later and run the `Camcam` scheme on an
iPhone or simulator (iOS 18.0+). There is nothing to install or generate. To run
on a device, choose your team and change the placeholder bundle identifier
`com.example.camcam`.

## Test

```sh
swift test --package-path Packages/CamcamCore        # pure logic, also runs on Linux
xcodebuild test -project Camcam.xcodeproj -scheme Camcam \
  -destination 'platform=iOS Simulator,name=iPhone 17'   # models, tokens, strings
```

CI (`.github/workflows/ios.yml`) runs both on iOS 27 and iOS 18 simulators and
makes an unsigned release archive, with warnings treated as errors.

## Layout

```
Camcam/                 app target: App, Design, Models, Resources
CamcamTests/            Swift Testing, hosted in the app
Packages/CamcamCore/    Foundation-only logic and its tests
Design/AppIcon/         icon layers for Icon Composer
```

## Rules

- Privacy label stays "Data Not Collected".
- Never bundle an Apple font (Apple TN3214) or an Adobe Fonts font (its licence
  forbids embedding in apps). Use SwiftUI's system font designs.
- Every visible string goes in `Localizable.xcstrings`.
- Persisted raw values (`MoodPreset`, `ClipSource`) are never renamed.

## Milestones

M1 foundation ✅ · M2 contact sheet and capture · M3 Auto-Fill · M4 Mood Dial ·
M5 export · M6 Pro and settings · M7 tests and archive · then motion and haptics.
