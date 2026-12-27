# macOS Support Architecture (Shipped in 1.3.0)

iPASide ships natively for **macOS Apple Silicon (`arm64`)** and **macOS Intel (`x86_64`)** alongside Windows 10/11, sharing the exact same Python engine and Flutter UI codebase.

## Platform implementations

| Capability | Windows | macOS |
|---|---|---|
| Per-user data directory | `%LOCALAPPDATA%\iPASide` | `~/Library/Application Support/iPASide` |
| Bundled Python engine | `engine/python/python.exe` | `Contents/Resources/engine/python/bin/python3` |
| Native file & folder dialogs | COM `IFileOpenDialog` / `IFileSaveDialog` (`windows_file_dialog.dart`) | Native macOS panels (`macos_file_dialog.dart`) |
| Background auto-refresh | Scheduled Task via `schtasks.exe` | Per-user `launchd` LaunchAgent (`~/Library/LaunchAgents/com.ipaside.autorefresh.plist`) |
| Window chrome | Custom chromeless title bar + Windows caption buttons | Native macOS traffic lights (72px left clearance) + native menu bar |
| USB / Wi-Fi device stack | Apple Mobile Device Service + Bonjour | Built-in `usbmuxd` (`/var/run/usbmuxd`) + `mDNSResponder` |
| Pairing record lookup | `C:\ProgramData\Apple\Lockdown` | `usbmuxd` IPC `get_pair_record` (avoids `/var/db/lockdown` SIP) |
| Code signing engine | Built-in pure-Python Mach-O signer (`ipaside_engine.signer`) | Same built-in pure-Python signer (no external `zsign` binary needed) |
| Self-updater | `.exe` installer + `SHA256SUMS.txt` | Architecture-matched `.dmg` (`arm64` / `x86_64`) + `SHA256SUMS.txt` |
| Rendering | Flutter desktop | Flutter Metal / Impeller at native display refresh rate (`NSHighResolutionCapable`, `NSSupportsAutomaticGraphicsSwitching`) |

## Packaging & CI

`packaging/build-macos-dmg.sh` builds a completely self-contained `.app` and `.dmg` for either `arm64` or `x86_64`:

1. Downloads a relocatable `astral-sh/python-build-standalone` CPython 3.12 runtime for the target architecture.
2. Installs `ipaside_engine` dependencies with `--prefer-binary --only-binary cryptography` so no Homebrew OpenSSL dylibs ever leak into the bundle.
3. Builds `flutter build macos --release` and embeds `engine/` into `iPASide.app/Contents/Resources/engine/`.
4. Enforces an `otool -L` / `otool -D` self-containment gate verifying zero external `/opt/homebrew` or `/usr/local` dylib references.
5. Signs all nested binaries and frameworks inside-out, then signs `iPASide.app` with `Release.entitlements`, verifies with `codesign --verify --deep --strict --verbose=2`, and packages a compressed `UDZO` `.dmg`.

`.github/workflows/build-macos.yml` runs engine tests, `flutter analyze --fatal-infos`, `flutter test`, and builds both `arm64` (`macos-15`) and `x86_64` (`macos-15-intel`) `.dmg` artifacts on every push and release tag.
