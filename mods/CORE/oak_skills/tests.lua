-- SPDX-License-Identifier: GPL-3.0-or-later
return function(new_registry)
	local function fixture(data)
		local api = new_registry()
		api.register_skill("mining", { label = "Mining" })
		api.register_skill("carpentry", { label = "Carpentry" })
		data = data or {}
		local meta = {
			get_int = function(_, key) return data[key] or 0 end,
			set_int = function(_, key, value) data[key] = value end,
		}
		local player = { is_player = function() return true end,
			get_meta = function() return meta end }
		return api, player, data
	end

	vl_unittests.test("skills: all level boundaries", function()
		local api = fixture()
		assert(api.xp_for_level(1) == 0 and api.MAX_XP == 99000)
		for level = 1, 100 do
			local xp = api.xp_for_level(level)
			assert(api.level_for_xp(xp) == level)
			if level > 1 then assert(api.level_for_xp(xp - 1) == level - 1) end
		end
	end)

	vl_unittests.test("skills: fresh character and independent skills", function()
		local api, player = fixture()
		assert(api.get(player, "mining").level == 1)
		for _ = 1, 4 do api.record_action(player, "mining", 1) end
		local s = api.get(player, "mining")
		assert(s.level == 2 and s.xp == 20 and s.progress == 0 and s.required == 40)
		assert(api.get(player, "carpentry").xp == 0)
		local list = api.list(player)
		assert(#list == 2 and list[1].id == "carpentry" and list[2].id == "mining")
	end)

	vl_unittests.test("skills: persisted metadata and player isolation", function()
		local api, player, data = fixture()
		api.record_action(player, "mining", 1)
		local reopened, same_player = fixture(data)
		local _, other_player = fixture()
		assert(reopened.get(same_player, "mining").xp == 5)
		assert(reopened.get(other_player, "mining").xp == 0)
	end)

	vl_unittests.test("skills: individual cap and no aggregate cap", function()
		local api, player = fixture({
			["oak_skills:xp:mining"] = 98999,
			["oak_skills:xp:carpentry"] = 98999,
		})
		local s, gained = api.record_action(player, "mining", 100)
		assert(s.level == 100 and s.xp == 99000 and gained == 1)
		local _, capped = api.record_action(player, "mining", 100)
		assert(capped == 0)
		assert(api.record_action(player, "carpentry", 100).level == 100)
	end)

	vl_unittests.test("skills: challenge and diminishing returns", function()
		local api = fixture()
		assert(api.action_xp(40, 40) == 5)
		assert(api.action_xp(40, 60) > api.action_xp(40, 40))
		assert(api.action_xp(40, 30) < api.action_xp(40, 40))
		assert(api.action_xp(40, 20) == 0)
		assert(api.action_xp(100, 100) == 0)
		assert(api.success_chance(50, 50) == 0.5)
		assert(api.success_chance(100, 1) == 0.95)
		assert(api.success_chance(1, 100) == 0.05)
	end)

	vl_unittests.test("skills: invalid inputs and registry integrity", function()
		local api, player = fixture()
		assert(not pcall(api.register_skill, "mining", { label = "Duplicate" }))
		assert(not pcall(api.register_skill, "../bad", { label = "Bad" }))
		assert(not pcall(api.get, player, "unknown"))
		assert(not pcall(api.record_action, player, "mining", 0))
		assert(not pcall(api.record_action, player, "mining", 1.5))
		assert(not pcall(api.record_action, player, "mining", math.huge))
		assert(not pcall(api.record_action, player, "mining", 0/0))
		assert(not pcall(api.get, nil, "mining"))
		assert(api.get(player, "mining").xp == 0)
		local s = api.get(player, "mining")
		s.label = "Modified"
		assert(api.get(player, "mining").label == "Mining")
	end)

	vl_unittests.test("skills: corrupt metadata stays bounded", function()
		local api, player = fixture({
			["oak_skills:xp:mining"] = -5,
			["oak_skills:xp:carpentry"] = 123456,
		})
		assert(api.get(player, "mining").xp == 0)
		assert(api.get(player, "carpentry").level == 100)
	end)
end
