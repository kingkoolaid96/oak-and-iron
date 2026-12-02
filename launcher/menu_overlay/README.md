# Oak & Iron menu overlay

The Lua files in `mainmenu/`, `common/settings/`, and `fstk/tabview.lua` are derived from Luanti 5.18.0's
`builtin` menu and settings code. Original copyright and LGPL-2.1-or-later SPDX
notices are retained in derived files. The corresponding unmodified Luanti source
archive is supplied in the package's `sources/` directory; the modified menu
source is included in `oak-and-iron-source.zip`. Build only with the matching
5.18.0 engine. Files are copied over the staged engine's `builtin/` directory;
the engine input is not modified.

The overlay restricts game discovery to Oak & Iron, hides game selection and
game content, and retains Luanti's world, mod, texture-pack, and settings
interfaces. It is not a security boundary against manually edited packages or
settings.
