--!strict
----- Typedef -----
const Core = require("../Typedef/Core")
type CommandContext = Core.CommandContext
type CommandDefinition = Core.CommandDefinition

----- Dependencies -----
const Command = require("../Core/Command")
const Argument = require("../Core/Argument")
const Types = require("../Types").Types
const Enums = require("../Enums")
const Groups = require("../Constants/Groups")
const Responses = require("../Constants/Responses")
const Theme = require("../Constants/Theme")

----- Constants -----
const Help = Responses.Help

----- Functions -----
const function SortByGroup(a: CommandDefinition, b: CommandDefinition): boolean
	if a.Group ~= b.Group then
		return a.Group < b.Group
	end
	return a.Name < b.Name
end

const function DescribeCommand(context: CommandContext, definition: CommandDefinition)
	context:Reply(Help.COMMAND(definition.Name), Theme.Colors.HELP_COMMAND)

	if #definition.Aliases > 0 then
		context:Reply(Help.ALIASES(table.concat(definition.Aliases, Help.LIST_SEPARATOR)), Theme.Colors.HELP_TEXT)
	end
	if definition.Description ~= "" then
		context:Reply(Help.DESCRIPTION(definition.Description), Theme.Colors.HELP_TEXT)
	end
	context:Reply(Help.GROUP(definition.Group), Theme.Colors.HELP_TEXT)

	for index, slot in definition.Arguments do
		if typeof(slot) == "function" then
			context:Reply(Help.DYNAMIC_ARGUMENT(index))
			continue
		end

		const optionalMarker = if slot.Kind == Enums.ArgumentKind.Required then "" else Help.OPTIONAL_MARKER
		context:Reply(Help.ARGUMENT(index, slot.Name, optionalMarker, slot.Type.DisplayName, slot.Description))
	end
end

const function ListCommands(context: CommandContext)
	const registry = context.Cmdr.Registry
	context:Reply(Help.ARGUMENT_SHORTHANDS)
	context:Reply(Help.TIPS)

	const definitions = registry:GetCommands()
	table.sort(definitions, SortByGroup)

	local lastGroup: string? = nil
	for _, definition in definitions do
		if registry:IsCommandHidden(definition) then
			continue
		end

		const group = definition.Group
		if group ~= lastGroup then
			context:Reply(Help.GROUP_HEADER(group, string.rep(Help.UNDERLINE, #group)))
			lastGroup = group
		end

		context:Reply(Help.LISTING(definition.Name, definition.Description))
	end
end

----- Arguments -----
const CommandName = Argument.Optional(Types.Command, {
	Name = "Command",
	Description = "The command to view information on.",
})

----- Command -----
return table.freeze({
	CommandName = CommandName,
	Command = Command.new({
		Name = "help",
		Aliases = { "cmds", "commands" },
		Description = "Displays a list of all commands, or inspects one command.",
		Group = Groups.HELP,
		Arguments = { CommandName },
		Client = function(context)
			const commandName = context:Get(CommandName)
			const definition = if commandName then context.Cmdr.Registry:GetCommand(commandName) else nil
			if definition then
				DescribeCommand(context, definition)
			else
				ListCommands(context)
			end
			return ""
		end,
	}),
})
