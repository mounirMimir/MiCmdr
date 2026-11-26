--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Guards = require("../../Guards")

----- Arguments -----
const From = Argument.new(Types.Players, {
	Name = "From",
	Description = "The players to teleport.",
})

const Destination = Argument.new(Types.PlayerOrPosition, {
	Name = "Destination",
	Description = "The target player, or @x,y,z coordinates, to teleport to.",
	Guards = { Guards.TargetHasCharacter },
})

----- Command -----
return table.freeze({
	From = From,
	Destination = Destination,
	Command = Command.new({
		Name = "teleport",
		Aliases = { "tp" },
		Description = "Teleports a player or set of players to one target.",
		Group = Groups.DEFAULT_ADMIN,
		AutoExec = {
			'alias "bring|Brings a player or set of players to you." teleport $1{players|Players|The players to bring.} ${me}',
			'alias "to|Teleports you to another player or location." teleport ${me} $1{player @ positionVector3|Destination|The player or location to teleport to.}',
		},
		Arguments = { From, Destination },
	}),
})
