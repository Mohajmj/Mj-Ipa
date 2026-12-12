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
- Three source sections: From Device, From Apple Account, and Local Archive. Device and account screens report that no provider is registered and explain the access limits; they do not show sample apps or pretend to extract.
- A source-neutral acquisition contract for device-bundle and Apple-account sources. Providers must return the requested source type and pass IPA validation before results are accepted.

## Build

Open `MjIpa.xcodeproj` in Xcode 26 or later. The project targets iOS 26.0+ and uses ZIPFoundation 0.9.21 for ZIP entry reading. The GitHub Actions workflow lists the targets, resolves packages, builds the iOS app without a simulator, packages its app bundle under `Payload/` as an unsigned `.ipa`, checks the archive, and uploads it as the `MjIpa-unsigned-IPA` artifact:

```sh
xcodebuild -list -project MjIpa.xcodeproj
xcodebuild -resolvePackageDependencies -project MjIpa.xcodeproj -scheme MjIpa
xcodebuild build -project MjIpa.xcodeproj -scheme MjIpa -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO
```

The project keeps unit tests in `MjIpaTests`, but the workflow does not run them because device testing is done on a physical iPhone. The CI artifact is an unsigned IPA archive; sign it with your own signing tool and provisioning setup before installing it on a device.

## iOS limits and research

CI runs the MjIpaCore unit tests on macOS without an iOS Simulator. It then builds the iOS app without signing and packages the built app as an unsigned IPA artifact. IPA validation reports ZIP structure, CRC and member SHA-256 values, Info.plist identity, executable presence, and supported Mach-O slice headers. Structural validation does not establish that an IPA is installable or that encrypted code was decrypted.

A standard iOS app has no supported public API to enumerate all other installed apps and read their signed application bundles. Private LaunchServices lookup or a path returned by a paired computer service does not by itself grant file access. House Arrest/AFC access to app-shared data is not access to the executable bundle. Mj-Ipa does not currently include an installed-app provider, and the device section states this explicitly.

Apple does not provide Mj-Ipa a public consumer API for listing a person's App Store purchase history and downloading the corresponding IPA files. App Store Connect and App Store Server APIs serve developer apps and in-app purchase records; they are not such a consumer download API. The Apple Account section is therefore marked unavailable. No Apple Account credentials are requested or stored.

This project does not use private APIs to bypass sandbox restrictions or decrypt FairPlay content. Downloading an IPA, adding SINF data, and decrypting FairPlay are separate operations. Neither `cryptid = 0` nor successful ZIP validation proves that an app is installable or fully decrypted.

SID research is deliberately informational and signing is not implemented. No SID-to-UDID equivalence or public signing API is assumed. A signature also does not mean an archive was decrypted or extracted.

Mj-Ipa does not currently enumerate or extract installed apps or authenticate an Apple Account. The source interface is architectural only and registers no device or account provider by default. The two acquisition sources have not been tested on iPhone14,3 / iOS 27.0.1.

No analytics, advertising, subscription, or backend service is included.

