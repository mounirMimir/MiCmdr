--!strict
----- Services -----
const HttpService = game:GetService("HttpService")

----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Syntax = require("../../Constants/Syntax")

----- Arguments -----
const List = Argument.new(Types.String, {
	Name = "CSV",
	Description = "The comma-separated list.",
})

----- Command -----
return table.freeze({
	List = List,
	Command = Command.new({
		Name = "json-array-encode",
		Description = "Encodes a comma-separated list into a JSON array.",
		Group = Groups.DEFAULT_UTIL,
		Arguments = { List },
		Client = function(context)
			return HttpService:JSONEncode(string.split(context:Get(List), Syntax.Separators.LIST))
		end,
	}),
})
