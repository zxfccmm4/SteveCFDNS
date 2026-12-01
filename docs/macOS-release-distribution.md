# SteveCFDNS macOS Release Distribution

## Current Project Snapshot

- Target: `SteveCFDNSMac`
- Bundle identifier: `com.surgeee.stevecfdns.mac`
- Display name: `SteveCFDNS`
- Team: `SR789MN52U`
- Category: `public.app-category.utilities`
- Current release entitlements:
  - `com.apple.security.app-sandbox = true`
  - `com.apple.security.network.client = true`
  - `com.apple.security.application-groups = group.com.surgeee.stevecfdns`
- StoreKit products in code and `Products.storekit`:
  - `pro_monthly_sub`
  - `pro_yearly_sub`
  - `pro_lifetime`

## Recommended MVP Release Lane

- Primary lane: `App Store Connect -> TestFlight -> Mac App Store`
- Secondary lane: `Developer ID signed app + notarized container` only if direct download becomes a product requirement

Why this is the lower-risk path for the MVP:

- The app already depends on StoreKit products configured in App Store Connect.
- Apple documents TestFlight and App Store upload as the standard Xcode distribution flow for release builds.
- Apple documents App Sandbox as a Mac App Store requirement for apps submitted for review.
- The target already has `ENABLE_APP_SANDBOX = YES` and `ENABLE_HARDENED_RUNTIME = YES`.

Relevant Apple documentation:

- Distribution overview: <https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases>
- App Sandbox configuration: <https://developer.apple.com/documentation/xcode/configuring-the-macos-app-sandbox>
- Distribution-signed Mac code: <https://developer.apple.com/documentation/xcode/creating-distribution-signed-code-for-the-mac/>
- Notarization: <https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution>
- Packaging direct-distribution Mac software: <https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution/>

## Signing Status

Current local machine status:

- Present: `Apple Development: xiaofeng Zhou (58VFMDYMQF)`
- Missing for Mac App Store release:
  - `Apple Distribution`
  - `Mac Installer Distribution`
- Missing for direct distribution:
  - `Developer ID Application`
  - `Developer ID Installer` if distributing a signed `.pkg`

Practical consequence:

- Development builds work locally.
- Distribution signing, TestFlight upload, Mac App Store submission, and notarized direct export are still blocked until the required distribution certificates are installed for team `VXNXPX5UP8`.

## Release Steps

### Mac App Store / TestFlight

1. Install `Apple Distribution` and `Mac Installer Distribution` certificates for team `VXNXPX5UP8`.
2. Archive `SteveCFDNSMac` with `My Mac` selected as the destination.
3. Run `Validate App` in Xcode Organizer.
4. Use `Distribute App -> App Store Connect -> Upload`.
5. Enable internal TestFlight first, then external testers if needed.
6. Submit the validated build to App Review when metadata and screenshots are ready.

### Direct Distribution / Notarization

1. Install `Developer ID Application` and, if packaging a `.pkg`, `Developer ID Installer`.
2. Archive `SteveCFDNSMac`.
3. Export a Developer ID-signed build from Xcode.
4. Package the distributable artifact as the outermost container you intend to ship, typically `.dmg`, `.pkg`, or `.zip`.
5. Submit that outermost container for notarization.
6. Staple the notarization ticket to the same outermost container.
7. Test the final signed artifact on a clean Mac, including offline launch after stapling.

## Dual-Channel Caution

If the product later ships both a Mac App Store variant and a Developer ID variant, Apple documents that their default designated requirements are not mutually compatible. That matters if both variants need continuity for privacy-protected resources. Treat dual-channel shipping as a separate signing design task, not a free byproduct of the MVP lane.

Reference: <https://developer.apple.com/documentation/xcode/creating-distribution-signed-code-for-the-mac/>

## Screenshot Requirements

Apple App Store Connect Help currently documents the following for Mac App Store screenshots:

- Format: `JPG` or `PNG`
- Color space: `RGB`
- Resolution: `72 dpi`
- Count: `1` to `10` screenshots
- Supported Mac display sizes:
  - `1280 x 800`
  - `1440 x 900`
  - `2560 x 1600`
  - `2880 x 1800`

Reference: <https://developer.apple.com/help/app-store-connect/reference/screenshot-specifications>

## Screenshot Shot List

Use the macOS app in a standard light appearance and capture at one 16:10 size only for the first submission batch.

1. Split-view home showing account list and zones overview
2. Zone detail with analytics and status signals
3. DNS records list with add/edit workflow visible
4. Rules editor in raw-expression mode with token toolbar
5. Token diagnostics or permissions check result
6. Desktop paywall showing the sidebar plan picker

## Metadata Deliverables

- macOS-specific App Store copy lives in `docs/macOS-app-store-metadata.md`
- Shared app metadata file remains `AppStore-Metadata.md`
- Before submission, ensure the macOS copy does not claim features deferred from the macOS MVP, especially native widgets
