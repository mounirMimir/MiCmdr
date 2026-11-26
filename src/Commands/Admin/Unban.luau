--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Guards = require("../../Guards")
const Limits = require("../../Constants/Limits")

----- Arguments -----
const Players = Argument.new(Types.PlayerIds, {
	Name = "Players",
	Description = `The players to unban (max {Limits.MAX_BAN_TARGETS}).`,
	Guards = { Guards.MaxArrayLength(Limits.MAX_BAN_TARGETS) },
})

const ApplyToUniverse = Argument.Default(Types.Boolean, true, {
	Name = "Apply to universe",
	Description = "Remove the ban across all places in this experience.",
})

----- Command -----
return table.freeze({
	Players = Players,
	ApplyToUniverse = ApplyToUniverse,
	Command = Command.new({
		Name = "unban",
		Description = "Unbans a player or set of players.",
		Group = Groups.DEFAULT_ADMIN,
		Arguments = { Players, ApplyToUniverse },
	}),
})
