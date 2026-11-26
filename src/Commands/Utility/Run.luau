--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const CommandString = require("../../Core/Util/CommandString")

----- Arguments -----
const Script = Argument.new(Types.String, {
	Name = "Command",
	Description = "The command string to run.",
})

----- Command -----
return table.freeze({
	Script = Script,
	Command = Command.new({
		Name = "run",
		Aliases = { ">" },
		Description = "Runs a given command string (replacing embedded commands).",
		Group = Groups.DEFAULT_UTIL,
		AutoExec = {
			'alias "discard|Run a command and discard the output." replace ${run $1} .* \\"\\"',
		},
		Arguments = { Script },
		Client = function(context)
			return CommandString.Run(context.Cmdr.Dispatcher, context:Get(Script))
		end,
	}),
})
