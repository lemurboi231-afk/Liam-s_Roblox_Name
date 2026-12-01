-- All the numbers that control how the game plays.
-- Change these to make the game easier or harder.

local Config = {}

-- Lobby and rounds
Config.MIN_PLAYERS = 1 -- players needed before a round starts (1 = you can test alone)
Config.INTERMISSION = 15 -- seconds in the lobby between rounds
Config.GRACE_TIME = 8 -- seconds after landing in the ship before the keys wake up
Config.ROUND_TIME = 240 -- seconds before the ship falls into Jupiter
Config.RESULTS_TIME = 7 -- seconds the results screen shows

-- Repairs
Config.GENERATOR_HOLD_TIME = 4 -- seconds you hold E to repair a generator

-- Key monsters
Config.KEYS_BASE = 2 -- keys in every round
Config.KEYS_PER_PLAYERS = 3 -- one extra key for every this-many players
Config.KEYS_MAX = 6
Config.KEY_WANDER_SPEED = 9
Config.KEY_CHASE_SPEED = 15 -- normal players run at 16, so you can just barely outrun them
Config.KEY_SEE_RANGE = 70 -- how far a key notices players
Config.KEY_CATCH_RANGE = 4.5 -- how close a key has to get to catch you

-- Player
Config.RESPAWN_TIME = 3

return Config
