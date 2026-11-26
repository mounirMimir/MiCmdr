--!strict
----- Services -----
const TeleportService = game:GetService("TeleportService")

----- Dependencies -----
const Command = require("../../Core/Command")
const GetPlayerPlaceInstance = require("../../Commands/Debug/GetPlayerPlaceInstance")
const Responses = require("../../Constants/Responses")

----- Constants -----
const Debug = Responses.Debug

----- Functions -----
const function Format(format: string, placeId: string, jobId: string): string
	if format == Debug.FORMAT_PLACE_ID then
		return placeId
	elseif format == Debug.FORMAT_JOB_ID then
		return jobId
	end
	return `{placeId} {jobId}`
end

----- Handler -----
return Command.OnServer(GetPlayerPlaceInstance.Command, function(context)
	const userId = context:Get(GetPlayerPlaceInstance.Player)
	const format = context:Get(GetPlayerPlaceInstance.Format)
	const success, _, errorText, placeId, jobId =
		pcall(TeleportService.GetPlayerPlaceInstanceAsync, TeleportService, userId)

	const failed = not success or placeId == nil or jobId == nil or (errorText ~= nil and #errorText > 0)
	if failed then
		return Format(format, Debug.EMPTY_PLACE_ID, Debug.EMPTY_JOB_ID)
	end

	return Format(format, tostring(placeId), tostring(jobId))
end)
