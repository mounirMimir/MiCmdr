--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")

----- Arguments -----
const Url = Argument.new(Types.Url, {
	Name = "URL",
	Description = "The URL to fetch.",
})

----- Command -----
return table.freeze({
	Url = Url,
	Command = Command.new({
		Name = "fetch",
		Description = "Fetch a value from the Internet.",
		Group = Groups.DEFAULT_DEBUG,
		Arguments = { Url },
	}),
})
