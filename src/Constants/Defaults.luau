--!strict
--- Dependencies ---
const Names = require("./Names")

--[[
	Default client settings, used for every ClientOptions field you leave out.

	### Fields
	- `ENABLED`: .
	- `ACTIVATION_KEYS`: .
	- `ACTIVATION_UNLOCKS_MOUSE`: .
	- `MASH_TO_ENABLE`: .
	- `HIDE_ON_LOST_FOCUS`: .
	- `PLACE_NAME`: .
]]
return table.freeze({
	ENABLED = true,
	ACTIVATION_KEYS = table.freeze({ Enum.KeyCode.F2 }),
	ACTIVATION_UNLOCKS_MOUSE = false,
	MASH_TO_ENABLE = false,
	HIDE_ON_LOST_FOCUS = true,
	PLACE_NAME = Names.PACKAGE,
})
