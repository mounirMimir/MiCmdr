--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")

----- Arguments -----
const Haystack = Argument.new(Types.String, {
	Name = "Haystack",
	Description = "The source string upon which to perform replacement.",
})

const Needle = Argument.new(Types.String, {
	Name = "Needle",
	Description = "The string pattern search for.",
})

const Replacement = Argument.Default(Types.String, "", {
	Name = "Replacement",
	Description = "The string to replace matches (%1 to insert matches).",
})

----- Command -----
return table.freeze({
	Haystack = Haystack,
	Needle = Needle,
	Replacement = Replacement,
	Command = Command.new({
		Name = "replace",
		Aliases = { "gsub", "//" },
		Description = "Replaces text A with text B.",
		Group = Groups.DEFAULT_UTIL,
		AutoExec = {
			'alias "map|Maps a CSV into another CSV." replace $1{string|CSV} ([^,]+) "$2{string|mapped value|Use %1 to insert the element.}"',
			'alias "join|Joins a CSV with a specified delimiter." replace $1{string|CSV} , $2{string|Delimiter}',
		},
		Arguments = { Haystack, Needle, Replacement },
		Client = function(context)
			return (string.gsub(context:Get(Haystack), context:Get(Needle), context:Get(Replacement)))
		end,
	}),
})
