--!strict
----- Services -----
const Players = game:GetService("Players")

----- Dependencies -----
const Command = require("../../Core/Command")
const Unban = require("../../Commands/Admin/Unban")
const Responses = require("../../Constants/Responses")

----- Handler -----
return Command.OnServer(Unban.Command, function(context)
	const userIds = context:Get(Unban.Players)
	const applyToUniverse = context:Get(Unban.ApplyToUniverse)

	const success, reason = pcall(Players.UnbanAsync, Players, {
		UserIds = userIds,
		ApplyToUniverse = applyToUniverse,
	})

	return if success then Responses.Admin.UNBANNED(#userIds) else Responses.Admin.UNBAN_FAILED(tostring(reason))
end)
