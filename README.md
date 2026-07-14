# Homeward Seven

Homeward Seven is a native SwiftUI iOS app for the adult child coordinating the first seven days after an older parent leaves the hospital. It turns one bounded discharge packet into source-linked draft instructions, requires individual caregiver confirmation, preserves conflicts as questions, and produces a selectively redacted handoff.

## Build and test

- Xcode 26 or later: `xcodegen generate`, then build the `HomewardSeven` scheme.
- Host-runnable core tests: `swift test`.
- Language mode: Swift 5.
- Minimum deployment target: iOS 14.0.

The committed `.xcodeproj` is generated from `project.yml`; XcodeGen creates project metadata only and does not generate product source.

## Privacy and AI configuration

Packet images, recognized text, structured items, and ownership state are stored locally with iOS data protection. Camera and notification permissions are requested only from their corresponding user actions. There is no analytics SDK, advertising SDK, account system, or cloud sync.

Kimi analysis is optional, requires explicit consent per packet, and has a complete on-device OCR/manual fallback. For local validation, supply the key through an untracked process environment variable (`APP_FACTORY_IOS_KIMI_API_KEY` preferred); never commit credentials. Before public release, the deploying organization must review the configured provider endpoint, region, retention terms, medical-data obligations, and user-facing disclosure. If that review is not complete, cloud analysis must remain disabled.

## Safety boundary

The app organizes explicit packet statements. It does not diagnose, reconcile conflicting medicines, recommend treatment, monitor symptoms, contact clinicians, or guarantee reminder delivery. Conflicted or incomplete items cannot create tasks or notifications.

## App Store handoff notes

- Provide final branded App Store icon artwork before submission; the rough package includes the required icon catalog slots.
- Reconfirm camera copy, notification copy, PrivacyInfo, provider terms, and regional availability against the release configuration.
- Exercise real-device camera, PDF import, notification, file-protection, Dynamic Type, VoiceOver, and share-sheet behavior during delivery QA.
- This rough build uses the source-verification-only acceptance profile and makes no Simulator runtime acceptance claim.
