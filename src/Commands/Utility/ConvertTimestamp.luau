--!strict
----- Shared -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Responses = require("../../Constants/Responses")

----- Arguments -----
const Timestamp = Argument.Optional(Types.Number, {
	Name = "Timestamp",
	Description = "A numerical representation of a specific moment in time. Defaults to now.",
	Guards = {},
})

----- Command -----
return table.freeze {
	Timestamp = Timestamp,
	Command = Command.new {
		Name = "convertTimestamp",
		Aliases = { "date" },
		Description = "Convert a timestamp to a human-readable format.",
		Group = Groups.DEFAULT_UTIL,
		Arguments = { Timestamp },
		Client = function(context)
			const time: number = context:Get(Timestamp) or os.time()
			return Responses.Utility.TIMESTAMP(
				os.date(Responses.Utility.DATE_FORMAT, time),
				os.date(Responses.Utility.TIME_FORMAT, time)
			)
		end,
	},
}
