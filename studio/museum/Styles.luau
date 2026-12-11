--!strict
-- How each room looks. Theme recolours the Wall, Trim, Accent, Ceiling and Beam of everything in the room.
-- Plain: no mouldings. Dado: what the lower wall is clad in (4.4 high, or DadoHeight). Panels: raised frames on the
-- walls, with Pilasters between them or not. Grid: spacing of the strips in the floor.
-- Ceiling: Flat, Coffers, Beams or Laylight. OpenSide: the side with no wall, as the way it faces.

local rgb = Color3.fromRGB
local Material = Enum.Material

local CREAM = rgb(232, 222, 204)
local GILT = rgb(196, 158, 92)

local function stone(r: number, g: number, b: number, material: Enum.Material)
	return { Material = material, Color = rgb(r, g, b) }
end

return {
	Atrium = {
		Floor = "MarbleCream",
		Panels = true,
		Theme = { Wall = rgb(214, 192, 158), Trim = CREAM, Accent = rgb(42, 62, 96) },
	},
	Lobby = {
		Plain = true,
		Theme = { Wall = rgb(52, 72, 66), Trim = CREAM, Accent = "Brass", Ceiling = rgb(52, 72, 66) },
	},

	-- The four great halls
	Giants = {
		Floor = "Slate",
		Border = "Limestone",
		Grid = 19,
		Dado = "MarbleGreen",
		Theme = { Wall = stone(208, 196, 168, Material.Limestone), Trim = rgb(226, 216, 192), Accent = "PaintGreen" },
	},
	Court = {
		Panels = true,
		Pilasters = true,
		Floor = "MarbleWhite",
		Border = "MarbleBlack",
		Grid = 9.5,
		Dado = "MarbleCream",
		Theme = { Wall = rgb(160, 78, 58), Trim = CREAM, Accent = rgb(36, 52, 90) },
	},
	Discovery = {
		Dado = "WoodPale",
		DadoHeight = 9.4,
		Floor = "Concrete",
		Plain = true,
		Theme = {
			Wall = stone(224, 224, 222, Material.Concrete),
			Trim = rgb(236, 236, 234),
			Accent = "Brass",
			Ceiling = rgb(232, 232, 232),
		},
	},
	Entrance = {
		Panels = true,
		Pilasters = true,
		Floor = "MarbleCream",
		Border = "MarbleRose",
		Grid = 8,
		Dado = "MarbleRose",
		Ceiling = "Coffers",
		OpenAbove = true,
		Theme = { Wall = rgb(224, 204, 168), Trim = CREAM, Accent = rgb(112, 30, 34), Ceiling = rgb(224, 204, 168) },
	},

	-- Behind the entrance
	Stores = {
		Floor = "Concrete",
		Plain = true,
		Ceiling = "Beams",
		Theme = {
			Wall = stone(128, 124, 116, Material.Brick),
			Trim = "Iron",
			Accent = "Iron",
			Ceiling = rgb(92, 88, 82),
			Beam = "Iron",
		},
	},
	Cloaks = {
		Panels = true,
		Floor = "MarbleBlack",
		Border = "MarbleCream",
		Grid = 6,
		Dado = "WoodRed",
		Ceiling = "Coffers",
		Theme = { Wall = rgb(70, 88, 78), Trim = "WoodRed", Accent = rgb(54, 72, 62) },
	},

	-- North-west: explorers
	Explorers = {
		Floor = "PaintNavy",
		Border = "Brass",
		Dado = "WoodDark",
		Ceiling = "Flat",
		Theme = { Wall = rgb(26, 38, 72), Trim = GILT, Accent = rgb(18, 26, 52), Ceiling = rgb(14, 20, 44) },
	},
	Maps = {
		Floor = "WoodDark",
		Border = "WoodOak",
		Dado = "WoodRed",
		Ceiling = "Beams",
		Theme = { Wall = rgb(52, 92, 92), Trim = "WoodRed", Accent = rgb(34, 64, 66), Ceiling = rgb(214, 198, 164) },
	},
	Cabinet = {
		Floor = "Planks",
		Border = "WoodDark",
		Dado = "WoodDark",
		Ceiling = "Coffers",
		Theme = { Wall = rgb(116, 46, 34), Trim = "WoodDark", Accent = rgb(60, 26, 22), Ceiling = rgb(52, 34, 26) },
	},

	-- North-east: books
	Library = {
		Floor = "WoodRed",
		Border = "WoodOak",
		Grid = 12,
		Dado = "WoodRed",
		Ceiling = "Coffers",
		Theme = { Wall = rgb(42, 74, 58), Trim = "WoodRed", Accent = rgb(34, 60, 48) },
	},
	Study = {
		Floor = "WoodDark",
		Border = "Brass",
		Dado = "WoodDark",
		Ceiling = "Beams",
		Theme = { Wall = rgb(120, 50, 44), Trim = "WoodDark", Accent = rgb(40, 24, 18), Ceiling = rgb(206, 186, 148) },
	},
	Archive = {
		Floor = "Earth",
		Plain = true,
		Ceiling = "Beams",
		Theme = {
			Wall = stone(120, 96, 78, Material.Cobblestone),
			Trim = "WoodDark",
			Accent = "WoodDark",
			Ceiling = rgb(62, 50, 42),
		},
	},

	-- South-east: treasure
	Gems = {
		Floor = "MarbleBlack",
		Border = "Brass",
		Ceiling = "Flat",
		Theme = { Wall = rgb(48, 34, 66), Trim = rgb(88, 70, 108), Accent = rgb(24, 18, 34), Ceiling = rgb(26, 18, 38) },
	},
	Vault = {
		Floor = "Steel",
		Plain = true,
		Ceiling = "Flat",
		Theme = {
			Wall = stone(96, 100, 108, Material.DiamondPlate),
			Trim = "Iron",
			Accent = "Brass",
			Ceiling = rgb(64, 66, 72),
		},
	},
	Treasury = {
		Panels = true,
		Floor = "MarbleRose",
		Border = "MarbleBlack",
		Dado = "MarbleBlack",
		Ceiling = "Coffers",
		Theme = { Wall = rgb(88, 20, 30), Trim = GILT, Accent = rgb(50, 12, 20) },
	},

	-- South-west: pictures
	Masters = {
		Floor = "WoodRed",
		Border = "WoodDark",
		Dado = "WoodDark",
		Ceiling = "Coffers",
		Theme = { Wall = rgb(138, 34, 38), Trim = CREAM, Accent = rgb(150, 118, 70) },
	},
	Portraits = {
		Floor = "WoodOak",
		Border = "WoodRed",
		Dado = "Plaster",
		Ceiling = "Flat",
		Theme = { Wall = rgb(214, 162, 66), Trim = rgb(242, 234, 214), Accent = rgb(150, 100, 34) },
	},
	Landscapes = {
		Floor = "WoodOak",
		Border = "WoodDark",
		Dado = "Plaster",
		Ceiling = "Coffers",
		Theme = { Wall = rgb(108, 134, 100), Trim = rgb(242, 234, 214), Accent = rgb(150, 166, 136) },
	},
	Salon = {
		Floor = "WoodPale",
		Border = "WoodRed",
		Dado = "Plaster",
		Ceiling = "Flat",
		Theme = { Wall = rgb(84, 114, 154), Trim = rgb(244, 240, 228), Accent = GILT },
	},

	-- First floor
	Garden = {
		Floor = "Terracotta",
		Border = "Limestone",
		Plain = true,
		Theme = { Wall = stone(226, 222, 206, Material.Brick), Trim = "PaintWhite", Accent = "PaintWhite" },
	},
	Armoury = {
		Floor = "Slate",
		Border = "Granite",
		Plain = true,
		Theme = {
			Wall = stone(158, 148, 130, Material.Cobblestone),
			Trim = "Limestone",
			Accent = rgb(120, 28, 30),
			Ceiling = "Planks",
		},
	},
	Banners = {
		Floor = "Planks",
		Border = "WoodDark",
		Dado = "WoodDark",
		Ceiling = "Beams",
		Theme = { Wall = rgb(66, 70, 104), Trim = "WoodDark", Accent = rgb(112, 30, 40), Ceiling = rgb(196, 178, 140) },
	},
	Casts = {
		Panels = true,
		Floor = "MarbleAmber",
		Border = "MarbleCream",
		Grid = 10,
		Dado = "MarbleBlue",
		Ceiling = "Laylight",
		Theme = { Wall = rgb(124, 142, 158), Trim = rgb(240, 236, 226), Accent = rgb(62, 82, 104) },
	},
	Studio = {
		Floor = "WoodPale",
		Plain = true,
		Ceiling = "Laylight",
		Theme = { Wall = stone(222, 214, 200, Material.Brick), Trim = "WoodOak", Accent = "WoodOak" },
	},
	Echo = {
		Floor = "MarbleBlack",
		Border = "MarbleBlue",
		Ceiling = "Flat",
		Theme = { Wall = rgb(30, 36, 56), Trim = rgb(64, 74, 104), Accent = rgb(20, 24, 40), Ceiling = rgb(14, 16, 28) },
	},
	Modern = {
		Floor = "WoodPale",
		Plain = true,
		Ceiling = "Laylight",
		Theme = { Wall = rgb(240, 240, 238), Trim = "PaintWhite", Accent = "Steel", Ceiling = rgb(244, 244, 242) },
	},
	Annexe = {
		Floor = "Concrete",
		Plain = true,
		Ceiling = "Laylight",
		Theme = {
			Wall = stone(198, 196, 192, Material.Concrete),
			Trim = "Concrete",
			Accent = "Copper",
			Ceiling = rgb(214, 212, 208),
		},
	},
	Dark = {
		Floor = "PaintBlack",
		Plain = true,
		Ceiling = "Flat",
		Theme = { Wall = rgb(26, 26, 32), Trim = "PaintBlack", Accent = "Brass", Ceiling = rgb(16, 16, 20) },
	},
	Cafe = {
		Panels = true,
		Floor = "MarbleWhite",
		Border = "MarbleGreen",
		Grid = 6,
		Dado = "MarbleGreen",
		Ceiling = "Coffers",
		OpenSide = Vector3.xAxis,
		Theme = { Wall = rgb(190, 210, 194), Trim = rgb(244, 240, 228), Accent = rgb(120, 156, 136) },
	},
	Lounge = {
		Panels = true,
		Floor = "WoodDark",
		Border = "WoodRed",
		Dado = "WoodRed",
		Ceiling = "Coffers",
		OpenSide = -Vector3.xAxis,
		Theme = { Wall = rgb(48, 78, 70), Trim = "WoodRed", Accent = rgb(112, 64, 40) },
	},
} :: { [string]: { [string]: any } }
