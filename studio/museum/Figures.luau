--!strict
-- Extra statues, so a thief is never far from one to copy. Room id -> { name, x, z, facing } (studs from the museum's origin,
-- the front looks `facing` degrees from south). Every spot was probed in the built museum: clear floor within 3.6 studs, 9 studs of
-- headroom, 9+ studs from a doorway, 7+ from an artifact, exit or spawn spot. `Furnish.Room` places each as a statue on a plinth,
-- so it gets the `Statue` attribute and the blend prompt like the others. Move or delete a line to change the layout.

return {
	Annexe = {
		{ "Venus", -181, 119, 45 },
		{ "Muse", -166, 113, 45 },
		{ "Athlete", -142, 113, -45 },
	},
	Study = {
		{ "Thinker", 80, -76, 45 },
		{ "Bust", 110, -76, -45 },
		{ "Orator", 110, -52, -135 },
	},
	Maps = {
		{ "Bust", -78, -109, -135 },
		{ "Thinker", -78, -127, -90 },
		{ "Orator", -102, -103, 180 },
	},
	Banners = {
		{ "Warrior", -136, -50, 180 },
		{ "Orator", -112, -50, -135 },
	},
	Salon = {
		{ "Muse", -115, 144, 135 },
		{ "Venus", -94, 144, -180 },
		{ "Bust", -79, 117, -90 },
	},
	Masters = {
		{ "Venus", -91, 91, -135 },
		{ "Bust", -118, 91, 135 },
		{ "Orator", -79, 76, -90 },
	},
	Giants = {
		{ "Warrior", 77, -9, 90 },
		{ "Athlete", 179, -24, -45 },
		{ "Warrior", 179, 9, -90 },
		{ "Athlete", 152, -36, -45 },
		{ "Warrior", 158, 36, -135 },
		{ "Athlete", 125, 36, 180 },
	},
	Library = {
		{ "Thinker", 77, -127, 90 },
		{ "Orator", 113, -91, 135 },
		{ "Bust", 179, -97, -90 },
		{ "Thinker", 137, -91, -180 },
	},
	Discovery = {
		{ "Athlete", -67, -145, 45 },
		{ "Thinker", 29, -145, -45 },
		{ "Warrior", 56, -145, -45 },
		{ "Orator", -37, -145, 45 },
		{ "Athlete", -7, -145, 0 },
		{ "Thinker", -67, -88, 90 },
	},
	Landscapes = {
		{ "Muse", -175, 144, 135 },
		{ "Bust", -145, 144, -135 },
		{ "Venus", -136, 114, -45 },
		{ "Muse", -169, 105, 45 },
	},
	Modern = {
		{ "Athlete", -181, 61, 90 },
		{ "Venus", -142, 49, 45 },
		{ "Orator", -145, 103, 135 },
		{ "Thinker", -121, 103, -180 },
		{ "Athlete", -169, 103, 135 },
		{ "Venus", -112, 49, -45 },
	},
	Entrance = {
		{ "Orator", -8, 77, 0 },
		{ "Bust", 34, 83, -45 },
		{ "Muse", 34, 131, -135 },
		{ "Athlete", 7, 143, -180 },
		{ "Orator", -23, 143, 135 },
		{ "Bust", -32, 95, 45 },
	},
	Gems = {
		{ "Muse", 110, 79, -135 },
		{ "Venus", 110, 52, -45 },
		{ "Bust", 86, 91, 180 },
	},
	Garden = {
		{ "Venus", 77, -139, 45 },
		{ "Muse", 152, -145, -45 },
		{ "Bust", 152, -49, -135 },
		{ "Athlete", 95, -49, 135 },
		{ "Venus", 77, -91, 90 },
		{ "Muse", 179, -79, -90 },
	},
	Treasury = {
		{ "Venus", 142, 49, 0 },
		{ "Muse", 157, 142, -180 },
		{ "Bust", 124, 76, 45 },
		{ "Venus", 166, 52, 0 },
		{ "Muse", 178, 118, -135 },
		{ "Bust", 133, 142, 180 },
	},
	Cabinet = {
		{ "Bust", -78, -59, -135 },
		{ "Thinker", -105, -50, 135 },
		{ "Orator", -81, -89, -45 },
	},
	Cloaks = {
		{ "Bust", -46, 140, -180 },
		{ "Orator", -46, 89, -45 },
		{ "Bust", -46, 101, -45 },
	},
	Stores = {
		{ "Bust", 45, 89, 45 },
		{ "Muse", 45, 116, 135 },
	},
	Studio = {
		{ "Muse", 77, 113, 45 },
	},
	Lounge = {
		{ "Muse", -46, 122, -135 },
		{ "Bust", -46, 80, 0 },
		{ "Orator", -46, 98, -45 },
	},
	Dark = {
		{ "Thinker", -124, 113, 45 },
		{ "Bust", -88, 113, -45 },
		{ "Warrior", -109, 113, 45 },
	},
	Vault = {
		{ "Bust", 104, 102, -45 },
		{ "Venus", 110, 117, -90 },
		{ "Muse", 80, 144, 135 },
	},
	Casts = {
		{ "Athlete", 179, 97, -135 },
		{ "Muse", 179, 61, -90 },
	},
	Cafe = {
		{ "Venus", 45, 95, 45 },
		{ "Bust", 45, 137, 135 },
		{ "Muse", 45, 122, 135 },
	},
	Armoury = {
		{ "Warrior", -181, -136, 90 },
		{ "Athlete", -124, -145, 0 },
		{ "Warrior", -151, -145, 45 },
		{ "Athlete", -103, -145, -45 },
		{ "Warrior", -82, -145, -45 },
		{ "Athlete", -112, -100, -135 },
	},
	Portraits = {
		{ "Bust", -175, 91, 135 },
		{ "Orator", -145, 91, -135 },
		{ "Muse", -151, 52, 0 },
	},
	Archive = {
		{ "Bust", 135, -55, 90 },
		{ "Thinker", 147, -79, 45 },
	},
	Explorers = {
		{ "Warrior", -160, -49, 180 },
		{ "Athlete", -142, -142, 0 },
		{ "Orator", -178, -139, 45 },
		{ "Warrior", -136, -52, -180 },
		{ "Athlete", -124, -85, -135 },
		{ "Orator", -124, -112, -45 },
	},
	Echo = {
		{ "Warrior", 179, 137, -90 },
		{ "Athlete", 179, 122, -90 },
	},
}
