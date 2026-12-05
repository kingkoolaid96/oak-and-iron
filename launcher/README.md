# Oak & Iron standalone launcher

Experimental standalone distributions are available on [GitHub Releases](https://github.com/kingkoolaid96/oak-and-iron/releases). They are unsupported previews, not stable releases. GPL-3.0-or-later. The Luanti engine remains independently licensed and replaceable; VoxeLibre's original licenses and credits remain in the game folder.

## Player experience

Extract the entire distribution to a writable directory. On Linux verify the matching SHA-256 file with `sha256sum -c <checksum-file>`, extract the tar.gz, then run `./OakAndIron` inside the extracted folder. On Windows run OakAndIron.exe when a validated Windows package becomes available. No separate Luanti or Python installation is needed. Linux still requires compatible system graphics/audio libraries. The launcher uses Oak & Iron's adapted Luanti menu: create and select worlds, host or join a server, manage mods and texture packs, and adjust settings. Oak & Iron is the fixed game; the menu does not offer other games. In multiplayer, connect directly or add, edit, remove and join your saved server entries. Servers in that list are user-designated, not automatically verified as Oak & Iron.

## Build a release

Build on each target OS (64-bit Windows and x86-64 Linux initially). Use a Python interpreter supported by the pinned PyInstaller release, Git, and a virtual environment. Python 3.14.9 was used successfully for earlier launcher tests; do not use Python 3.15 for packaging unless the pinned PyInstaller release supports it. Tkinter is optional for the native launcher and its non-GUI tests; install it if testing the legacy UI or GUI error dialog. Install PyInstaller 6.16.0 in the environment. On Linux install the distribution's python3-tk and native build/runtime dependencies if needed.

1. Clone this repository, checkout the desired commit and ensure tracked changes are clean.
2. Use the Luanti 5.18.0 engine release for this launcher menu overlay. The adapted menu files are based on that version's built-in Lua APIs. Check the engine version against the inherited game requirements and run the smoke tests below. Do not use an unpinned latest binary.
3. On Windows, extract the official portable Windows ZIP for the chosen release. On Linux, build Luanti at that exact tag with the dependencies and instructions in the corresponding upstream source (https://github.com/luanti-org/luanti); set CMake RUN_IN_PLACE=TRUE and BUILD_CLIENT=TRUE. Stage the compiled run-in-place distribution with its bin, builtin, client resources, textures, fonts, locale files and required libraries/licenses. Do not supply a system-installed executable alone. Use a pristine, writable engine folder; the packager rejects several common user-data locations and checks game discovery.
4. Obtain the exact corresponding engine source archive including any patches and required third-party sources. Retain the engine's license notices. For public releases also document the actual build configuration, toolchain, dependency versions and source/license obligations for bundled libraries, Python, Tcl/Tk and PyInstaller. Do not publish until these have been verified.
5. Complete the [release evidence and provenance checklist](https://github.com/kingkoolaid96/oak-and-iron/blob/work/remove-high-fantasy-dimensions/docs/RELEASE_EVIDENCE.md) in the source checkout, prepare the reviewed provenance JSON, and run from the game repository root:

```sh
python -m pip install PyInstaller==6.16.0
python -m unittest discover -s launcher -p 'test_*.py'
python launcher/package.py --engine /path/to/portable-engine --engine-source /path/to/exact-source.tar.gz --engine-version 5.18.0 --release --provenance /path/to/provenance.json --out /path/to/dist/OakAndIron
```

On Windows use the same command with Windows paths and the exact engine source archive. On Linux the output is a tar.gz (preserving execute permissions); on Windows it is a ZIP. The script refuses an existing output, checks that the engine discovers oak_and_iron, freezes the Python launcher, includes source archives and writes build-info.json. It prints the archive SHA-256. Use `--additional-source` for each required additional source archive. The public-build flag validates the presence of provenance fields, not their truth or licensing compliance. Source archive correspondence and dependency redistribution obligations remain release-maintainer responsibilities. Local-only builds may omit `--release` and provenance; never publish those as reviewed public artifacts.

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

The portable distribution stores worlds in engine/worlds and engine settings in engine/minetest.conf. The native Luanti menu manages its own connection details and settings; review those files before sharing a package. The native Content tab can access online content and install it when requested; the standalone wrapper itself does not auto-update.

Use a new directory for each version. Stop all game/server processes, back up the old package and worlds, then copy worlds and reviewed settings into the new package; test with a copy first. Never run the same world in two processes. Worlds made for another game need separate compatibility validation; do not change world.mt blindly. The wrapper does not automatically migrate or update installations.

## Release smoke tests (both platforms)

- Run full launcher unittest discovery with a supported Python interpreter and LuaJIT (or a compatible Lua interpreter); record passes, skips and errors separately. No import errors or skipped required release tests are acceptable.
- Clean machine without Luanti/Python: launch package, create a new world using the native GUI, enter it without any manual server initialization, exit normally, reopen and verify world persistence. Preserve the original logs if the first attempt fails; a recovered world does not satisfy this test.
- Add a saved server, restart the launcher, edit the saved server, restart again, remove it, and restart once more. Verify the endpoint and absence of stored passwords. Inspect the actual Content and Settings tabs, not only the Lua harness.
- Compare any engine builtin SHA mismatch warnings against the upstream and Oak & Iron overlay hashes in build-info.json. Verify the packaged files still match the recorded Oak & Iron SHA-256 values. Investigate warnings outside the intended overlay list; do not globally disable integrity warnings.
- Join a compatible test server with and without password; test wrong password and unreachable server.
- Start dedicated server, connect, stop gracefully and verify persistence.
- Verify game discovery and that the native engine menu opens with Oak & Iron available; check engine errors and in-game exit.
- Review native Luanti credential handling and settings before distribution.
- Test spaces in package paths, Linux executable permissions, package relocation, and an update using backed-up worlds.
- Verify source archives, credits, required dependency licenses, checksums and platform compatibility before distribution.

No public binary should be marked tested until these checks pass.
