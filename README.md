
# Determinant watchOS

<p align="center">
  <img src="Watch%20App%20Icon/Asset%20catalog/AppIcon.appiconset/AppIcon-watchOS-1024.png" alt="Determinant app icon" width="160">
</p>

A standalone Apple Watch client for [Matrix](https://matrix.org), built on the same [matrix-rust-sdk](https://github.com/matrix-org/matrix-rust-sdk) as [Element X iOS](https://github.com/element-hq/element-x-ios). It signs in, syncs, sends and receives on its own with encryption support. Your iPhone doesn't need to be nearby. It isn't affiliated with or supported by neither Element nor Matrix.

**Status:** Early working project, it is a fork of [Aether X watchOS](https://github.com/calini/aether-x-watchos) by Calini, with a few fixes and features I wanted to have on my personnal watch.

**Name:** [Determinant (Wikipedia)](https://en.wikipedia.org/wiki/Determinant)

I invite you to read the original Aether X readme to find more about the origin of this project.

## What it can do

- **Sign in:** pick a server (matrix.org by default), then sign in with a password, or with a QR code from Element X on a server that supports QR login.
- **Verify the watch:** compare emojis with another device, so encrypted history decrypts.
	- $\color{blue}{\text{[NEW] :}}$  [cfd7171](https://github.com/MatthusKakttus/determinant-watchos/commit/cfd7171a16ebf14684efe23513d02c1a634276f1) - Beeper support
- **Chats:** direct messages and groups, with previews and unread markers.
- **Spaces:** $\color{blue}{\text{[NEW] :}}$  [089c4d0](https://github.com/MatthusKakttus/determinant-watchos/commit/089c4d04c7cfc795ba59218ae8ab2a2b63086a02) swipe right from the chats to show only one space's chats. The choice is kept across restarts.
- **Profile pictures:** in the chats list, next to senders in groups, and your own in Settings. 
	- $\color{blue}{\text{[NEW] :}}$  [abfd378](https://github.com/MatthusKakttus/determinant-watchos/commit/abfd3783d2a0bce8a255fbc9f3d509db552afe23) - Profile picture not appearing fix 
- **Messages:**
  - read and send (dictation, the watch keyboard or the iPhone keyboard), reply and react;
  - pick quick reactions or any emoji;
  - retry failed messages.
- **Images:** view them full screen at the original resolution, and zoom with the Digital Crown.
- **Location:**
  - send your current location, or share it live for 15 minutes or 1 hour, with a Stop pill;
  - see other people's locations and live shares as maps.
- **Voice messages:**
  - record up to 5 minutes, review, then send;
  - play received voice messages.

## What's next

Details and smaller follow-ups are in [TODOS_WATCHOS.md](TODOS_WATCHOS.md).

### Push notifications

The watch only receives messages while the app is running. That covers wrist-up use, and background time during a live location share. Real push notifications need:

1. **A paid Apple Developer Program membership.** A free personal team can't use the push notifications entitlement (APNs).
2. **A push gateway for this app.** Element's push gateway only knows Element's own apps. A personal bundle ID needs its own gateway, e.g. [Sygnal](https://github.com/matrix-org/sygnal), set up with this app's APNs key.
3. **Registering a pusher** with the homeserver through the SDK, pointing at that gateway with the watch's APNs token. The session storage already has room for the pusher identifier.
4. **Decrypting notifications.** Most messages are end-to-end encrypted, so the notification has to be decrypted on the watch, the way Element X iOS does it in a notification service extension, before it can show the sender and message. The watchOS side of this still has to be worked out.

### Starting new DMs

Today you can only write in existing chats. Next is starting a direct message from the watch:
- search the homeserver's user directory;
- create the chat (the SDK supports this);
- keep typing short, using dictation or the iPhone keyboard.

### Audio calls

Calls come after that. watchOS allows real-time networking during calls (CallKit and audio contexts), so Matrix calls are feasible in principle. The first step is a spike comparing libwebrtc with a pure-Rust media transport for Element Call / MatrixRTC.

### Later

Syncing some state with the iPhone app, such as notification settings.

## Building

1. Clone Calini's SDK fork next to this repo, or set `MATRIX_RUST_SDK_PATH`:
   ```bash
   git clone -b watchos-http-transport https://github.com/calini/matrix-rust-sdk ../matrix-rust-sdk
   ```
   For the SE (2nd generation) or Series 6–8, use `-b watchos-http-transport-arm64_32` instead.
2. Build the SDK with `Tools/build-sdk.sh`.
   - The full build covers the simulator and devices, and takes about 12 minutes.
   - `--dev` builds for the simulator only.
   - `--arm64-only` skips `arm64_32`. This is automatic on `watchos-http-transport`.
3. Generate the project with `xcodegen`, then open `AetherXWatch.xcodeproj`.
4. For a real watch, copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig` and set your Team ID. [TESTING.md](TESTING.md) explains how to find it. Run a Debug build with Sleep Focus off.

## More

- [TESTING.md](TESTING.md): install steps and the manual test checklist for the watch.
- [TODOS_WATCHOS.md](TODOS_WATCHOS.md): open work, the SDK fork, and the plan for upstreaming the transport to matrix-rust-sdk.
- [SHARED_FROM_IOS.md](SHARED_FROM_IOS.md): code taken from Element X iOS, and what changed.
- `docs/superpowers/`: the design specs and implementation plans behind each feature.

## Licence

AGPL-3.0; see [LICENSE](LICENSE). The code imported from Aether X is © Calin Ilie, under `AGPL-3.0-only`. Code ported from Element X iOS (listed in [SHARED_FROM_IOS.md](SHARED_FROM_IOS.md)) keeps its original Element / New Vector copyright and `AGPL-3.0-only OR LicenseRef-Element-Commercial` headers.
