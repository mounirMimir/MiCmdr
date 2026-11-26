--!strict
----- Services -----
const TeleportService = game:GetService("TeleportService")

----- Dependencies -----
const Command = require("../../Core/Command")
const GotoPlace = require("../../Commands/Admin/GotoPlace")
const Responses = require("../../Constants/Responses")

----- Handler -----
return Command.OnServer(GotoPlace.Command, function(context)
	const players = context:Get(GotoPlace.Players)
	const placeId = context:Get(GotoPlace.PlaceId)
	const jobId = context:Get(GotoPlace.JobId)

	context:Reply(Responses.Admin.TELEPORT_STARTING)

	const success, reason = pcall(function()
		if jobId then
			const options = Instance.new("TeleportOptions")
			options.ServerInstanceId = jobId
			TeleportService:TeleportAsync(placeId, players, options)
		else
			TeleportService:TeleportAsync(placeId, players)
		end
	end)

	return if success then Responses.Admin.TELEPORTED else Responses.Admin.TELEPORT_FAILED(tostring(reason))
end)
