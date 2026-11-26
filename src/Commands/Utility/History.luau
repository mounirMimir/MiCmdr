--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")

----- Arguments -----
const Line = Argument.new(Types.Integer, {
	Name = "Line Number",
	Description = "Command line number (can be negative to go from end).",
})

----- Command -----
return table.freeze({
	Line = Line,
	Command = Command.new({
		Name = "history",
		Description = "Displays previous commands from history.",
		Group = Groups.DEFAULT_UTIL,
		AutoExec = {
			'alias "!|Displays previous command from history." run ${history $1{number|Line Number}}',
			'alias "^|Runs the previous command, replacing all occurrences of A with B." run ${run replace ${history -1} $1{string|A} $2{string|B}}',
			'alias "!!|Reruns the last command." ! -1',
		},
		Arguments = { Line },
		Client = function(context)
			const history = context.Cmdr.Dispatcher:GetHistory()
			const line = context:Get(Line)
			const index = if line <= 0 then #history + line else line
			return history[index] or ""
		end,
	}),
})
