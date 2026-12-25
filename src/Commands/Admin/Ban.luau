--!strict
----- Shared -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Guards = require("../../Guards")
const Limits = require("../../Constants/Limits")
const Messages = require("../../Constants/Messages")

----- Types -----
const Core = require("../../Typedef/Core")

type CommandContext = Core.CommandContext
type ArgumentContext = Core.ArgumentContext

----- Helpers -----
-- Banning yourself can lock the only admin out, leaving nobody in the game to undo it.
const function NotSelf(context: CommandContext, userIds: { number }, _argument: ArgumentContext): string?
	return if table.find(userIds, context.Executor.UserId) then Messages.Guards.BAN_SELF else nil
end

----- Arguments -----
const Players = Argument.new(Types.PlayerIds, {
	Name = "Players",
	Description = `The players to ban (max {Limits.MAX_BAN_TARGETS}).`,
	Guards = { Guards.MaxArrayLength(Limits.MAX_BAN_TARGETS), NotSelf },
})

const Duration = Argument.new(Types.Duration, {
	Name = "Duration",
	Description = "How long the ban lasts (negative values indicate a permanent ban).",
})

const PublicReason = Argument.new(Types.String, {
	Name = "Public reason",
	Description = "Ban message shown to the player.",
	Guards = { Guards.NonEmptyString, Guards.MaxStringLength(Limits.MAX_BAN_PUBLIC_REASON_LENGTH) },
})

const PrivateReason = Argument.Optional(Types.String, {
	Name = "Private reason",
	Description = "Internal staff notes for ban history.",
	Guards = { Guards.MaxStringLength(Limits.MAX_BAN_PRIVATE_REASON_LENGTH) },
})

const ExcludeAltAccounts = Argument.Default(Types.Boolean, false, {
	Name = "Exclude alt accounts",
	Description = "Skip banning their alternate accounts.",
})

const ApplyToUniverse = Argument.Default(Types.Boolean, true, {
	Name = "Apply to universe",
	Description = "Ban from all places in this experience.",
})

const ApplyDeviceBlock = Argument.Default(Types.Boolean, false, {
	Name = "Apply device block",
	Description = "Block their device from rejoining for 24 hours.",
})

----- Command -----
return table.freeze {
	Players = Players,
	Duration = Duration,
	PublicReason = PublicReason,
	PrivateReason = PrivateReason,
	ExcludeAltAccounts = ExcludeAltAccounts,
	ApplyToUniverse = ApplyToUniverse,
	ApplyDeviceBlock = ApplyDeviceBlock,
	Command = Command.new {
		Name = "ban",
		Description = "Bans a player or set of players.",
		Group = Groups.DEFAULT_ADMIN,
		Arguments = {
			Players,
			Duration,
			PublicReason,
			PrivateReason,
			ExcludeAltAccounts,
			ApplyToUniverse,
			ApplyDeviceBlock,
		},
	},
}
