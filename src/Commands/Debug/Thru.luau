--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Guards = require("../../Guards")
const Names = require("../../Constants/Names")
const Responses = require("../../Constants/Responses")
const Raycast = require("../Shared/Raycast")

----- Constants -----
-- Landing as far past the wall as the wall is from you.
const MIRROR_FACTOR = 2
const NO_EXTRA_DISTANCE = 0

----- Arguments -----
const ExtraDistance = Argument.Default(Types.Number, NO_EXTRA_DISTANCE, {
	Name = "Extra distance",
	Description = "Go through the wall an additional X studs.",
})

----- Command -----
return table.freeze({
	ExtraDistance = ExtraDistance,
	Command = Command.new({
		Name = "thru",
		Aliases = { "t", "through" },
		Description = "Teleports you through whatever your mouse is hovering over, placing you equidistantly from the wall.",
		Group = Groups.DEFAULT_DEBUG,
		Guards = { Guards.ExecutorHasCharacter },
		Arguments = { ExtraDistance },
		Client = function(context)
			const character = context.Executor.Character :: Model
			const rootPart = character:FindFirstChild(Names.Instances.HUMANOID_ROOT_PART) :: BasePart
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
	}),
})
