--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Guards = require("../../Guards")

----- Arguments -----
const Text = Argument.new(Types.String, {
	Name = "Text",
	Description = "The announcement text.",
	Guards = { Guards.NonEmptyString },
})

----- Command -----
return table.freeze({
	Text = Text,
	Command = Command.new({
		Name = "announce",
		Aliases = { "m" },
		Description = "Makes a server-wide announcement.",
		Group = Groups.DEFAULT_ADMIN,
		Arguments = { Text },
	}),
})
