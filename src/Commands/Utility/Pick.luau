--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Syntax = require("../../Constants/Syntax")

----- Arguments -----
const Index = Argument.new(Types.PositiveInteger, {
	Name = "Index to pick",
	Description = "The index of the item you want to pick.",
})

const List = Argument.new(Types.String, {
	Name = "CSV",
	Description = "The comma-separated list.",
})

----- Command -----
return table.freeze({
	Index = Index,
	List = List,
	Command = Command.new({
		Name = "pick",
		Description = "Picks a value out of a comma-separated list.",
		Group = Groups.DEFAULT_UTIL,
		Arguments = { Index, List },
		Client = function(context)
			return string.split(context:Get(List), Syntax.Separators.LIST)[context:Get(Index)] or ""
		end,
	}),
})
