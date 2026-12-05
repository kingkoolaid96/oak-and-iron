# Oak & Iron

Oak & Iron is an independent, open-source medieval fantasy sandbox RPG project built on [Luanti](https://www.luanti.org/) and derived from [VoxeLibre](https://github.com/VoxeLibre/VoxeLibre).

Oak & Iron is a one-person development project with heavy AI assistance.

## Vision

The goal is a persistent, self-hosted sandbox world where players develop skills through use, master professions, build settlements, explore, trade, and adventure independently or with friends.

- Use-based character skill progression
- Meaningful crafting and professional specialization
- Open-ended medieval fantasy gameplay
- Persistent multiplayer and independent self-hosting
- Integrated, modular Lua gameplay systems

## Development status

Early development. Oak & Iron starts with the existing VoxeLibre game and will evolve incrementally. The features above describe the project's intended direction, not completed additions. Persistent skill progression is the first planned major gameplay feature.

## Download and play

[Experimental Linux x86-64 builds](https://github.com/kingkoolaid96/oak-and-iron/releases) are available for testing. These are unsupported pre-alpha previews, not stable releases. Download the matching archive and SHA-256 file from the same release, then verify and extract them in a writable directory:

```sh
sha256sum -c oak-and-iron-*-linux.tar.gz.sha256
tar -xzf oak-and-iron-*-linux.tar.gz
```

Open the extracted folder and run `./OakAndIron`. Keep the entire extracted distribution together. No separate Luanti or Python installation is required, but compatible Linux graphics/audio libraries are needed. Back up worlds before upgrading; existing VoxeLibre/MineClone worlds are not supported. Windows packages are not yet validated. Read the specific release notes for test coverage and limitations.

## Getting started

For source installation, the game retains and adapts reusable VoxeLibre systems on Luanti. See the [clean-start policy](docs/clean-start-policy.md) for the distinction between engine support and unsupported upstream save migration. See the [getting started guide](GETTING_STARTED.md) and [gameplay guide](HOW_TO_PLAY.md).

## Permanent free-software commitment

Oak & Iron will remain public and 100% free/libre and open-source, including code, artwork, textures, models, music, audio, and distributed dependencies. Everyone may use, study, modify, share, fork, self-host, and commercially redistribute the project under the applicable free licenses. We preserve upstream credits, copyright notices and license terms; no proprietary component is required to play or host the game.

New contributions must have a documented free license and provenance. See [CONTRIBUTING.md](CONTRIBUTING.md) and [LEGAL.md](LEGAL.md).

## Acknowledgments

Oak & Iron is made possible by the work of the VoxeLibre development team, the original MineClone contributors, the Luanti community, and the many developers, artists, translators, and other contributors behind these projects.

- [VoxeLibre](https://github.com/VoxeLibre/VoxeLibre) — the original game foundation
- [Luanti](https://github.com/luanti-org/luanti) — the open-source game engine
- [Inherited contributor credits](CREDITS.md)
- [Inherited legal information and asset attributions](LEGAL.md)

Oak & Iron is independently maintained and is not affiliated with or endorsed by the upstream projects. Their original copyright notices, licenses, and contributor credits remain applicable.

## License

The game's source code, including new Oak & Iron source contributions, is licensed under the GNU General Public License, version 3 or later (GPL-3.0-or-later), subject to applicable component licenses. Inherited media assets retain their respective licenses and attribution requirements.

See [LICENSE.txt](LICENSE.txt), [LEGAL.md](LEGAL.md), and individual component licensing notices for details.

## Modification notice

Oak & Iron is a modified derivative of VoxeLibre. Initial project documentation dated November 30, 2026. Further modifications and their dates are recorded in the repository history.
