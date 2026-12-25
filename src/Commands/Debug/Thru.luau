--!strict
----- Shared -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Guards = require("../../Guards")
const Names = require("../../Constants/Names")
const Messages = require("../../Constants/Messages")
const Responses = require("../../Constants/Responses")
const Log = require("../../Core/Util/Log")
const Raycast = require("../Shared/Raycast")

----- CONFIG -----
-- Landing as far past the wall as the wall is from you.
const MIRROR_FACTOR = 2
const NO_EXTRA_DISTANCE = 0

----- Arguments -----
const ExtraDistance = Argument.Default(Types.Number, NO_EXTRA_DISTANCE, {
	Name = "Extra distance",
	Description = "Go through the wall an additional X studs.",
})

----- Command -----
return table.freeze {
	ExtraDistance = ExtraDistance,
	Command = Command.new {
		Name = "thru",
		Aliases = { "t", "through" },
		Description = "Teleports you through whatever your mouse is hovering over, placing you equidistantly from the wall.",
		Group = Groups.DEFAULT_DEBUG,
		Guards = { Guards.ExecutorHasCharacter },
		Arguments = { ExtraDistance },
		Client = function(context)
			-- The guard checked the character before the command ran, but it can die or respawn since.
			const character = context.Executor.Character
			const rootPart = if character then character:FindFirstChild(Names.Instances.HUMANOID_ROOT_PART) else nil
			if character == nil or rootPart == nil or not rootPart:IsA "BasePart" then
				Log.Warn(Messages.Warnings.NO_CHARACTER(context.Name, context.Executor.Name))
				return Messages.Guards.NO_CHARACTER_SELF
			end

			const result, mouse = Raycast(context.Executor, character)

			if result == nil then
				character:MoveTo(mouse.Hit.Position)
				return Responses.Debug.THRU_NO_WALL
			end

			const origin = rootPart.Position
			const offset = result.Position - origin
			const direction = if offset.Magnitude > 0 then offset.Unit else Vector3.zero
			character:MoveTo(offset * MIRROR_FACTOR + direction * context:Get(ExtraDistance) + origin)
			return Responses.Debug.THRU
		end,
	},
}
