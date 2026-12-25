--!strict
----- Shared -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Messages = require("../../Constants/Messages")
const Patterns = require("../../Constants/Patterns")
const Responses = require("../../Constants/Responses")
const Syntax = require("../../Constants/Syntax")

----- CONFIG -----
const NEW_LINE = Syntax.Separators.LINE
const COMMENT = Syntax.Embedding.COMMENT
-- What `var` answers when it cannot read anything.
const UNREADABLE: { string } = table.freeze {
	Messages.Feedback.BLOCKED_WITHOUT_HOOK,
	Messages.Guards.DATA_STORE_UNAVAILABLE,
}

----- Arguments -----
const Script = Argument.Default(Types.String, "", {
	Name = "Script",
	Description = "The script to parse.",
})

----- Command -----
return table.freeze {
	Script = Script,
	Command = Command.new {
		Name = "run-lines",
		Description = "Splits input by newlines and runs each line as its own command. This is used by the init-run command.",
		Group = Groups.DEFAULT_UTIL,
		Arguments = { Script },
		Client = function(context)
			const script = context:Get(Script)
			if #script == 0 then
				return ""
			end
			-- `init-run` passes the output of `var`, which is a message instead of a script when it failed.
			if table.find(UNREADABLE, script) then
				return script
			end

			const dispatcher = context.Cmdr.Dispatcher
			const printOutput = dispatcher:Run(Responses.Utility.VAR_COMMAND, Responses.Utility.INIT_PRINT_OUTPUT_KEY)
			-- The same answer for both keys is a refusal too, such as a hook's own message.
			if printOutput == script then
				return script
			end
			const shouldPrintOutput = printOutput ~= "" and not table.find(UNREADABLE, printOutput)

			const lines = string.split((string.gsub(script, Patterns.REPEATED_NEW_LINES, NEW_LINE)), NEW_LINE)
			for _, line in lines do
				if string.sub(line, 1, #COMMENT) == COMMENT then
					continue
				end

				const output = dispatcher:EvaluateAndRun(line)
				if shouldPrintOutput then
					context:Reply(output)
				end
			end

			return ""
		end,
	},
}
