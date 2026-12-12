# Mj Ipa

Native SwiftUI IPA archive library for iOS 26 and later. Bundle identifier: `com.mohajmj.mjipa`.

## Features

- Import one or more `.ipa` files with the system Files picker. Originals are copied into the app's Application Support directory; UUID-prefixed names prevent collisions.
- Inspect the ZIP directory and read `Payload/*.app/Info.plist` without rewriting the source archive. Info.plist expansion is capped at 2 MiB.
- View bundle ID, app name, version, build, minimum OS, device families, executable, size, import time, and SHA-256.
- Verify the stored archive against its import-time SHA-256 before sharing through the native share sheet (including Save to Files).
- Persist the local library index as JSON. Deletion removes the stored file only after confirmation.
- English and Arabic interface, with RTL layout for Arabic.
- Read-only Mach-O and per-slice cryptid inspection, plus structural IPA validation in the separate MjIpaCore package.
- A source-neutral acquisition contract for device-bundle and Apple-account sources. No provider is marked available until implemented and verified.

## Build

Open `MjIpa.xcodeproj` in Xcode 26 or later. The project targets iOS 26.0+ and uses ZIPFoundation 0.9.21 for ZIP entry reading. The GitHub Actions workflow lists the targets, resolves packages, builds the iOS app without a simulator, packages its app bundle under `Payload/` as an unsigned `.ipa`, checks the archive, and uploads it as the `MjIpa-unsigned-IPA` artifact:

```sh
xcodebuild -list -project MjIpa.xcodeproj
xcodebuild -resolvePackageDependencies -project MjIpa.xcodeproj -scheme MjIpa
xcodebuild build -project MjIpa.xcodeproj -scheme MjIpa -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO
```

The project keeps unit tests in `MjIpaTests`, but the workflow does not run them because device testing is done on a physical iPhone. The CI artifact is an unsigned IPA archive; sign it with your own signing tool and provisioning setup before installing it on a device.

## iOS limits and research

CI runs the portable MjIpaCore tests on macOS without an iOS Simulator. IPA validation reports ZIP structure, CRC and member SHA-256 values, Info.plist identity, executable presence, and supported Mach-O slice headers. Structural validation does not establish that an IPA is installable or that encrypted code was decrypted.

A standard iOS app cannot read another app's executable bundle or obtain its IPA through its sandbox. An app's data container is not its signed application archive. This project does not use private APIs, decrypt FairPlay content, or claim installed-app extraction.

SID research is deliberately informational and signing is not implemented. No SID-to-UDID equivalence or public signing API is assumed. A signature also does not mean an archive was decrypted or extracted.

Mj-Ipa does not currently enumerate or extract installed apps or authenticate an Apple Account. The source interface is architectural only and registers no device or account provider by default.

No analytics, advertising, subscription, or backend service is included.

