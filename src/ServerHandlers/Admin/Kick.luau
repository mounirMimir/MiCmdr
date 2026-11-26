--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Kick = require("../../Commands/Admin/Kick")
const Responses = require("../../Constants/Responses")
const Text = require("../../Core/Util/Text")
const TextFilter = require("../../Core/Util/TextFilter")

----- Handler -----
return Command.OnServer(Kick.Command, function(context)
	const players = context:Get(Kick.Players)
	const reason = context:Get(Kick.Reason)

	local message = if Text.IsBlank(reason) then Responses.Admin.NO_REASON else reason

	if message ~= Responses.Admin.NO_REASON then
		const success, filtered = TextFilter.ForBroadcast(message, context.Executor.UserId)
		if not success then
			return Responses.Admin.FILTER_FAILED(filtered)
		end
		message = filtered
	end

	for _, player in players do
		player:Kick(message)
	end

	return Responses.Admin.KICKED(#players)
end)
