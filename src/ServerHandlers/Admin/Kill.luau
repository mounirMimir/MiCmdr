--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Kill = require("../../Commands/Admin/Kill")
const Responses = require("../../Constants/Responses")

----- Constants -----
const DEAD = 0

----- Handler -----
return Command.OnServer(Kill.Command, function(context)
	const players = context:Get(Kill.Victims)

	for _, player in players do
		const character = player.Character
		const humanoid = if character then character:FindFirstChildWhichIsA("Humanoid") else nil
		if humanoid then
			humanoid.Health = DEAD
		end
	end

	return Responses.Admin.KILLED(#players)
end)
