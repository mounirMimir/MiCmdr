--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Guards = require("../../Guards")
const FormatPosition = require("../Shared/FormatPosition")

----- Arguments -----
const Player = Argument.Optional(Types.Player, {
	Name = "Player",
	Description = "The player to report the position of. Omit for your own position.",
	Guards = { Guards.TargetHasCharacter },
})

----- Command -----
-- Resolved on the client when it can see the character, otherwise on the server.
return table.freeze({
	Player = Player,
	Command = Command.new({
		Name = "position",
		Aliases = { "pos" },
		Description = "Returns the Vector3 position of you or another player.",
		Group = Groups.DEFAULT_DEBUG,
		Arguments = { Player },
		Client = function(context)
			return FormatPosition(context:Get(Player) or context.Executor)
		end,
	}),
})
