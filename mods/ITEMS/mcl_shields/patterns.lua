-- A malformed value must never be mistaken for an empty design. Unknown symbolic
-- names/colors are still valid data and survive until their defining mod is present.
---@param raw string
---@return mcl_banners.PatternLayer[]?
function mcl_shields.deserialize_pattern_layers(raw)
	local layers = core.deserialize(raw, true)
	if type(layers) ~= "table" then return end

	local count = 0
	for index, layer in pairs(layers) do
		if type(index) ~= "number" or index < 1 or index % 1 ~= 0
			or type(layer) ~= "table" or type(layer.pattern) ~= "string" or type(layer.color) ~= "string" then
			return
		end
		count = count + 1
	end
	for i = 1, count do
		if layers[i] == nil then return end
	end
	return layers
end

--- Read authoritative structured pattern data from the shield.
---@return mcl_banners.PatternLayer[]?
function mcl_shields.get_pattern_layers(itemstack)
	return mcl_shields.deserialize_pattern_layers(itemstack:get_meta():get_string("layers"))
end

-- Use the regular tooltip path for the item name, enchantments and other snippets.
tt.register_priority_snippet(function(itemstring, _, itemstack)
	if not itemstack or core.get_item_group(itemstring, "shield") == 0 then return end

	local layers = mcl_shields.get_pattern_layers(itemstack)
	if layers and #layers > 0 then
		local description = mcl_banners.make_advanced_banner_description("", layers)
		-- tt supplies the newline; the banner description already colors its layers.
		return description:sub(2), false
	end
end)

---@param layers mcl_banners.PatternLayer[]?
---@return string
function mcl_shields.make_texture(itemstack, layers)
	local def = itemstack:get_definition()
	if layers then
		return mcl_banners.make_shield_texture(def._shield_colorid, layers)
	end

	if def._shield_color then
		return "mcl_shield_base_nopattern.png^(mcl_shield_pattern_base.png^[colorize:" .. def._shield_color .. ")"
	end
	return "mcl_shield_base_nopattern.png"
end
