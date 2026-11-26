--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Alias = require("../../Core/Alias")
const Messages = require("../../Constants/Messages")

----- Arguments -----
const Name = Argument.new(Types.String, {
	Name = "Alias name",
	Description = 'The name of the new command, optionally followed by "|Description".',
})

const CommandString = Argument.new(Types.String, {
	Name = "Command string",
	Description = 'The command text you want to run. Separate multiple commands with "&&". Accept arguments with $1, $2, $3, etc.',
})

----- Command -----
return table.freeze({
	Name = Name,
	CommandString = CommandString,
	Command = Command.new({
		Name = "alias",
		Description = "Creates a new, single command out of a command and given arguments.",
		Group = Groups.DEFAULT_UTIL,
		Arguments = { Name, CommandString },
		Client = function(context)
			const registry = context.Cmdr.Registry
			const name = context:Get(Name)
			const command, reason = Alias.Create(registry, name, context:Get(CommandString))
			if command == nil then
				return reason
			end

			registry:RegisterCommand(command, true)
			return Messages.Feedback.ALIAS_CREATED(name)
		end,
	}),
})
