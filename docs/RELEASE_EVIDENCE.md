# Release evidence and provenance

Record results for the **exact** packaged commit. An unrun or skipped required check is not a pass. Do not change published tags or silently replace their assets.

## Build provenance

For a public package, prepare a JSON file for `launcher/package.py --release --provenance /path/to/provenance.json`. Required fields:

- `engine_source_revision`: exact upstream commit plus any patch revisions.
- `engine_build_configuration`: actual CMake flags and relevant configuration; attach complete logs/configuration to release evidence.
- `toolchain`: actual compiler, linker, CMake and relevant build tool versions.
- `build_environment`: OS/distribution/version, architecture, libc or Windows runtime, and build environment identifier.
- `dependencies`: array of objects with `name`, `version`, `license`, `source`, and `notice` strings. Record the exact corresponding source location and the path to the included notice. Include Luanti, SDL compatibility libraries, Python/PyInstaller (including bootloader), Tcl/Tk if bundled, and every other redistributed runtime and library, including transitive dependencies. Identify which dependencies are only supplied by the host OS in a separate note.

Example shape (placeholder values are NOT evidence):

```json
{
  "engine_source_revision": "actual commit and patches",
  "engine_build_configuration": "actual CMake flags",
  "toolchain": "actual compiler/linker/CMake versions",
  "build_environment": "actual OS, libc, architecture",
  "dependencies": [
    {"name": "component", "version": "actual version", "license": "actual SPDX expression",
     "source": "exact corresponding source", "notice": "path in distribution"}
  ]
}
```

Verify the manifest against the actual archive, dynamic dependencies, bundled files, source archives and license notices before publishing. The packager records hashes and basic environment information, but does not establish legal compliance or reproducibility. Never put secrets, local credentials, or private paths in public build evidence. Preserve upstream notices and use free components only.

## Acceptance record

| Check | Required evidence |
| --- | --- |
| Source CI | Exact commit, logs, test counts and skip/failure counts |
| Archive integrity | Download published bytes, verify SHA-256, inspect archive for unexpected files, verify embedded source and binary hashes |
| Clean Linux machine | OS/version and dependency list; launch from a path with spaces, create and enter fresh world, exit through UI, reopen and verify state |
| Multiplayer | Add/edit/delete saved server across launcher restarts; valid/invalid password and unreachable host; check credential handling |
| Dedicated server | Real player joins, changes world and inventory, exits, server stops gracefully, restart and confirm both world and player data |
| UI | Inspect Content/Settings/About, world selection, errors, normal exit |
| Update | Backup an Oak & Iron world and test upgrade on a copy; upstream saves are unsupported |
| License and sources | Actual dependency inventory, corresponding sources, notices and reviewer sign-off |
| Windows | Separate native build and acceptance evidence before offering Windows binaries |

Record exact commands, date, OS/engine/version, pass/fail/skip and log locations. Retain logs of first failures, not just successful retries. Experimental builds must clearly disclose unfinished checks; versioned alpha/stable releases must meet their applicable release gate. CI is source verification, not packaged GUI or clean-machine certification.

## Static-analysis debt

Record LuaLS version, definition revision and diagnostic counts by code and file. Compare equivalent runs with the same definitions. Investigate newly introduced warnings and prioritize actual undefined globals, invalid calls and type errors. Do not disable whole warning categories or claim zero warnings merely to make CI green.
