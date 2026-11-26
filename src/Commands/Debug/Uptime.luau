--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Groups = require("../../Constants/Groups")

----- Command -----
return table.freeze({
	Command = Command.new({
		Name = "uptime",
		Description = "Returns the amount of time the server has been running.",
		Group = Groups.DEFAULT_DEBUG,
	}),
})
