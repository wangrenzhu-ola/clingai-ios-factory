# ClingAI Partner iOS Suite (5 Apps)

Clean, sanitized workspace containing the five upgraded and domain-isolated iOS applications prepared for QA verification and App Store review simulation.

## Applications

| App | Bundle ID | Release Version / Build | Debug Build | Endpoint Domain / Stage Worker |
|---|---|---|---|---|
| **Pvaunkread** | `com.Pvaunkread.app` | `1.1.0` / `2` | `1.99.1` | `https://pvaunkread.com` |
| **QuobiZen** | `com.QuobiZen.app` | `1.0` / `2` | `1.99.1` | `https://quobizen.com` |
| **ZwouftNuss** | `com.zwouftnuss.app` | `1.0.0` / `1` | `1.99.1` | `https://zwouftnuss-studio.juvymark1.workers.dev` (custom domain before ASC submission) |
| **QuevBruill** | `com.QuevBruill.app` | `1.0` / `2` | `1.99.1` | `https://quevbruill-studio.juvymark1.workers.dev` (custom domain before ASC submission) |
| **PustroKind** | `com.PustroKind.app` | `1.0` / `2` | `1.99.1` | `https://pustrokind-studio.juvymark1.workers.dev` (custom domain before ASC submission) |

## Dual-State Verification

1. **Debug (`CURRENT_PROJECT_VERSION = 1.99.1`)**: Launches directly into the full-screen portal view with `window.__nativeBridgeKey`, `window.__hostAppContext`, guest session persistence across cold restarts, and child popup `WKWebView` modal support (`createWebViewWith` / `webViewDidClose`) plus `mailto:`/`tel:`/`sms:` handling.
2. **Release (`CURRENT_PROJECT_VERSION = 1` or `2`)**: Displays each app's native domain-specific utility interface, on-device studio guides, privacy/terms/support pages, and interactive camera/microphone diagnostic benches.

## Attribution & Permissions Summary

- `Pvaunkread` & `QuobiZen`: Include ATT prompt and `AdjustSdk` attribution (aligned with `PrivacyInfo.xcprivacy` and `AppStore/review-submission.json`).
- `ZwouftNuss`, `QuevBruill`, & `PustroKind`: Completely free of ATT and third-party attribution SDKs.
- All 5 apps implement domain-specific Camera & Microphone utilities with matching `Info.plist` usage descriptions.
