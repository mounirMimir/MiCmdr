--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Guards = require("../../Guards")
const Responses = require("../../Constants/Responses")

----- Arguments -----
const Players = Argument.new(Types.Players, {
	Name = "Players",
	Description = "The players to teleport.",
})

const PlaceId = Argument.new(Types.PositiveInteger, {
	Name = "Place ID",
	Description = "The Place ID to teleport to.",
})

const JobId = Argument.Optional(Types.String, {
	Name = "JobId",
	Description = "The JobId to teleport to.",
	Guards = { Guards.NotEquals(Responses.Debug.EMPTY_JOB_ID) },
})

----- Command -----
return table.freeze({
	Players = Players,
	PlaceId = PlaceId,
	JobId = JobId,
	Command = Command.new({
		Name = "goto-place",
		Description = "Teleport to a Roblox place.",
		Group = Groups.DEFAULT_ADMIN,
		AutoExec = {
			'alias "follow-player|Join a player in another server." goto-place $1{players|Players|The players to teleport.} ${{get-player-place-instance $2{playerId|Target|The player you want to follow.}}}',
			'alias "rejoin|Rejoin this place. You might end up in a different server." goto-place $1{players|Players|The players to teleport.} ${get-player-place-instance ${me} PlaceId}',
		},
		Arguments = { Players, PlaceId, JobId },
	}),
})
