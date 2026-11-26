--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Groups = require("../../Constants/Groups")
const Guards = require("../../Guards")
const Responses = require("../../Constants/Responses")
const Raycast = require("../Shared/Raycast")

----- Command -----
return table.freeze({
	Command = Command.new({
		Name = "blink",
		Aliases = { "b" },
		Description = "Teleports you to where your mouse is hovering.",
		Group = Groups.DEFAULT_DEBUG,
		Guards = { Guards.ExecutorHasCharacter },
		Client = function(context)
			const character = context.Executor.Character :: Model
			const result, mouse = Raycast(context.Executor, character)
			character:MoveTo(if result then result.Position else mouse.Hit.Position)
			return Responses.Debug.BLINKED
		end,
	}),
})
