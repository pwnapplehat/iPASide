# Changelog

All notable changes to iPASide are documented here. This project adheres to
[Semantic Versioning](https://semver.org/) and
[Keep a Changelog](https://keepachangelog.com/).

## [1.3.1] - 2027-01-02

### Fixed

- **Apple ID sign-in error `-20970` on valid accounts (2027-01-01 Apple serial rotation).** Apple began rejecting `X-Apple-I-SRL-NO: C02000000000` (and legacy serial `0`) at `GsService2/init` on 2027-01-01. Rotated the anisette machine serial to `C02000010000` across both MidService provisioning (`startMachineProvisioning` / `finishMachineProvisioning`) and `GsService2` requests, and bumped the remote anisette state file to `remote-v3-4.json` so existing installs cleanly re-provision under the new serial.
- **Transient HTTP 503 retries and diagnostics for Apple machine provisioning (issue #33, PR #34).** Added bounded backoff retries (up to 3 retries on fresh sessions) to `RemoteAnisette._apple_post()` on HTTP 503, recorded sanitized `AnisetteProvisioning/start|finish` HTTP status and transport events in `gsa-trace.log` without secrets, and clarified Diagnostics' anisette status to note that Apple reachability is not tested live.

## [1.3.0] - 2026-12-27

### Added

- **Full native macOS support (Apple Silicon `arm64` and Intel `x86_64`).** iPASide now ships as self-contained macOS `.dmg` installers (`iPASide-1.3.0-macos-arm64.dmg` and `iPASide-1.3.0-macos-x86_64.dmg`) with an embedded Python 3.12 runtime, full Metal/Impeller rendering at native display refresh rate, crisp macOS HIG Dock icon, native file/folder dialogs, native traffic-light window chrome, `~/Library/Application Support/iPASide` storage, `usbmuxd` IPC pairing-record lookup (no `/var/db/lockdown` SIP issues), `launchd` LaunchAgent background auto-refresh (`~/Library/LaunchAgents/com.ipaside.autorefresh.plist`), and macOS `.dmg` self-update selection with SHA-256 verification.

### Fixed

- **Apple ID sign-in error `-20970` on valid accounts (issues #31, #32).** Added `"capp": "Xcode"` to GrandSlam `cpd` along with `X-Apple-Client-App-Name: Xcode` and `X-Apple-I-Client-Bundle-Id: com.apple.dt.Xcode` on both GrandSlam and remote anisette provisioning requests.
- **Apple ID sign-in error `-29004` on fresh provisions (issues #29, #30).** Sent `X-Apple-I-SRL-NO` and `X-Apple-App-Info` during `startMachineProvisioning` / `finishMachineProvisioning` and bumped the remote anisette state file to `remote-v3-3.json` for clean re-provisioning.
- **Mid-sideload `1100: Your session has expired` errors.** Remote anisette fetches now stay pinned to the server that provisioned the current identity (retrying once on transient errors) instead of sending one server's `adi_pb` to a different server, and `ani.iloader.app` is now tried first.
- **Light-mode hover dark flicker in sidebar and buttons.** Replaced `Colors.transparent` (`#00000000`) fade targets with `surfaceHover.withValues(alpha: 0)` (and `danger.withValues(alpha: 0)` for destructive actions) so hover transitions interpolate smoothly without dipping through grey.
- **False Diagnostics warning on end-user machines.** Removed the developer-only `Flutter SDK` check from `doctor` so end-user Diagnostics report `ok` when all runtime checks pass.

## [1.2.21] - 2026-12-26

### Fixed

- **Apple ID sign-in errors `-29004` ("possible environment mismatch") and `-20970` on valid accounts (issues #28, #29).** Omitted `X-Apple-I-MD-RINFO` from GrandSlam `cpd`, switched remote Mac anisette to a coherent modern Mac identity (`MacBookPro17,1`, `Mac OS X;27.2.1;26B131`, `Darwin/27.2.0`) with a valid Mac serial number (`C02000000000`) and `GsService2` headers (`X-Apple-I-SRL-NO`, `X-Apple-App-Info`, `X-Xcode-Version`), bumped the remote anisette state file to `remote-v3-2.json` for a clean re-provision, added `ani.iloader.app` to the fallback list, and added a one-time reset + re-provision retry if `-29004` occurs.
- **Library per-device tracking and Refresh targeting (issue #27).** Sideload records are now keyed per device (`<bundle_id>@<udid>`, backward-compatible with legacy records), store `device_name`, and display the device name on each Library row. Single-app Refresh and Remove now pass `--udid` so multi-device setups always target the exact phone each row belongs to.

## [1.2.20] - 2026-12-24

### Fixed

- **Dropped Apple sign-in connections (`RemoteDisconnected`, issue #26).** `gsa._gsa_http()` now retries transient dropped TCP connections (excluding TLS/proxy errors) on idempotent sign-in steps (`GsService2/init` and `auth/numbers`), records transport errors in `gsa-trace.log`, and wraps persistent transport failures in a clear error message instead of leaking a raw Python exception.
- **Transient GrandSlam HTTP 503 retries (issue #25).** Retries transient HTML 503 responses on fresh sessions with bounded backoff (up to 4 attempts) instead of a single immediate retry.
- **Duplicate SMS verification codes on SMS-only accounts.** When `GET /auth` already returns `HTTP 201` with an active SMS challenge, iPASide no longer sends a second redundant `PUT /auth/verify/phone` request.

## [1.2.19] - 2026-12-21

### Fixed

- **Apple ID sign-in HTTP 503 at `GsService2/init` (issues #19, #21, #22, #23).** Apple's GrandSlam edge rejects any `X-MMe-Client-Info` carrying `<macOS;` and requires `<Mac OS X;`. Both the default remote Mac anisette server's updated identity and iPASide's newer-Mac fallback sent `<macOS;`. iPASide now normalizes `<macOS;` to `<Mac OS X;` across remote identity parsing, the newer-Mac fallback, and GrandSlam requests.
- **Freshly downloaded IPAs failing with "Invalid argument" on Windows.** Opening a newly written IPA (such as a freshly downloaded Dopamine release) can race Windows Defender real-time scanning and return transient `OSError` errno 22 (`EINVAL`). `ipa.inspect()` now retries that specific transient open error briefly without masking real zip/plist corruption or missing files.

## [1.2.18] - 2026-12-01

### Fixed

- **A kept `.appex` extension can fail AMFI validation.** Signing a nested bundle always signed it as "not the main binary", which is correct for a `.framework` dylib but wrong for an extension's own standalone executable. iOS rejected the entitled, unflagged extension outright, so a kept Live Activity / WidgetKit extension rendered as a black Dynamic Island with no Lock Screen card. Extensions are now signed with `CS_EXECSEG_MAIN_BINARY` set, matching what a real Mach-O executable needs (issue 20).

## [1.2.17] - 2026-11-15

### Fixed

- **A Mach-O with no signature can be signed.** Signing adds a code-signature slot when the file has unused space in its header, then fills it. LiveContainer's certificate importer is one of those files, so LiveContainer setup no longer stops with "no existing code signature to replace" (issue 18).

## [1.2.16] - 2026-11-12

### Added

- **Export unsigned IPA.** Advanced options can save the tweaked IPA without an Apple ID, a device, or a certificate. Turning that option on does not ask you to sign in.
- **Extensions can be kept.** They are still removed unless you turn that off under Advanced options. You can then keep all of them, or tick the ones to keep. A kept extension is signed with the app's profile, or with its own App ID if you ask for that.
- **Tweaks load from Frameworks.** A tweak that needs Substrate gets the bundled legacy CydiaSubstrate framework, or ElleKit if you tick that box.

### Changed

- **Signing no longer uses zsign.** iPASide builds the signature itself: SHA-1 and SHA-256 code directories, the profile's entitlements, and a CMS signature. Frameworks and extensions are signed from the inside out. Files that are not changed stay compressed.

### Fixed

- **Signing continues when another Apple team already owns an App Group identifier.** Apple refuses to create a `group.*` string another team registered. iPASide tries that identifier first. If a fresh list still does not show it on this team, it registers `group.….<TEAMID>` instead and signs with that.
- **Typing in Advanced options no longer jumps the page.** Bundle identifier and display name update without scrolling the window on every key.

## [1.2.15] - 2026-11-11

### Changed

- **Signing keeps App Groups that are already in the IPA.** Before the provisioning profile is downloaded, iPASide reads `com.apple.security.application-groups` from the main executable's signature and registers those `group.*` identifiers on the App ID. The profile Apple returns then includes them, and zsign signs with that profile. Groups required by a named signing profile (LiveContainer) are kept and merged with the IPA's groups. See `docs/app-group-signing.md`.
- **App names with accents can be signed** (issue #17). Apple rejects an App ID name such as `Pokémon GO` (result code 35, `appIdName`). The name sent to Apple is now plain ASCII (`Pokemon GO`). The name on the iPhone is unchanged.

## [1.2.14] - 2026-10-29

### Fixed

- **"You already have a current iOS Development certificate or a pending certificate request" (Apple
  error 7460) now explains itself** (issue #14). On a free Apple ID that already holds development
  certificates made by other tools (an `iloader` one and another, in the report), Apple refuses to issue
  a new one for iPASide, and its sentence reads as if iPASide had made the existing one. The message now
  names the other certificates, says that iPASide never revokes a certificate it did not create (that
  would stop every app it signed from opening), and says how to continue: revoke one of them on the
  Account page, accepting that the apps it signed stop opening until the tool that made it signs them
  again. Nothing is revoked automatically, as before.

## [1.2.13] - 2026-10-27

### Fixed

- **The app could only be read with a screen reader by object navigation.** Every control is a
  custom-painted card or button over a bare gesture recogniser, so it had no role and no focus node:
  NVDA could find the text inside a button but Tab never reached it, and nothing said whether a
  checkbox was checked or which screen the sidebar had selected. The shared `Hoverable` now gives each
  control one merged node with a name, a role (button, checkbox, switch, selected option) and its
  state, an Enter/Space activation handler, and a focus node; keyboard focus reuses the hover
  treatment so it is visible. Checkboxes and switches keep focus when they go busy instead of dropping
  the user's place mid-action, and a collapsed "Advanced options" panel no longer leaves its controls
  readable or in the tab order. Text fields carry the label drawn above them, icon-only buttons take
  their name from their tooltip, the sidebar and the page are separate focus groups so Tab walks the
  nav rail and then the screen instead of bouncing between them, dialogs announce their title, and
  install progress announces each step. Checked with NVDA on the built app: tab order, activation,
  checkbox and switch state, option chips, text fields, and the selected-screen announcement.
  Contributed by @serrebidev (#15). The dialogs' Enter and Escape shortcuts were checked against the
  new focusable buttons: Enter or Space on a focused Cancel cancels, Enter on a focused Confirm
  confirms once, and the dialog's own Enter still confirms when nothing else has focus.
- **A build without `vendor\zsign.exe` now stops** instead of producing an installer that installs and
  starts fine and then fails every sideload with "zsign not found". The message says how to build the
  binary. CI is unaffected, since it builds zsign first. Contributed by @serrebidev (#16).

## [1.2.12] - 2026-10-26

### Fixed

- **"Apple's device service is missing" on a Windows that is not in English** (issue #13: Italian
  Windows, where `sc query` labels the state line `STATO`, so a running Apple Mobile Device Service was
  read as missing and iPASide told the person to reinstall iTunes). The service state is now asked of
  the Windows service manager, which has no language; the `sc` fallback reads the state number and
  name, not the label. Checked against the real service manager and against Italian, German and
  French `sc` output.
- **Sign-in failed with Apple error -23782, "A Mac with macOS version 10.13 or later is required"**
  (issue #14, and many iloader reports): every public anisette service describes a Mac running Mac OS X
  10.12.6, and for some Apple Accounts Apple now refuses that at the first sign-in step. iPASide now
  answers that one error by presenting a newer Mac identity (a MacBookPro13,3 on macOS 13.6.7, the
  same hardware the services report) and asking again, for the rest of that sign-in and afterwards.
  Accounts that sign in today are not touched, because the newer identity is only used after Apple
  asks for it. Checked that Apple accepts the identity at the first step; **not checked against an
  account that actually gets -23782**, so whether it is enough for such an account is still open. If
  Apple refuses it too, the error now says so instead of repeating Apple's sentence.
- The message shown with the code box after a refused text message no longer says "wait a few
  minutes" twice.

## [1.2.11] - 2026-10-25

### Fixed

- **Apple ID sign-in stopped at the text-message step with HTTP 403** (issue #12; the same 403 is
  reported in iloader#932). iPASide always asked Apple to text phone number id `1`, a guess that is
  only right for an account with a single number that was never replaced. It now asks Apple for the
  account's trusted numbers and texts a real one (preferring a number Apple delivers by text), and the
  code is submitted for the same number. If Apple cannot list the numbers, the old default is used, so
  accounts that worked keep working. **Not confirmed against the reporter's account**: Apple's 403 has
  no readable explanation in the log, so whether a wrong number id was the cause is still open.
- **A refused text message now says so** ("Apple would not text a verification code (HTTP 403)") and
  quotes Apple's own explanation when it gives one, instead of a generic connection error. When Apple
  had already pushed a code to the person's devices during the same sign-in, iPASide now asks for that
  code instead of failing. Replies that mean "a code is already on its way" (Apple's -22979 / -22981
  and an open challenge) are accepted, so the person is asked for the last code rather than blocked.
- `gsa-trace.log` now records Apple's error code (`svc=`) and how many trusted numbers it listed for
  the text-message steps, never a number or a message.

## [1.2.10] - 2026-10-24

### Fixed

- **Sideloading to an iPhone or iPad on iOS 10 or earlier** (issue #11: an iPad 2 on iOS 6.1.3 failed
  every app with `ApplicationVerificationFailed: None`). iPASide signs with a SHA-256-only code
  signature, which iOS 11 and later accept, but iOS 10 and earlier only verify a SHA-1 one and refuse
  the app. Devices on iOS 10 or earlier now get zsign's dual signature (SHA-1 and SHA-256), chosen
  automatically from the connected device's iOS version; everything newer is signed exactly as before.
  Checked that the bundled signer produces it, by reading the code signature of an app signed both
  ways (SHA-256 only, versus SHA-1 in the primary slot plus SHA-256 in the alternate slot). **Not
  checked on a real iOS 6 to 10 device**, so whether that is the only thing an old device objects to is
  still open.
- **A failed install now says what can be read off the app and the device**, instead of passing Apple's
  one-line message through bare: an app that needs a newer iOS than the device has, or that has no
  code for the device's CPU (an arm64-only app on a 32-bit iPad). Nothing is claimed that cannot be
  read, and Apple's own message is kept above the explanation.
- **Thin 32-bit apps were not recognised** (the Mach-O magic for a little-endian 32-bit binary was
  written `0xECFAEDFE` instead of `0xCEFAEDFE`). Their CPU architecture could not be read and they
  skipped the FairPlay-encryption check; both now work.
- `sign --legacy-sha1` adds the same dual signature when signing by hand.

## [1.2.9] - 2026-10-23

### Fixed

- **Apple ID sign-in works again after Apple's second change** (`Apple error -80046` at the final
  token request, reported in #9 and #10). Apple now refuses anisette generated by Apple's Android
  libraries for sign-in, whatever identity is claimed: the password and two-factor steps succeed and
  then the token request is rejected. Every open-source sideloader reached the same point and moved
  to the same fix, so iPASide now gets anisette from a Mac anisette service too, the way iloader and
  xtool do (SideStore lists the same servers). Each install makes its own random identity and
  provisions it once; after that, one HTTPS request returns fresh headers. Apple's sign-in itself
  still goes straight from this PC to Apple.
- The service is not shared with Apple credentials: it never receives an Apple ID, password,
  verification code, session token or pairing file. It can see your IP address and the random
  identifier and opaque provisioning data it relays. All connections verify TLS, and everything a
  server sends back is validated before use.
- Three servers are tried in order (`mac-ani.jkcoxson.com`, `new.ani.sidestore.io`,
  `ani3.stikstore.app`), so one volunteer-run service being down does not stop sign-in. Set
  `IPASIDE_ANISETTE_SERVER` to use your own. The earlier local emulator remains available as
  `IPASIDE_ANISETTE=local` for diagnosis.
- **Settings > Anisette** now shows which provider is active, the services in order, and a short
  privacy note. Diagnostics reports the same.

## [1.2.8] - 2026-10-17

### Added

- **`%LOCALAPPDATA%\iPASide\gsa-trace.log`** records one line per Apple sign-in request: the step,
  the HTTP status and Apple's own error code and message. It never contains a request, a response
  body, a password or a token, and it stays under 200 KB. Apple changes sign-in often, and a failure
  report with this file shows which step failed.

### Fixed

- **Apple ID sign-in no longer fails with `Apple error -80045: This action cannot be completed at
  this time.`** Since 2026-10-12 Apple's sign-in server rejects that error at the very first
  request for every account and every network, which also broke AltStore, SideStore and iloader.
  The cause is the device identity sent in `X-MMe-Client-Info`: the anisette data is generated by
  Apple's Android libraries, but the identity reported was a Mac with Xcode. Apple now answers
  that with `-80045`, drops an Android identity with HTTP 503, and accepts a Windows one. iPASide
  now sends one Windows identity to every Apple service it talks to (sign-in, two-factor and
  developer services). Checked live against `gsa.apple.com` with a nonexistent Apple ID, so no
  real account was involved: Apple went from `-80045` to its ordinary "account information was
  entered incorrectly". Apple has changed this rule repeatedly since 2026-10-12, so it may need
  another update.
- **Two-factor sign-in works again for trusted-device accounts** (`-22411` / "This action cannot be
  completed at this time" with a code popup on the phone). Apple now pushes the verification code
  during the second sign-in request and says so with `hsc 409`, instead of naming the second factor
  in `au`. iPASide only looked for `au`, concluded no code was needed, and asked for the final tokens
  straight away, which Apple refuses. It now recognises the new reply and asks for the code that
  Apple already sent, without requesting another. An `au` of `repair`, which only means the account
  has no second factor, is no longer treated as a challenge.
- When the provisioning helper stops because of a software error (for example a missing module),
  the message now says so and quotes the error, instead of telling people to change Windows
  Exploit protection settings.

## [1.2.7] - 2026-10-14

### Fixed

- **Sign-in no longer ends with a bare "engine exited unexpectedly" when Windows kills
  Apple's device-provisioning emulator** (issue #8). The emulator is native code that
  JIT-compiles into memory, so Windows Exploit protection (Control Flow Guard, hardware
  shadow stacks, dynamic-code blocking) or a security product that enforces the same can
  terminate it with no traceback. It now runs in its own helper process, so that ends one
  sign-in attempt instead of the engine. The red message names the helper's exit code
  (for example `0xC0000409`), quotes what it last printed, and says which Exploit
  protection settings to switch off for `engine\python\python.exe`. Reproduced locally by
  starting the helper under each mitigation; the engine survives, reports the cause, and
  the next sign-in starts a fresh helper.
- With the emulator out of the engine process, the engine's crash handler stays quiet on a
  sign-in that works. Unicorn handles a few access violations itself, and the handler had
  been printing each one as a "Windows fatal exception" traceback.

### Changed

- When the engine process dies during sign-in, the red message includes the process exit code and the last lines it printed, and the same text is written to `%LOCALAPPDATA%\iPASide\engine-fault.log`. A native crash also dumps a traceback before the process exits.

## [1.2.6] - 2026-09-18

### Fixed

- **Apple ID sign-in no longer dies with HTTP 503 from GsService2 before 2FA.**
  Apple's GrandSlam edge returns an HTML 503 for two independent reasons: a
  keep-alive connection is spent after two requests (sign-in is three), and any
  `X-MMe-Client-Info` whose client token is `com.apple.dt.Xcode` is dropped at
  the edge. Anisette still reports `Xcode/3594.4.19`. iPASide now uses a
  throwaway HTTP session per GSA request (`Connection: close`) and presents
  `com.apple.akd/1.0`. Live-checked against gsa.apple.com: the Xcode token 503'd
  on the first request; akd reached the service; a full Apple ID sign-in
  completed through 2FA and `apptokens`.
- **SMS two-factor codes can be submitted.** Accounts that get SMS instead of a
  trusted-device prompt were stuck after the password. Incorrect codes now show
  Apple's message instead of a bare HTTP 400.

## [1.2.5] - 2026-08-18

### Added

- **The device list updates while the app stays open.** Plug in or unplug an
  iPhone and Home, the picker, and every device-targeted screen follow usbmux
  Attached/Detached immediately. The engine's persistent `serve` process holds a
  Listen socket and emits a listing event; the desktop shell applies it. There is
  no poll and no "click the window to notice the cable".

## [1.2.4] - 2026-08-14

### Changed

- **Pairing matches iLoader's job, without keeping iLoader.** Settings copy and
  the README now say that USB Trust plus Create keys writes the merged file
  iLoader would, on iLoader's iOS range (15–26). After Place, the phone does not
  stay plugged in: EscapeOS / StikDebug / SideStore use LocalDevVPN. EscapeOS
  itself is iOS 18 and 26 only; iPASide still sideloads and places pairing files
  on the wider iLoader range.

### Fixed

- **`pairing --app` accepts the unsuffixed bundle id.** Place no longer misses
  EscapeOS when the CLI is given `com.ipaside.escapeos` instead of the
  team-id install id.

## [1.2.3] - 2026-08-14

### Added

- **iPASide creates Remote Pairing keys itself.** Plug the iPhone in over USB
  (already trusted) and Settings → Pairing file → Create keys. EscapeOS and
  StikDebug on iOS 26.4+ no longer need an iLoader file. Import remains optional.
  `pairing --create` and `pairing --deliver --app BUNDLE_ID` are on the CLI.
  Sideload still places the file automatically for EscapeOS and the other
  consumers.

### Changed

- **Pairing file lives in Settings**, not Home: USB / Remote Pairing status,
  create / import / export, place into every supported app, or Place on one app.

## [1.2.2] - 2026-08-14

### Added

- **Pairing file on Home.** Import an iLoader (or other) pairing plist, export
  this PC's record as XML, and place it into every supported app installed on
  the phone — EscapeOS, SideStore, AltStore, LiveContainer, and StikDebug —
  under the filename each app looks for. Sideloading EscapeOS places the file
  automatically. The card reports USB pairing keys and Remote Pairing keys
  separately, because iOS 26.4+ EscapeOS and StikDebug need the Remote Pairing
  half that Windows Lockdown alone does not write.

## [1.2.1] - 2026-08-13

### Fixed

- **Dopamine compatibility is device- and build-aware.** A12 iPhones retain
  their real iOS 18 ceiling while eligible A12/A12X/A12Z iPads reach iPadOS
  26.0.1. Dopamine 3.0.5's iOS/iPadOS 26.1 beta 1–3 support is matched by exact
  build number, so the patched 26.1 final release is never accepted by mistake.
- **Install revalidates and pins the target device.** The engine now checks the
  live compatibility list immediately before downloading, then installs to that
  exact resolved UDID; direct CLI calls and a device swap cannot bypass the
  compatibility gate.
- **The compatibility catalog now covers missing and mislabeled hardware.**
  Legacy A8X/A9X/A10X iPads, current iPads through M5, iPod touch models, and
  iPhone 17e are represented with model-specific firmware ceilings. The remote
  schema is validated before any rule can influence installation.

## [1.2.0] - 2026-08-13

### Added

- **Jailbreak tab.** iPASide now checks whether
  [Dopamine](https://github.com/opa334/Dopamine) supports your connected
  iPhone — worked out from its chip and iOS version — and installs the latest
  release in one click. It is an ordinary sideload: iPASide signs and installs
  Dopamine and refreshes it before its 7-day profile expires, and the exploit
  only runs on the phone the first time you open Dopamine.
- **Live compatibility list.** The supported chips and iOS ranges are fetched at
  runtime from `compat/dopamine.json` in this repo, so support can widen (a new
  iOS, a newer device) by editing that one file — no new iPASide build required.
  If the list can't be fetched, the tab shows a Retry button instead of guessing.

## [1.1.6] - 2026-08-01

### Fixed

- **Update banner was absurdly tall.** Title, body and buttons were stacked
  vertically while most of the window width sat empty. It is now one horizontal
  strip — status on the left, See Changes / Download|Install / Later on the
  right — the same shape as BitBroom's InfoBar.

## [1.1.5] - 2026-08-01

### Added

- **Update banner under the title bar** (BitBroom-style): when a newer release is
  available, Download / Install now, See Changes, and Later sit above the rest of
  the window — the same actions as Settings → Updates, so an update is never
  buried in Settings alone.

### Changed

- **In-app updates install silently and hand off cleanly.** Install now launches
  Setup with `/SILENT /NORESTART /CLOSEAPPLICATIONS /RESTARTAPPLICATIONS`, then
  closes iPASide so AppMutex releases; the installer relaunches the new build when
  it finishes (the Setup script no longer skips the post-install launch under
  `/SILENT`).

## [1.1.4] - 2026-08-01

### Fixed

- **On Chinese Windows, Apple ID sign-in showed the 2FA code screen but no code
  ever arrived on the phone** ([#5](https://github.com/pwnapplehat/iPASide/issues/5)).
  1.1.3 fixed the latin-1 crash from issue #3 by keeping ASCII timezone/locale
  values, but Windows locale *display names* like ``Chinese (Simplified)_China``
  are ASCII and were left unchanged. Apple's trusted-device endpoint answers
  **HTTP 500** for that value and never pushes a code - proven live against
  ``gsa.apple.com`` (same request with ``zh_CN`` returns 200). Locales are now
  mapped to Apple-style tags (``zh_CN``, ``en_US``, …), and if Apple rejects the
  2FA trigger the app reports that instead of claiming a code was sent.

## [1.1.3] - 2026-07-31

### Fixed

- **Signing in to an Apple ID failed on non-English Windows with a cryptic
  ``latin-1`` error.** After the password check succeeded, the trusted-device 2FA
  step puts anisette fields on the HTTP request. The upstream anisette package
  fills ``X-Apple-I-TimeZone`` from the OS timezone *display name*, which on a
  Chinese install is ``中国标准时间`` (and similarly localized on other languages).
  HTTP headers are latin-1, so urllib3 raised
  ``'latin-1' codec can't encode characters in position 0-5`` and sign-in never
  reached the code prompt ([#3](https://github.com/pwnapplehat/iPASide/issues/3)).
  Timezone and locale are now rewritten to ASCII Apple-style values (abbreviation
  or ``GMT±HH:MM``, and an ASCII locale tag) at the single place every caller gets
  anisette headers, so GrandSlam 2FA and developer services stay wire-safe. Nine
  regression tests reproduce the exact encode failure and pin the sanitiser.

## [1.1.2] - 2026-07-29

### Fixed

- **Signing an IPA larger than about 2 GB failed immediately with "Unzip failed!".** The
  bundled signer (zsign) reads IPAs through a copy of minizip that, on Windows, falls back
  to 32-bit file offsets, so it could not seek past the 2 GB mark to reach the ZIP index of
  a large app - a 4 GB game's IPA never got past unzipping, no matter how many times you
  tried. Both reading and writing the archive now go through the 64-bit Windows file API
  (iowin32), and the fix is proven by signing a real 4.19 GB IPA end to end: unzip, sign all
  53 frameworks and the app, and repack to a valid 4.19 GB output. Anything under 2 GB was
  never affected, which is why most apps signed fine.

- **Signing in could break permanently with a cryptic archive error.** iPASide sets up Apple
  sign-in using a small set of device libraries it downloads once from a public host and
  caches together with the provisioning state. If that download was intercepted (a proxy or
  captive-portal page arriving in place of the archive) or the cache was left half-written by
  an interrupted first run, every later attempt re-threw a raw "not a gzip/bzip2/xz/tar file"
  error from deep in the archive parser - and the only way out was to find and delete the
  cache file by hand. Now a cache that will not load is discarded and rebuilt automatically,
  the download is verified to be a real archive before it is used (and retried if not), and a
  genuine failure reports that the provisioning server may be down or the network is blocking
  it, instead of a parser stack trace. The libraries are still downloaded, not bundled, so
  nothing of Apple's is redistributed.

## [1.1.1] - 2026-07-28

### Fixed

- **The Install LiveContainer button worked at all.** 1.1.0 shipped with `download()`
  missing the `variant` parameter the command line passed it, so installing LiveContainer
  without supplying an IPA yourself - which is what the button does - failed immediately
  with `download() got an unexpected keyword argument 'variant'`. Every function involved
  had tests; the wiring between them did not. There are now tests that drive each
  `livecontainer` command through the real argument parsing into the real functions,
  stubbing only the network, the device and zsign, so a parameter renamed on one side and
  not the other fails there instead of on someone's PC. Seven of them fail against 1.1.0.

### Added

- **LiveContainer's own icon** on its tab, read from the phone rather than the IPA, so it
  is the icon actually on the home screen.
## [1.1.0] - 2026-07-28

### Added

- **LiveContainer support, which is a way around the three-app limit.** A free Apple ID
  allows three sideloaded apps on a device at once. LiveContainer runs other apps inside
  itself, so the phone counts one however many are loaded into it. One press in the new
  LiveContainer tab downloads the current release, signs it with what it needs, installs
  it, and hands it the signing certificate. Verified end to end on an iPhone 8 Plus with a
  free Apple ID: JIT-less self-test passing, and an app installed inside it and launched.

  Three things had to be established first, none of them obvious:

  - **Free accounts can use app groups.** LiveContainer reaches its certificate through a
    shared container, and the received wisdom is that this needs a paid account. It does
    not: enable the `APG3427HIY` capability on the App ID, assign the group, *then*
    download the profile, and the profile grants it. Order matters and nothing fails
    loudly if you get it wrong - the profile simply comes back without the group.
  - **The entitlements have to be spelled out.** A profile grants `TEAMID.*` for keychain
    access, but LiveContainer looks for 128 explicit
    `TEAMID.com.kdt.livecontainer.shared.N` groups, and other signers write the wildcard
    instead - which is why its maintainers require AltStore or SideStore. The wildcard
    legally covers the explicit entries, so signing with the expanded list is accepted.
    This is what zsign's `-e` is for, and iPASide was not using it.
  - **The certificate cannot be delivered from a PC.** LiveContainer reads it from the app
    group's `UserDefaults`, and that container is unreachable over `house_arrest`: AFC
    lists directories through `..` but refuses to open or stat anything outside the app's
    own container. So iPASide leaves an import request in LiveContainer's `Documents` -
    which *is* writable - and injects a small dylib that performs the import on first
    launch, using the same calls LiveContainer's own Settings would. The dylib is built on
    a macOS CI runner, because an iOS arm64 Mach-O cannot be produced on Windows.

  LiveContainer's own code is not modified. All eleven Mach-O binaries in the bundle,
  including the 1.5 MB framework its logic lives in, are byte-identical to the release
  build; what changes is the code signature, one added `LC_LOAD_DYLIB`, and the
  team-scoped bundle id a free account requires. Its app extensions are kept rather than
  stripped, unlike an ordinary sideload, because `LiveProcess.appex` is its multitasking.

- **Apps run inside LiveContainer, installed from iPASide.** An app placed in
  LiveContainer is not installed on the phone, so it uses none of the three slots and has
  no seven-day expiry of its own - proved on hardware, where one guest app is running on a
  provisioning profile that expired nine months ago and another has no profile at all.
  iOS never installs them, so it never checks. They stop working only when LiveContainer
  does, and iPASide already keeps that refreshed.

  Installing one needs nothing clever: LiveContainer's own importer moves the unzipped
  bundle into place and then patches and signs it, and the patch is triggered by the
  absence of its revision marker. So iPASide writes the bundle over `house_arrest` and
  LiveContainer does the rest - none of its private format is reproduced, and iPASide
  signs nothing. Measured at 7.9 MB/s, so a 300 MB app lands in under a minute.

- **On-device refresh, with the SideStore build.** Each LiveContainer release carries a
  second IPA with SideStore inside the same bundle id, so a store that can re-sign apps on
  the phone costs no extra app slot. iPASide installs that build by default and hands it
  this computer's pairing record.

  The pairing file needed one fix to be usable: usbmux on Windows writes every key a
  lockdown session needs *except* `UDID`, because the file name carries it. Handed to
  SideStore on its own, with no name to read, an otherwise complete record is rejected as
  "invalid or missing". Adding the key is the whole difference - confirmed by SideStore's
  own log, which then reported the file loaded and minimuxer bound to 127.0.0.1.

  Two things it needs that iPASide cannot provide are stated in the app rather than left
  to be discovered: a local device VPN must be connected before a refresh starts, and
  SideStore runs an iOS Shortcut named exactly `TurnOffData` when it finishes. Without
  that Shortcut the Shortcuts app opens with an error even though the refresh worked, and
  Shortcuts cannot be created from a PC.

- **An Account tab.** Certificates, App IDs and devices for any signed-in Apple ID, with
  each certificate labelled by the tool that registered it, and revoke / delete for
  tidying up. This exists because a free team routinely holds several certificates -
  verified holding three at once, iPASide's alongside Xcode's on a Mac and SideStore's on
  a phone - and nothing showed which was which.

- **`livecontainer` engine command** - report status, `--download` a release, `--setup`
  the whole thing, or manage what runs inside it with `--apps`, `--add` and `--remove`.
  `--variant` picks the build. Takes `--udid` / `--connection` and the signed-output
  options like any other device command.

- **`revoke-cert` engine command**, and `--email` on `slots` and `delete-app-id`, so
  account housekeeping can name which Apple ID it means.

### Changed

- **Signing profiles.** A sideload can now name a profile that contributes app groups, an
  explicit entitlements plist, and a dylib to inject. Only the profile's *name* is
  recorded, so a re-sign months later regenerates whatever the app requires then and finds
  the dylib wherever that build keeps it - rather than replaying values, and an install
  path, that were true once.
- **The progress stepper takes a schedule.** Phase names, labels and which phases can
  honestly report a percentage now live in one place, so a flow with different phases is a
  constant rather than a second copy of the state machine. A LiveContainer setup draws five
  steps; a sideload still draws three.

### Fixed

- **iPASide no longer revokes other tools' signing certificates.** When it needed to issue
  a new one it revoked *every* development certificate on the team. Apple scopes that limit
  per machine rather than per account, so a team routinely holds several - which means the
  old behaviour would destroy a user's Xcode certificate, or SideStore's, on a fresh
  install, a lost cache, or an expired certificate. Every app those had signed then stops
  launching, in tools iPASide has no part in. It now revokes only a certificate registered
  under its own machine name. The failed-revocation path no longer swallows the error into
  an `except: pass` either; it is used to explain a request that then fails.
- **Apps with deeply nested frameworks can be signed on Windows.** zsign writes a temporary
  file beside every Mach-O it re-signs, through APIs capped at `MAX_PATH`. A bundle whose
  frameworks nest inside frameworks - a Swift package product names itself twice, once as
  the folder and once as the binary - is ~180 characters deep before the working directory
  is counted, and over the limit zsign dies on an `fopen` with both streams empty and a -1
  exit. Nothing downstream could explain it. The working directory is now sized against the
  IPA up front, and moved somewhere shorter when it will not fit; where nothing fits, it
  says so and names the fix. Found on LiveContainer's SideStore build, but it applies to any
  app with nested Swift package frameworks.
- **`slots` no longer reports the App ID limit as spare capacity.** It printed registered
  identifiers as `N/10`, but the ten is a ceiling on *new* registrations over a rolling
  seven days while the list is what exists - so `2/10` read as eight to spare when the
  week's allowance could already be spent, which is exactly how a refresh gets refused
  after the tool said there was room. Now two separate numbers, with the difference stated,
  and `delete-app-id` says every time that it frees the name rather than the allowance.
- **A refresh now re-delivers LiveContainer's certificate.** Re-signing without doing so is
  harmless while the certificate stays the same and silently wrong when it does not: if
  Apple revokes it or the local cache goes missing, provisioning issues a new one and
  LiveContainer is left holding a copy that no longer matches. Nothing reported that - it
  installed, launched, and only failed when it tried to sign. The same step now delivers
  the pairing file, for the same reason: a refresh reinstalls the app and takes its
  container with it.
- **Two sideloads started in the same frame install once.** Both the sideload and
  LiveContainer flows claimed their "running" flag only after the sign-in probe, so two
  calls could clear the guard before either set it. The button being disabled was doing all
  the work.
- **Copy progress for an app bundle actually moves.** Putting an app into LiveContainer
  emitted a frame per file - 844 of them for one app - and because a bundle's size sits in
  one or two files the percentage jumped from 0 to 100 with nothing in between. Now 29
  frames for the same app, with file counts alongside megabytes.

## [1.0.1] - 2026-07-27

Fixes made after 1.0.0 was published, released under a new version so an installed copy
is actually offered them. 1.0.0's own assets are left alone from here: a published
release's bytes should not change under the people downloading them, and re-releasing the
same number meant the updater had no way to notice there was anything to fetch.

### Fixed

- **Reaching the free-account app limit now reads as a sentence.** iOS allows three
  sideloaded apps per device and refuses the fourth; iPASide surfaced that as a raw
  `AppInstallError` with a Python `set` of tuples inside it. It now names the three apps
  occupying the slots, with the team that signed each, and says what to do. Verified on
  an iPhone 8 Plus.
- **The three-app limit is per device, not per Apple ID** - tested, because the widely
  repeated advice says otherwise. The apps iOS counts can belong to different developer
  teams, and signing in with a second Apple ID and retrying produced the identical
  refusal listing the same three apps. A second account gets you another ten App ID
  *registrations*, which is a different ceiling; it does not get you a fourth installed
  app. The docs said nothing about this while implying otherwise, and now say both.
- **An app built for the wrong kind of device is caught before signing.** A tvOS `.ipa`
  is indistinguishable from an iOS one from the outside - same zip, same
  `Payload/<App>.app` - so sent to an iPhone it installs and never launches. iPASide reads
  `CFBundleSupportedPlatforms` (falling back to `UIDeviceFamily`), compares it against the
  selected device's `DeviceClass`, and refuses only a genuine mismatch.
  `--allow-other-platform` overrides it.

### Added

- **Apple TV is no longer ruled out.** A tvOS `.ipa` going to an Apple TV is allowed
  through, because provisioning turned out not to be the obstacle: Apple registers an
  Apple TV and issues its profile from the same `ios/` endpoints iPASide already calls,
  which is why the `DTDK_Platform`/`subPlatform` hints on those calls are ignored - a
  profile is scoped by the UDIDs in it, not by a platform. Tested as far as is possible
  without the hardware, on a real 134 MB tvOS build: the platform is detected correctly,
  an App ID and profile are issued for it, and zsign signs it in 11 seconds with the
  Mach-O still declaring tvOS afterwards. Untested is the install itself, and one detail
  worth knowing - the profile came back listing `iOS, xrOS, visionOS` because this team
  has only an iPhone registered, so it should include tvOS once an Apple TV is. If you
  have one with a USB port, please report what happens.
- Install progress names the device it is uploading to rather than always saying
  "iPhone", which is both wrong for an Apple TV and less useful than the device's own
  name when two are attached.

### Changed

- The Home hero mark is drawn from artwork cut at the sizes the UI uses, rather than
  shrunk from the 512px master by the image decoder, whose scaler left visibly
  stair-stepped corners.

## [1.0.0] - 2026-07-26

First release. iPASide signs and installs `.ipa` files onto a physical iPhone or iPad
using a free Apple ID, on Windows, with no jailbreak and no paid developer account.
Verified end to end against an iPhone 8 Plus running iOS 16.7.15 over USB.

Everything runs locally. There is no iPASide server, no remote anisette provider and no
telemetry — your Apple ID talks to Apple directly from your own machine, over TLS
verified against Apple's own pinned root.

### Sideloading

- Pick or drop an `.ipa` and iPASide provisions, signs and installs it in one action,
  reporting each phase live: Provision → Sign → Install.
- Apple ID sign-in against Apple's GrandSlam service — modified SRP-6a (SHA-256,
  NG-2048, `s2k` password derivation) with two-step trusted-device 2FA. Your password is
  never passed on a command line and never written to disk.
- Device-provisioning (anisette) headers are generated **in-process and offline**, in
  pure Python. No Apple DLLs, and no third-party anisette server ever sees your session.
- TLS is verified against Apple's bundled `Apple Root CA` chain plus `certifi`.
  Verification is never disabled anywhere in the codebase.
- Full provisioning against Apple's developer services: issues a development
  certificate, registers the device, creates the App ID and downloads the provisioning
  profile. Free accounts are limited to one certificate, so a stale one is revoked
  first, and the App ID slots Apple allows per 7-day window are tracked for you
  (`slots`).
- Signing uses a purpose-built `zsign` (SHA-256 CodeDirectory, canonical DER
  entitlements), reproducibly compiled from source by `tools/zsign/build-zsign.sh`.
- Apps whose bundle id belongs to someone else — Instagram's `com.burbn.instagram`, say
  — are automatically given a team-scoped id, because Apple refuses to register an
  identifier you do not own.

### More than one Apple ID

- Sign in with several and keep them all. Home names the one in use and switches
  between them without asking for a password again — the session is already
  cached — and Settings lists them with their team, adds another, or signs one out
  without disturbing the rest. This matters because a free account may register
  only ten App IDs per 7-day window; a second Apple ID is how you keep going. It does
  not raise how many apps can be installed at once - iOS caps that at three per
  device across every free profile, whichever account signed them.
- **A refresh runs as the account that signed the app**, not whichever is selected.
  Re-signing an installed app with a different team's identity produces something
  iOS will not install over the existing copy, so the app simply stops opening —
  the opposite of what a refresh is for. Each sideload records its team, and each
  account records the team it provisions under, so the two can always be matched.
- When the account that signed an app is not signed in at all, iPASide says so by
  name and team rather than letting Apple answer with bare error 9401 ("An App ID
  with Identifier ... is not available"), which reads like a problem with the app
  instead of with which account is in use.
- Signing material is kept per account. Shared, a second Apple ID found the first
  one's private key, failed to match it against its own team's certificates, and
  revoked that team's only certificate to recover — breaking every app the other
  account had signed.
- Upgrading from a single-account build keeps you signed in: the old session is
  migrated on first read, and not left behind as a second copy to disagree with.

### Choosing where it goes, and how

- **Which device.** With more than one iPhone or iPad attached, pick the target from the
  sidebar; the Sideload screen names the device it is about to write to, directly above
  the button that does it. A single device is selected silently, and the choice is
  remembered between launches. The engine refuses to guess between two devices rather
  than picking one quietly.
- **Every screen follows that choice as you make it.** Home's status cards and the Apps
  list re-read when you pick a different phone, rather than describing whichever one was
  selected when the screen opened — which would put one device's details, transports and
  installed apps under another device's name, with an Uninstall button beside each.
- **Which connection.** Automatic, USB only, or Wi-Fi only. Automatic prefers the cable
  and falls back; the other two are honoured rather than treated as hints, so asking for
  USB fails with a clear message instead of quietly going over the air. Wi-Fi costs much
  more per round trip than it does per megabyte: reading a device's details took 132 ms
  over USB against 575 ms over Wi-Fi, while a complete 299 MB sideload took 95 s over USB
  against 108 s over Wi-Fi. Automatic reaches for the cable because the chatty parts of
  the job dominate, not the upload.

### Tweak injection

- Inject `.dylib` tweaks, or `.deb` packages directly: iPASide unpacks the `ar` archive
  and its `data.tar.{gz,xz,bz2,lzma,zst}` and pulls out every Mach-O dylib, labelled with
  its CPU architecture. Rootful, rootless and roothide layouts are all understood.
- Multiple tweaks per app, added by picker or by dropping them anywhere on the window,
  each row showing the dylib, its architecture and the `.deb` it came from.
- Optional weak linking, and injection into app extensions.

### Keeping apps alive

- Free-account provisioning profiles last 7 days. The **Library** tracks everything you
  have sideloaded with a live expiry countdown, and re-signs on demand per app or all at
  once — showing the same Provision → Sign → Install progress a first install does,
  because that is exactly what a refresh performs.
- An optional daily background refresh renews only what is due, through a Windows
  scheduled task. iPASide does not need to be open for it, a day the PC was off is
  caught up once it is back, and it is neither blocked by nor killed by running on
  battery. Verified by letting the Task Scheduler run it with the app closed: it
  launched with no window, re-signed and reinstalled a due app on the phone in 110
  seconds, and moved its expiry from one day left back to a full seven.

### Keeping the signed `.ipa`, if you want it

- Off by default. When enabled, the signed app is saved as `<original name>_Signed.ipa`
  in a folder you choose, so you can install or inspect it again without signing a
  second time. Settings reports how many are stored and how much space they take, and
  can delete them all after confirming.
- The signing workspace goes to the same folder, so pointing iPASide at a roomier disk
  moves all of the heavy I/O there rather than only the finished file.

### When Windows cannot reach your iPhone

- iPASide needs Apple Mobile Device Service for USB, and says so plainly when it is
  absent instead of implying the phone is unplugged. Three states, three different
  answers: nothing at all when it is running; **Start the service** when it is installed
  but stopped; **Install iTunes** when it is missing.
- Installing fetches Apple's current 64-bit iTunes installer, shows real download
  progress, and verifies it before running: the file must carry a valid Authenticode
  signature **and** be signed by Apple. Apple publishes no checksum, and a signature is
  the stronger claim anyway — a checksum only proves the bytes match a list you were
  handed, while a valid signature proves Apple produced them. Anything else is deleted
  and refused.

### Managing what is installed

- The **Apps** list shows everything on the device with its real home-screen icon, read
  from SpringBoard as a second pass so the list never waits on artwork.
- Uninstall from the app, with confirmation. Removing something from the Library
  uninstalls it from the device it was actually installed onto, which the registry
  records — not whichever device happens to be selected now.

### Advanced options

- Override the bundle id, display name and version; strip app extensions, the watch app
  or `UISupportedDevices`; enable file sharing.

### The app itself

- A chromeless Flutter desktop shell with seven screens — Home, Sideload, Library, Apps,
  Sign in, Diagnostics, Settings — in both light and dark themes, following the system
  theme with a manual override.
- Drop an `.ipa` anywhere on the window and it loads, switching to Sideload on its own;
  drop a `.deb` or `.dylib` and it joins the selected app's tweak list. Your selection
  survives moving between screens.
- Motion throughout — staggered entrances, hover lift, press feedback, an animated
  stepper — all respecting the OS "reduce motion" setting, and tuned so a screen settles
  in about a third of a second rather than assembling itself in front of you.
- **Diagnostics** reports the real state of your toolchain: Apple Mobile Device Service,
  the anisette provider, connected devices and the SDKs.
- Expected failures read as sentences. An unreachable device says which one and what to
  do about it, and an `.ipa` that has been moved or deleted since you chose it says so
  by name — which is the one a background refresh weeks later is most likely to hit.
  Only an actual bug produces a stack trace.

### Install progress you can actually read

- The install step streams the AFC upload byte by byte ("Uploading to iPhone · 120 /
  232 MB"), then `installd`'s own sub-steps as they happen — staging, extracting,
  inspecting, preflighting, verifying, creating the container, installing, sandboxing,
  finalising. Roughly 70 progress events per install, ending at 100%. iPASide drives the
  upload and the `installd` exchange itself, because the underlying library reports no
  upload progress and discards `installd`'s status.

### In-app updates

- iPASide compares its version against the latest GitHub release at startup — a version
  check only, nothing is downloaded uninvited. On request it downloads the installer and
  verifies its SHA-256 against the release's published `SHA256SUMS.txt` before offering
  to install it.
- Fail-closed throughout: a release with no checksums, or a download whose hash does not
  match the entry **for its filename**, is refused and discarded. Installing is always
  your click. A checksum published alongside the installer proves integrity, not
  authenticity, so an unattended install will only be defensible once releases are
  code-signed. Every release ships `SHA256SUMS.txt`.

### Installer

- A wizard in iPASide's own colours rather than the stock one: dark whatever the Windows
  theme, the brand mark on a panel, and a progress bar in the app's accent gradient. One
  screen carries the single real choice, then it installs.
- Upgrades are transactional. The previous install is renamed aside — a metadata-only
  move on the same volume, so milliseconds rather than copying hundreds of MB — and the
  upgrade commits only once the new engine *answers*: `ipaside_engine version` eagerly
  imports pymobiledevice3, unicorn's native library, cryptography and Pillow, so a zero
  exit proves the payload runs rather than merely arrived. Anything else restores what
  was there before, including a setup cancelled mid-copy. Every step is recorded in
  `%LOCALAPPDATA%\iPASide\install.log`.
- Uninstalling removes the program but leaves your signing material and settings alone.

### Performance

- Cold start is a few hundred milliseconds. The engine is a resident process
  (newline-delimited JSON over stdio) that imports once and serves many commands rather
  than paying Python startup per command, and it is prewarmed while the window is coming
  up.
- The engine is adopted into a Windows Job Object, so it is reaped even if iPASide is
  force-killed, and child processes are terminated as a tree so nothing strands `zsign`
  or device helpers.
- iPASide runs the engine it shipped, isolated from the environment, so a `PYTHONPATH`
  set elsewhere on the machine cannot substitute a different one.
- Shipped bytecode is precompiled, so a fresh install does not spend its first launch
  compiling Python.

### The engine on its own

- Everything the UI does is available as a CLI: `doctor`, `devices`, `device-info`,
  `developer-mode`, `apps`, `app-icons`, `install`, `uninstall`, `anisette`,
  `apple-support`, `login`, `teams`, `provision`, `sign`, `sideload`, `inspect`,
  `prepare`, `resolve-tweak`, `installs`, `refresh`, `signed`, `forget`, `slots`,
  `delete-app-id` and `version` — plus `serve`, the resident mode the app drives.
  `--json` works on all of them, and output is UTF-8 so non-ASCII app names survive
  Windows. Device commands take `--udid` and `--connection usb|wifi|auto`; `login`
  takes `--accounts`, `--use <email>` and `--logout [--email <email>]`.

### Quality

- A pytest suite over the engine and a Flutter suite over the shell, both run in CI
  alongside a full installer build on every push. Releases are built locally, verified
  against a real device, and published by hand — CI never uploads to a release, because
  there is no iPhone on a build runner.

### Known limitations

- **The installer is not code-signed**, so Windows SmartScreen will warn on first run.
  Verify the download against `SHA256SUMS.txt` if you want certainty. A signing
  certificate is the intended fix.
- **Signed apps expire after 7 days** and need re-signing. That is Apple's limit on free
  accounts, not ours — the Library and background refresh exist to make it painless.
- **Only three sideloaded apps can be installed at once**, per device. iOS enforces
  this itself, at install time, counting every app signed by any free Apple ID - so a
  second account does not add slots. Confirmed against an iPhone 8 Plus: the fourth
  install is refused with `ApplicationVerificationFailed`, and the three apps it
  named belonged to two different teams. Only a paid account lifts it.
- **App extensions are stripped**, so widgets, share sheets, keyboards and watch apps
  will not work. Free accounts cannot provision them.
- **App Store `.ipa` files are FairPlay-encrypted** and cannot be re-signed. iPASide
  detects this while inspecting and tells you rather than failing obscurely.
- **An app built for the wrong device is caught before signing.** A tvOS `.ipa` is
  indistinguishable from an iOS one from the outside - same zip, same
  `Payload/<App>.app` - so sent to an iPhone it installs and never launches. iPASide
  reads `CFBundleSupportedPlatforms` (falling back to `UIDeviceFamily`), compares it
  against the selected device's lockdown `DeviceClass`, and refuses only a genuine
  mismatch. `--allow-other-platform` overrides it.
- **Apple TV is not ruled out, only untested.** Provisioning is not the obstacle it
  appears to be: Apple registers an Apple TV and issues its profile through the same
  `ios/` endpoints iPASide already calls, which is why `DTDK_Platform`/`subPlatform` on
  those calls are ignored - a profile is scoped by the UDIDs in it, not by a platform.
  A tvOS `.ipa` going to an Apple TV is therefore allowed through. What is untested is
  reaching the device: a model with a USB port should pair over usbmux like any other,
  while a portless Apple TV needs network pairing over
  `_remotepairing-manual-pairing._tcp`, which is not implemented.
- **Tested with a free Apple ID, on one phone.** A complete sideload has been verified
  over both USB and Wi-Fi. Paid accounts should work and avoid the limits above, and two
  phones through the device picker is covered by tests rather than by hardware, but a
  free account and a single device is what has actually been exercised.
- **Wi-Fi needs Wi-Fi sync enabled** for the device, which is what makes Windows advertise
  it over the network at all. If iPASide reports the phone as USB-only while it is plainly
  on the same network, restarting Bonjour Service and Apple Mobile Device Service is what
  makes it appear — Apple's service discovers devices at startup and does not always pick
  up a change made after it.
- **Windows only** at present. The shell was chosen with a macOS port in mind; the
  deferred work is written down in [docs/macos-port.md](docs/macos-port.md).
