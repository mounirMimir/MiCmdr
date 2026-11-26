--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Position = require("../../Commands/Debug/Position")
const FormatPosition = require("../../Commands/Shared/FormatPosition")
const Responses = require("../../Constants/Responses")

----- Handler -----
return Command.OnServer(Position.Command, function(context)
	return FormatPosition(context:Get(Position.Player) or context.Executor) or Responses.Debug.NO_CHARACTER
end)
