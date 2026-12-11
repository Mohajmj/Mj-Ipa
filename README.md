# Mj Ipa

Native SwiftUI IPA archive library for iOS 26 and later. Bundle identifier: `com.mohajmj.mjipa`.

## Features

- Import one or more `.ipa` files with the system Files picker. Originals are copied into the app's Application Support directory; UUID-prefixed names prevent collisions.
- Inspect the ZIP directory and read `Payload/*.app/Info.plist` without rewriting the source archive. Info.plist expansion is capped at 2 MiB.
- View bundle ID, app name, version, build, minimum OS, device families, executable, size, import time, and SHA-256.
- Verify the stored archive against its import-time SHA-256 before sharing through the native share sheet (including Save to Files).
- Persist the local library index as JSON. Deletion removes the stored file only after confirmation.
- English and Arabic interface, with RTL layout for Arabic.

## Build and tests

Open `MjIpa.xcodeproj` in Xcode 26 or later. The project targets iOS 26.0+ and uses ZIPFoundation 0.9.21 for safe ZIP entry reading.

Run tests:

```sh
xcodebuild test -project MjIpa.xcodeproj -scheme MjIpa -destination 'platform=iOS Simulator,name=iPhone 17 Pro' CODE_SIGNING_ALLOWED=NO
```

GitHub Actions runs the same build and test command on `macos-26` for pushes and pull requests to `main`.

## iOS limits and research

A standard iOS app cannot read another app's executable bundle or obtain its IPA through its sandbox. An app's data container is not its signed application archive. This project does not use private APIs, decrypt FairPlay content, or claim installed-app extraction.

SID research is deliberately informational and signing is not implemented. No SID-to-UDID equivalence or public signing API is assumed. A signature also does not mean an archive was decrypted or extracted.

No analytics, advertising, subscription, or backend service is included.

