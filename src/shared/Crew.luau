-- The crew of the Jupiter mission. These are made-up parody characters,
-- not real people. Each round, every player is given one of these roles.
--
-- Fields:
--   name, title      what shows on the nametag
--   shirt, pants     colors for the body
--   skin             color for head and hands
--   hat              "none", "cap", "beanie", "headset", "goggles" or "helmet"
--   hatColor         color for the hat
--   number           optional number printed on the shirt
--   bald             true removes the player's hair
--   speed            how fast they walk (normal is 16)
--   scale            how big they are (1 = normal size)

local Crew = {
	{
		name = "Fast",
		title = "The Speedster",
		shirt = Color3.fromRGB(200, 20, 30), -- red jersey
		pants = Color3.fromRGB(20, 20, 20),
		skin = Color3.fromRGB(105, 64, 40),
		hat = "none",
		number = "7",
		bald = true,
		speed = 19, -- he is FAST
		scale = 1,
	},
	{
		name = "Cheese",
		title = "The Big Survivor",
		shirt = Color3.fromRGB(60, 60, 66), -- dark hoodie
		pants = Color3.fromRGB(35, 35, 40),
		skin = Color3.fromRGB(110, 70, 45),
		hat = "beanie",
		hatColor = Color3.fromRGB(245, 200, 40), -- cheese yellow
		speed = 15,
		scale = 1.8, -- very, very large
	},
	{
		name = "O. Algo",
		title = "Ship Engineer",
		shirt = Color3.fromRGB(230, 120, 30), -- orange jumpsuit
		pants = Color3.fromRGB(230, 120, 30),
		skin = Color3.fromRGB(234, 184, 146),
		hat = "headset",
		hatColor = Color3.fromRGB(30, 30, 30),
		speed = 16,
		scale = 1,
	},
	{
		name = "Captain Kick",
		title = "Mission Captain",
		shirt = Color3.fromRGB(25, 40, 90), -- navy uniform
		pants = Color3.fromRGB(20, 25, 50),
		skin = Color3.fromRGB(240, 200, 165),
		hat = "cap",
		hatColor = Color3.fromRGB(25, 40, 90),
		speed = 16,
		scale = 1,
	},
	{
		name = "Chat Mod",
		title = "Comms Officer",
		shirt = Color3.fromRGB(60, 170, 80), -- green hoodie
		pants = Color3.fromRGB(40, 40, 40),
		skin = Color3.fromRGB(200, 150, 110),
		hat = "headset",
		hatColor = Color3.fromRGB(240, 240, 240),
		speed = 16,
		scale = 1,
	},
	{
		name = "Doc Clip",
		title = "Science Officer",
		shirt = Color3.fromRGB(235, 235, 235), -- lab coat
		pants = Color3.fromRGB(70, 90, 130),
		skin = Color3.fromRGB(180, 120, 85),
		hat = "goggles",
		hatColor = Color3.fromRGB(80, 200, 255),
		speed = 16,
		scale = 1,
	},
}

return Crew
