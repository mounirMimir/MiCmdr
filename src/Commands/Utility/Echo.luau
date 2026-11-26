--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")

----- Arguments -----
const Text = Argument.new(Types.String, {
	Name = "Text",
	Description = "The text to echo.",
})

----- Command -----
return table.freeze({
	Text = Text,
	Command = Command.new({
		Name = "echo",
		Aliases = { "=" },
		Description = "Echoes your text back to you.",
		Group = Groups.DEFAULT_UTIL,
		Arguments = { Text },
		Client = function(context)
			return context:Get(Text)
		end,
	}),
})
