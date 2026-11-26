--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Uptime = require("../../Commands/Debug/Uptime")
const Limits = require("../../Constants/Limits")
const Responses = require("../../Constants/Responses")

----- State -----
const startTime = os.time()

----- Handler -----
return Command.OnServer(Uptime.Command, function()
	const uptime = os.time() - startTime
	const days = uptime // Limits.SECONDS_PER_DAY
	const hours = uptime // Limits.SECONDS_PER_HOUR % Limits.HOURS_PER_DAY
	const minutes = uptime // Limits.SECONDS_PER_MINUTE % Limits.MINUTES_PER_HOUR
	const seconds = uptime % Limits.SECONDS_PER_MINUTE

	return Responses.Debug.UPTIME(days, hours, minutes, seconds)
end)
