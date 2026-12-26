# Contributing to Clack

Clack is a Swift app with no dependencies and no Xcode project. You need the Command Line Tools and macOS 14 or newer.

## Commands

| Command | Result |
|---|---|
| `bash build.sh` | Tests, builds, installs to `~/Applications`, and opens Clack |
| `bash build.sh --dmg` | Makes `dist/Clack-<version>.dmg` |
| `bash test.sh` | Tests the history and shortcut logic |
| `bash test.sh --panel` | Also drives the real panel, which flashes on screen |

## Where things are

| Path | Contents |
|---|---|
| `Sources/Core` | History, list order, and hold-and-tap logic. No interface code. |
| `Sources/App` | Menu bar icon, panel, sounds, shortcut, and pasting |
| `Tests` | Core tests and panel tests |
| `Resources` | Sounds, icon, and `Info.plist` |
| `tools/make_assets.py` | Generates the sounds and the icon. Needs `numpy` and `Pillow`. |

## Design rules

- Picking and pasting is one motion. No effect may delay a paste.
- The last 10 copies matter most, so they come first in the list.
- Clack never asks people to name, tag, or sort anything.
- No network access and no dependencies.
- Text only. History is a plain JSON file that only your user account can read.
- Do not use `@State`. It can fail to compile with the Command Line Tools alone. Use an `ObservableObject`.

## Keep the paste permission between builds

macOS ties the Accessibility permission to the app's signature. Without a certificate, each build looks like a new app.

Run this once:

```
bash tools/make_signing_cert.sh
```

It adds "Clack Local Signing" to your login keychain, and `build.sh` uses it.
macOS asks before each use: click **Allow**.
Do not click **Always Allow**. Any program could then sign itself as Clack and get its permission.

To undo this, delete it in Keychain Access.

## Make a release

1. Change `CFBundleShortVersionString` in `Resources/Info.plist`, and add 1 to `CFBundleVersion`.
2. Run `bash test.sh --panel`.
3. Run `bash build.sh --dmg`.
4. Create a GitHub release and attach the file from `dist`.

Build every release on the same Mac. People then keep their paste permission when they update.
