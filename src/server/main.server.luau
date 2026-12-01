-- This script runs on the Roblox server.
-- It shows up in Studio under ServerScriptService > Server > main.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hello = require(ReplicatedStorage.Shared.Hello)

print("Server started! Rojo is working.")

Players.PlayerAdded:Connect(function(player)
	print(Hello.greet(player.Name))
end)
