--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")

----- Arguments -----
const Targets = Argument.new(Types.Players, {
	Name = "Targets",
	Description = "The players to respawn.",
})

----- Command -----
return table.freeze({
	Targets = Targets,
	Command = Command.new({
		Name = "respawn",
		Description = "Respawns a player or a group of players.",
		Group = Groups.DEFAULT_ADMIN,
		AutoExec = {
			'alias "refresh|Respawns the player and returns them to their previous location." var= .refresh_pos ${position $1{player|Player|The players to refresh.}} && respawn $1 && tp $1 @${{var .refresh_pos}}',
		},
		Arguments = { Targets },
	}),
})
