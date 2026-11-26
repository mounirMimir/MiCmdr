--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Responses = require("../../Constants/Responses")

----- Arguments -----
const Players = Argument.new(Types.Players, {
	Name = "Players",
	Description = "The players to kick.",
})

const Reason = Argument.Default(Types.String, Responses.Admin.NO_REASON, {
	Name = "Reason",
	Description = "Kick message shown to the players.",
})

----- Command -----
return table.freeze({
	Players = Players,
	Reason = Reason,
	Command = Command.new({
		Name = "kick",
		Aliases = { "boot" },
		Description = "Kicks a player or set of players.",
		Group = Groups.DEFAULT_ADMIN,
		Arguments = { Players, Reason },
	}),
})
