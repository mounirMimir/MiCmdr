--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Announce = require("../../Commands/Admin/Announce")
const Names = require("../../Constants/Names")
const Responses = require("../../Constants/Responses")
const TextFilter = require("../../Core/Util/TextFilter")

----- Handler -----
return Command.OnServer(Announce.Command, function(context)
	const text = context:Get(Announce.Text)

	const success, filtered = TextFilter.ForBroadcast(text, context.Executor.UserId)
	if not success then
		return Responses.Admin.FILTER_FAILED(filtered)
	end

	context:BroadcastEvent(Names.Events.MESSAGE, filtered, context.Executor)
	return Responses.Admin.ANNOUNCED
end)
