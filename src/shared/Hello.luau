-- Code in "shared" can be used by both the server and players' computers.
-- It shows up in Studio under ReplicatedStorage > Shared > Hello.

local Hello = {}

function Hello.greet(name: string): string
	return "Hello, " .. name .. "!"
end

return Hello
