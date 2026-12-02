local S = core.get_translator("vl_announcements")

vl_announcements.register_provider({
	-- Historical provider ID is part of the public mod API and player metadata.
	-- Display branding and release IDs are independent of it.
	id = "voxelibre",
	name = "Oak & Iron",
	icon = "oak_and_iron_icon.png",
	order = 0,
})

vl_announcements.register_announcement("voxelibre", {
	id = "0.0.1",
	version = "0.0.1",
	title = S("A New Beginning"),
	intro = S("Oak & Iron is an independent medieval fantasy sandbox RPG built on Luanti. This first release establishes the game's name and visual identity; planned RPG systems are still in development."),
	details = {{title = S("What this release includes"), entries = {
		S("The game title, icon, and main-menu branding now use Oak & Iron."),
		S("The current release establishes the game's identity and early-development foundation."),
		S("Use-based skills and professions are planned, but are not part of this release."),
	}}},
})
