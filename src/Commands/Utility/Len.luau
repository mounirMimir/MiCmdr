--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Responses = require("../../Constants/Responses")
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
		Name = "len",
		Description = "Returns the length of a comma-separated list.",
		Group = Groups.DEFAULT_UTIL,
		Arguments = { List },
		Client = function(context)
			const list = context:Get(List)
			if #list == 0 then
				return Responses.Utility.EMPTY_LIST_LENGTH
			end
			return tostring(#string.split(list, Syntax.Separators.LIST))
		end,
	}),
})
