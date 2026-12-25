--!strict
----- Services -----
const Players = game:GetService "Players"

----- Shared -----
const Command = require("../../Core/Command")
const Ban = require("../../Commands/Admin/Ban")
const Limits = require("../../Constants/Limits")
const Responses = require("../../Constants/Responses")
const Text = require("../../Core/Util/Text")

----- Handler -----
return Command.OnServer(Ban.Command, function(context)
	const userIds = context:Get(Ban.Players)
	const duration = context:Get(Ban.Duration)
	const publicReason = context:Get(Ban.PublicReason)
	const privateReason = context:Get(Ban.PrivateReason)

	if duration == 0 then
		return Responses.Admin.BAN_FAILED "Duration must not be 0. Use a negative value for a permanent ban."
	end

	const resolvedPrivateReason = if privateReason == nil or Text.IsBlank(privateReason)
		then publicReason
		else privateReason

	const resolvedDuration = if duration < Limits.MIN_BAN_DURATION then Limits.PERMANENT_BAN_DURATION else duration

	const success, reason = pcall(function()
		Players:BanAsync {
			UserIds = userIds,
			Duration = resolvedDuration,
			DisplayReason = publicReason,
			PrivateReason = resolvedPrivateReason,
			ExcludeAltAccounts = context:Get(Ban.ExcludeAltAccounts),
			ApplyToUniverse = context:Get(Ban.ApplyToUniverse),
			ApplyDeviceBlock = context:Get(Ban.ApplyDeviceBlock),
		}
	end)

	return if success then Responses.Admin.BANNED(#userIds) else Responses.Admin.BAN_FAILED(tostring(reason))
end)
