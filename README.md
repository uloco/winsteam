# WinSteam

Runs Windows Steam on a Mac, so you can play Steam games that have no macOS
version. `setup-winsteam.sh` builds a [Sikarugir](https://github.com/Sikarugir-App/Sikarugir)
wrapper app (Wine packaged as a normal Mac app) with Windows Steam installed
inside it.

## Requirements

- macOS 14.6 or later
- About 3 GB of free disk space, plus space for your games
- An internet connection

On Apple Silicon the script installs Rosetta 2 if it is missing. macOS may ask
for your password for that.

## Setup

```sh
git clone https://github.com/uloco/winsteam.git
cd winsteam
./setup-winsteam.sh
```

This takes a few minutes. When it finishes it opens
`~/Applications/Sikarugir/WinSteam.app`.

## Playing

1. Open `WinSteam.app`. The first start updates Steam, so the sign-in window
   can take a minute or two to appear.
2. Sign in, install your game from the library, and press Play.

Open `WinSteam.app` again whenever you want to play. It is separate from the
Mac version of Steam, which you can keep installed.

## Good to know

- **"App Update Required" notification:** macOS warns that the app will not
  open in macOS 28. That is because it depends on Rosetta 2, which Apple is
  removing. It can be ignored on macOS 27 and earlier.
- **Not every game works.** Games with kernel-level anti-cheat generally do
  not run under Wine.
- **Black screen or crash on launch:** try another renderer. Right-click
  `WinSteam.app`, choose Show Package Contents, open `Contents/Configure.app`,
  and toggle D3DMetal or DXVK.

## Options

Set these as environment variables before the command, for example
`APP_NAME=MySteam ./setup-winsteam.sh`.

| Variable    | Default                                  | Purpose                                 |
| ----------- | ---------------------------------------- | --------------------------------------- |
| `APP_NAME`  | `WinSteam`                               | Name of the app                         |
| `DEST_DIR`  | `~/Applications/Sikarugir`               | Where the app is created                |
| `CACHE_DIR` | `~/Library/Application Support/Sikarugir`| Where downloads are kept                |
| `ENGINE`    | `WS12WineSikarugir11.0_1`                | Wine engine version                     |
| `TEMPLATE`  | `Template-1.0.29`                        | Wrapper template version                |
| `NO_LAUNCH` | unset                                    | Set to `1` to not open the app when done|

## Uninstall

Delete `~/Applications/Sikarugir/WinSteam.app` (this also deletes the games
installed in it) and `~/Library/Application Support/Sikarugir`.
