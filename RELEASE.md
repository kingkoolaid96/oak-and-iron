# Oak & Iron release process

## Prepare

1. Create a release branch from current `master`. Ensure the intended changes are reviewed and tested with a pinned compatible Luanti version.
2. Update the public `version` in `game.conf` using Oak & Iron's own version series, beginning with 0.0.1. Do not change `mapgen_version` merely because the public version changes. Map-generator compatibility changes require a separate reviewed migration and tests.
3. Update `CREDITS.md` while preserving upstream attribution. Run `lua tools/generate_ingame_credits.lua` from the project root and review the generated changes.
4. Add Oak & Iron release notes in `releasenotes/` (for example `0_0_1-a-new-beginning.md`). Add the corresponding announcement in `mods/HUD/vl_announcements/oak_and_iron.lua`; retain the stable internal announcement provider ID and register the newest announcement first.
5. Run the relevant regression tests, including [rebrand validation](docs/REBRAND_VALIDATION.md). Verify license and source obligations for the game and all bundled components.
6. Review and merge via pull request after tests pass. Tag the approved commit (for example `0.0.1`) and publish only verified artifacts and their checksums, source archives and notices through the Oak & Iron repository.

## Experimental builds and release evidence

Unsupported experimental snapshots may be tagged directly from the development branch, with the exact commit, platform, digest and explicit limitations. Never move a published tag or silently replace its assets. A new build gets a new commit-specific tag. Follow [release evidence](docs/RELEASE_EVIDENCE.md) and the [launcher acceptance checklist](launcher/README.md); run CI on the exact source revision and preserve raw logs. A green source CI result is not proof that a portable binary works. Normal versioned releases still require the reviewed master merge above.

## Hotfixes

Start from the latest suitable release or master commit, apply only the necessary fix, increment the public patch version, and repeat the same review, regression, and packaging checks. Preserve map-generator compatibility unless the fix explicitly requires a tested change.

Upstream historical versions and release notes are not Oak & Iron releases. Do not publish to upstream channels or package listings.
