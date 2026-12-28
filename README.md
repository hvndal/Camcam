# Detent

A calm, offline-first, one-second video diary for iPhone. No servers, no
accounts, no third-party SDKs.

## Open and run

Open `Detent.xcodeproj` in Xcode 26.3 or later and run the `Detent` scheme on an
iPhone or simulator (iOS 18.0+). There is nothing to install or generate. To run
on a device, choose your team and change the placeholder bundle identifier
`com.example.detent`.

## Test

```sh
swift test --package-path Packages/DetentCore        # pure logic, also runs on Linux
xcodebuild test -project Detent.xcodeproj -scheme Detent \
  -destination 'platform=iOS Simulator,name=iPhone 17'   # models, tokens, strings
```

CI (`.github/workflows/ios.yml`) runs both on iOS 27 and iOS 18 simulators and
makes an unsigned release archive. It also uploads screenshots.

Debug builds can open a seeded screen directly, using synthetic footage and a
throwaway store: launch with `-DetentDemo` and one of `sheet`, `quickadd`,
`day`, `trim` or `capture`.

## Layout

```
Detent/                 app target: App, Design, Models, Resources
DetentTests/            Swift Testing, hosted in the app
Packages/DetentCore/    Foundation-only logic and its tests
Design/AppIcon/         icon layers for Icon Composer
```

## Rules

- Privacy label stays "Data Not Collected".
- Never bundle an Apple font (Apple TN3214) or an Adobe Fonts font (its licence
  forbids embedding in apps). Use SwiftUI's system font designs.
- Every visible string goes in `Localizable.xcstrings` (permission prompts in
  `InfoPlist.xcstrings`). `scripts/check_strings.py` enforces it.
- Persisted raw values (`MoodPreset`, `ClipSource`) are never renamed.

## Decisions

- The name is Detent: the click of a rotary dial settling on a notch.
- The free tier is one journal spanning all months, not a single month.

## Milestones

M1 foundation ✅ · M2 contact sheet and capture ✅ (camera and Photos import not
yet tried on a real iPhone) · M3 Auto-Fill · M4 Mood Dial ·
M5 export · M6 Pro and settings · M7 tests and archive · then motion and haptics.
