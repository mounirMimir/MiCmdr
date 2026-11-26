--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Type = require("../../Core/Type")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Responses = require("../../Constants/Responses")

----- Constants -----
const Debug = Responses.Debug

----- Types -----
const FormatType = Type.Enum("placeInstanceFormat", { Debug.FORMAT_BOTH, Debug.FORMAT_PLACE_ID, Debug.FORMAT_JOB_ID })

----- Arguments -----
const Player = Argument.new(Types.PlayerId, {
	Name = "Player",
	Description = "Get the place instance of this player.",
})

const Format = Argument.Default(FormatType, Debug.FORMAT_BOTH, {
	Name = "Format",
	Description = "What data to return. PlaceIdJobId returns both separated by a space.",
})

----- Command -----
return table.freeze({
	Player = Player,
	Format = Format,
	Command = Command.new({
		Name = "get-player-place-instance",
		Description = "Returns the target player's Place ID and the JobId separated by a space. Returns 0 if the player is offline or something else goes wrong.",
		Group = Groups.DEFAULT_DEBUG,
		Arguments = { Player, Format },
	}),
})
