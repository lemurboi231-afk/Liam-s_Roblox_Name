-- This script runs on the Roblox server. It starts the whole game.
-- It shows up in Studio under ServerScriptService > Server > main.
--
-- The other files in this folder do the real work:
--   MapBuilder    builds the lobby, the spaceship and Jupiter
--   RoundManager  runs the lobby -> round -> results loop
--   KeyMonster    the key monsters and their chasing brains
--   CrewOutfits   dresses players up as the parody crew

local MapBuilder = require(script.Parent.MapBuilder)
local RoundManager = require(script.Parent.RoundManager)

print("[Jupiter] Building the ship...")
local map = MapBuilder.build()
print("[Jupiter] Ship ready. Starting the mission loop.")

RoundManager.start(map)
