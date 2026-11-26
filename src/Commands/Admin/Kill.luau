--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")

----- Arguments -----
const Victims = Argument.new(Types.Players, {
	Name = "Victims",
	Description = "The players to kill.",
})

----- Command -----
return table.freeze({
	Victims = Victims,
	Command = Command.new({
		Name = "kill",
		Aliases = { "slay" },
		Description = "Kills a player or set of players.",
		Group = Groups.DEFAULT_ADMIN,
		Arguments = { Victims },
	}),
})
