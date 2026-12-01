# Oak & Iron standalone launcher

Development preview; not a released binary. GPL-3.0-or-later. The Luanti engine remains independently licensed and replaceable; VoxeLibre's original licenses and credits remain in the game folder.

## Player experience

Extract the entire distribution to a writable directory. On Windows run OakAndIron.exe; on Linux extract the tar.gz and run ./OakAndIron. No separate Luanti or Python installation is needed. Linux still requires compatible system graphics/audio libraries. Start a local world or enter a multiplayer address, UDP port, player name and optional password. The launcher starts the engine directly, skipping its main menu. The engine's in-game UI and some inherited art/branding remain unchanged. Exit normally to return to the launcher.

## Build a release

Build on each target OS (64-bit Windows and x86-64 Linux initially). Use Python 3.10 or later with working Tkinter, Git, and a virtual environment. Install PyInstaller 6.16.0 in the environment. On Linux install the distribution's python3-tk and native build/runtime dependencies if needed.

1. Clone this repository, checkout the desired commit and ensure tracked changes are clean.
2. Choose and record an exact Luanti release compatible with the game. Use the same engine release for both platforms. Check the engine version against the inherited game requirements and run the smoke tests below. Do not use an unpinned latest binary.
3. On Windows, extract the official portable Windows ZIP for the chosen release. On Linux, build Luanti at that exact tag with the dependencies and instructions in the corresponding upstream source (https://github.com/luanti-org/luanti); set CMake RUN_IN_PLACE=TRUE and BUILD_CLIENT=TRUE. Stage the compiled run-in-place distribution with its bin, builtin, client resources, textures, fonts, locale files and required libraries/licenses. Do not supply a system-installed executable alone. Use a pristine, writable engine folder; the packager rejects several common user-data locations and checks game discovery.
4. Obtain the exact corresponding engine source archive including any patches and required third-party sources. Retain the engine's license notices. For public releases also document the actual build configuration, toolchain, dependency versions and source/license obligations for bundled libraries, Python, Tcl/Tk and PyInstaller. Do not publish until these have been verified.
5. Run from the game repository root:

```sh
python -m pip install PyInstaller==6.16.0
python -m unittest discover -s launcher -p 'test_*.py'
python launcher/package.py --engine /path/to/portable-engine --engine-source /path/to/exact-source.tar.gz --engine-version EXACT_VERSION --out /path/to/dist/OakAndIron
```

On Windows use the same command with Windows paths and the exact engine source archive. On Linux the output is a tar.gz (preserving execute permissions); on Windows it is a ZIP. The script refuses an existing output, checks that the engine discovers oak_and_iron, freezes the Python launcher, includes source archives and writes build-info.json. It prints the archive SHA-256. Source archive correspondence and dependency redistribution obligations are release-maintainer responsibilities, not automatically verified by this script.

## Dedicated server

From the extracted distribution, Linux (Windows: use engine/bin/luanti.exe instead):

```sh
./engine/bin/luanti --server --gameid oak_and_iron --world "$PWD/engine/worlds/MyServer" --config "$PWD/engine/minetest.conf" --port 30000
```

For Windows PowerShell, use:

```powershell
.\engine\bin\luanti.exe --server --gameid oak_and_iron --world "$PWD\engine\worlds\MyServer" --config "$PWD\engine\minetest.conf" --port 30000 --console
```

Use a separate server installation from your client and stop it gracefully before backing up or updating. Set appropriate bind address, authentication, privileges and server announcement settings before exposing the server; use a firewall and only forward UDP 30000 intentionally. Clients connect via the launcher using the server's address. Hosting is command-line only in this first version.

## Saves, security and updates

The portable distribution stores worlds in engine/worlds, engine settings in engine/minetest.conf and launcher preferences in launcher-settings.json. Passwords are never saved in launcher preferences; an optional password is passed using Luanti's password-file option through a temporary file and removed when the child exits normally. A crash may leave that file behind; local system access is assumed trusted. Do not use a shared or untrusted installation. The launcher does not send credentials to any external service, download code, or auto-update.

Use a new directory for each version. Stop all game/server processes, back up the old package and worlds, then copy worlds and reviewed settings into the new package; test with a copy first. Never run the same world in two processes. Existing VoxeLibre worlds with another game ID are intentionally rejected by the launcher; migration needs separate validation. Do not change world.mt blindly. Automatic migration, updates, server browser and installers are not included in this first version.

## Release smoke tests (both platforms)

- Clean machine without Luanti/Python: launch package, create world, exit, reopen and verify world persistence.
- Join a compatible test server with and without password; test wrong password and unreachable server.
- Start dedicated server, connect, stop gracefully and verify persistence.
- Verify game discovery and that the default engine menu is bypassed; check engine errors and in-game exit.
- Confirm no passwords appear in settings or process arguments; inspect logs and temporary-file cleanup.
- Test spaces in package paths, Linux executable permissions, package relocation, and an update using backed-up worlds.
- Verify source archives, credits, required dependency licenses, checksums and platform compatibility before distribution.

No public binary should be marked tested until these checks pass.
