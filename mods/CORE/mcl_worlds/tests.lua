local t = vl_unittests

local overworld_min = mcl_vars.mg_overworld_min

t.test("coordinates below the Overworld are void", function()
	local layer, dimension, dimension_id = mcl_worlds.y_to_layer(overworld_min - 1)
	t.assert_equal(layer, nil)
	t.assert_equal(dimension, "void")
	t.assert_equal(dimension_id, 3)
end)

t.test("Overworld coordinates retain their layer mapping", function()
	local layer, dimension, dimension_id = mcl_worlds.y_to_layer(overworld_min + 12)
	t.assert_equal(layer, 12)
	t.assert_equal(dimension, "overworld")
	t.assert_equal(dimension_id, 0)
end)

t.test("removed dimensions have no layer mapping", function()
	t.assert_equal(mcl_worlds.layer_to_y(0, "nether"), nil)
	t.assert_equal(mcl_worlds.layer_to_y(0, "end"), nil)
end)

t.test("void danger begins below the Overworld safety margin", function()
	local in_void, deadly = mcl_worlds.is_in_void({ y = overworld_min - 1 })
	t.assert_equal(in_void, true)
	t.assert_equal(deadly, false)

	in_void, deadly = mcl_worlds.is_in_void({ y = overworld_min - 65 })
	t.assert_equal(in_void, true)
	t.assert_equal(deadly, true)
end)
