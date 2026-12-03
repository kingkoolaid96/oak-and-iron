# mcl_worlds

This mod provides utility functions for positions and the remaining Overworld layer. The Nether and End layers are no longer active dimensions; coordinates below the Overworld are treated as void.

## `mcl_worlds.is_in_void(pos)`

Returns whether a position is void and whether that void is deadly:

- `true, true`: deep void (deadly)
- `true, false`: non-deadly void safety margin
- `false, false`: not void

`pos` is a position.

## `mcl_worlds.y_to_layer(y)`

Returns the Minecraft-style layer and dimension for a Luanti Y coordinate:

- Within the Overworld: `layer, "overworld", 0`
- Below the Overworld: `nil, "void", 3`

`y` is an integer coordinate.

## `mcl_worlds.pos_to_dimension(pos)`

Returns the dimension and numeric dimension ID for a position. The only active dimension is `"overworld"`; coordinates below it return `"void"`.

`pos` is a position.

## `mcl_worlds.layer_to_y(layer, mc_dimension)`

Converts an Overworld layer to a Luanti Y coordinate. `mc_dimension` may be omitted or set to `"overworld"`; other values return `nil`.

- `layer`: integer layer
- `mc_dimension`: optional dimension name

## `mcl_worlds.has_weather(pos)`

Returns whether weather can occur at `pos`. Weather remains limited to the Overworld and its non-deadly void safety margin.

## `mcl_worlds.has_dust(pos)`

Retained for compatibility. Always returns `false`; Nether dust is disabled.

## `mcl_worlds.compass_works(pos)` and `mcl_worlds.clock_works(pos)`

Return whether compasses or clocks work at `pos`. Both use the same behavior: they work in the Overworld and non-deadly void safety margin.

## `mcl_worlds.register_on_dimension_change(function(player, dimension, last_dimension))`

Registers a callback invoked when a player changes between the active Overworld and void classifications. The void is treated as a dimension for compatibility.

- `player`: player who changed position
- `dimension`: new classification (`"overworld"` or `"void"`)
- `last_dimension`: previous classification

## `mcl_worlds.registered_on_dimension_change`

Table containing the callbacks registered with `mcl_worlds.register_on_dimension_change()`.

## `mcl_worlds.dimension_change(player, dimension)`

Notifies registered callbacks of a player's dimension-classification change.

- `player`: player who changed position
- `dimension`: new classification (`"overworld"` or `"void"`)
