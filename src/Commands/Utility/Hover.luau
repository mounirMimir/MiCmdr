--!strict
----- Services -----
const Players = game:GetService("Players")

----- Dependencies -----
const Command = require("../../Core/Command")
const Groups = require("../../Constants/Groups")

----- Command -----
return table.freeze({
	Command = Command.new({
		Name = "hover",
		Description = "Returns the name of the player you are hovering over.",
		Group = Groups.DEFAULT_UTIL,
		Client = function(context)
			const target = context.Executor:GetMouse().Target
			if target == nil then
				return ""
			end

			const model = target:FindFirstAncestorOfClass("Model")
			const player = if model then Players:GetPlayerFromCharacter(model) else nil
			return if player then `{player.DisplayName} @({player.Name})` else ""
		end,
	}),
})
