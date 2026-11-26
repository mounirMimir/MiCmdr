--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Respawn = require("../../Commands/Admin/Respawn")
const Responses = require("../../Constants/Responses")

----- Handler -----
return Command.OnServer(Respawn.Command, function(context)
	const players = context:Get(Respawn.Targets)

	for _, player in players do
		task.spawn(pcall, player.LoadCharacterAsync, player)
	end

	return Responses.Admin.RESPAWNED(#players)
end)
