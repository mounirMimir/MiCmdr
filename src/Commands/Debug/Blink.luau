--!strict
----- Shared -----
const Command = require("../../Core/Command")
const Groups = require("../../Constants/Groups")
const Guards = require("../../Guards")
const Messages = require("../../Constants/Messages")
const Responses = require("../../Constants/Responses")
const Log = require("../../Core/Util/Log")
const Raycast = require("../Shared/Raycast")

----- Command -----
return table.freeze {
	Command = Command.new {
		Name = "blink",
		Aliases = { "b" },
		Description = "Teleports you to where your mouse is hovering.",
		Group = Groups.DEFAULT_DEBUG,
		Guards = { Guards.ExecutorHasCharacter },
		Client = function(context)
			const executor = context.Executor
			-- The guard checked the character before the command ran, but it can die or respawn since.
			const character = executor.Character
			if character == nil then
				Log.Warn(Messages.Warnings.NO_CHARACTER(context.Name, executor.Name))
				return Messages.Guards.NO_CHARACTER_SELF
			end

			const result, mouse = Raycast(executor, character)
			character:MoveTo(if result then result.Position else mouse.Hit.Position)
			return Responses.Debug.BLINKED
		end,
	},
}
