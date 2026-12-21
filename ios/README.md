# TailRemote iOS Viewer (unofficial build)

A thin native iOS/iPadOS wrapper around the TailRemote web viewer that every host
already serves on port 7443. It saves hosts, scans the host's QR code, and opens
the viewer full-screen in a WKWebView (WebRTC + touch input).

## Build an IPA
- **GitHub Actions (no Mac needed):** push this repo to your own GitHub fork,
  run **Actions → Build iOS Viewer (unsigned IPA)**, download the
  `TailRemote-iOS-unsigned-ipa` artifact.
- **On a Mac:** `brew install xcodegen && cd ios && xcodegen generate && open TailRemoteViewer.xcodeproj`,
  set your Team in Signing & Capabilities, then Run / Archive.

The CI IPA is **unsigned**. Install it with Sideloadly / AltStore (re-signs with
your Apple ID; free accounts expire after 7 days) or sign it with your own
developer certificate.

## Using it
- Tailscale mode: the iPhone/iPad must have the Tailscale app connected.
  Add `machine.tailnet.ts.net` (https and :7443 are filled in automatically).
- LAN / VPN mode: scan the QR code shown by the host (`http://<ip>:<port>/t/<token>`).
