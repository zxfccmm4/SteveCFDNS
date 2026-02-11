# SteveCFDNS Release Checklist

## Build and Test
- [ ] `xcodebuild -project SteveCFDNS.xcodeproj -scheme SteveCFDNS -destination 'platform=iOS Simulator,name=iPhone 17' build`
- [ ] `xcodebuild -project SteveCFDNS.xcodeproj -scheme SteveCFDNS -destination 'platform=iOS Simulator,name=iPhone 17' test`
- [ ] Manual smoke test: login, zone list, DNS list, SSL update, analytics, page rules, firewall, workers

## App Store Assets
- [ ] App Icon exported for all required sizes
- [ ] Screenshots captured for 6.7", 6.1", 5.5"
- [ ] App description prepared (zh-CN / en)
- [ ] Keywords and subtitle prepared

## Compliance
- [ ] Privacy policy reviewed and updated
- [ ] App privacy answers in App Store Connect aligned with data handling

## Distribution
- [ ] Archive created in Xcode
- [ ] Upload to TestFlight
- [ ] Internal test pass
- [ ] Submit for App Review
