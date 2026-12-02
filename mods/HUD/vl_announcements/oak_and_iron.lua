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
	id = "0.1.1",
	version = "0.1.1",
	title = S("A Clearer Welcome"),
	intro = S("Oak & Iron's main menu now greets you with a larger, centered wordmark above the navigation."),
	details = {{title = S("A clearer title screen"), entries = {
		S("The Oak & Iron wordmark is now larger and centered above the main-menu tabs."),
	}}},
})

vl_announcements.register_announcement("voxelibre", {
	id = "0.1.0",
	version = "0.1.0",
	title = S("A Standalone Way to Play"),
	intro = S("Oak & Iron now has its own standalone launcher, based on Luanti's launcher, making downloading and playing the game simpler and more streamlined."),
	details = {{title = S("A simpler way to play"), entries = {
		S("Oak & Iron now has its own launcher, based on Luanti's launcher."),
	}}},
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
