--!strict
-- Builds commands at runtime from alias strings, as used by the `alias` command:
--   alias "name|Description" command $1{type|Name|Description} && other $2{type?|Name}

----- Shared -----
const Enums = require("../Enums")
const Groups = require("../Constants/Groups")
const Messages = require("../Constants/Messages")
const Syntax = require("../Constants/Syntax")
const Text = require("./Util/Text")
const Tokenizer = require("./Util/Tokenizer")
const CommandString = require("./Util/CommandString")

----- Types -----
const Core = require("../Typedef/Core")

type AnyCommand = Core.AnyCommand
type ArgumentDefinition = Core.ArgumentDefinition
type ArgumentKey = Core.ArgumentKey
type ArgumentSlot = Core.ArgumentSlot
type CommandContext = Core.CommandContext
type CommandDefinition = Core.CommandDefinition
type Registry = Core.Registry

----- CONFIG -----
const Embedding = Syntax.Embedding
const ALIAS_SEPARATOR = Syntax.Separators.ALIAS
const DEFAULT_TYPE = "string"
const DESCRIPTION_PREFIX = "<Alias>"
const UNNAMED_ARGUMENT = "Argument"
const BRACE_LENGTH = 1
const NAME_INDEX = 1
const DESCRIPTION_INDEX = 2
const OPTION_TYPE = 1
const OPTION_NAME = 2
const OPTION_DESCRIPTION = 3

----- Helpers -----
const function ParseTypeOption(option: string?): (string, boolean)
	if option == nil then
		return DEFAULT_TYPE, false
	end

	const trimmed = Text.Trim(option)
	const suffix = Embedding.OPTIONAL_TYPE_SUFFIX
	if string.sub(trimmed, -#suffix) == suffix then
		return Text.Trim(string.sub(trimmed, 1, -#suffix - 1)), true
	end
	return trimmed, false
end

const function ParseArguments(
	registry: Registry,
	commandString: string
): ({ ArgumentSlot }?, string?)
	const arguments: { ArgumentSlot } = {}
	const seen: { [string]: true } = {}

	for index in string.gmatch(commandString, Embedding.ALIAS_ARGUMENT_PATTERN) do
		if seen[index] then
			continue
		end
		seen[index] = true

		const rawOptions = string.match(commandString, Embedding.ALIAS_ARGUMENT_OPTIONS_PATTERN(index))
		const options = if rawOptions
			then string.split(string.sub(rawOptions, 1 + BRACE_LENGTH, #rawOptions - BRACE_LENGTH), ALIAS_SEPARATOR)
			else {}

		const typeExpression, optional = ParseTypeOption(options[OPTION_TYPE])
		const argumentType = registry:ResolveTypeExpression(typeExpression)
		if argumentType == nil then
			return nil, Messages.Feedback.UNKNOWN_ALIAS_TYPE(typeExpression, index)
		end

		const definition: ArgumentDefinition = {
			Kind = if optional then Enums.ArgumentKind.Optional else Enums.ArgumentKind.Required,
			Type = argumentType,
			Name = options[OPTION_NAME] or `{UNNAMED_ARGUMENT} {index}`,
			Description = options[OPTION_DESCRIPTION] or "",
			Default = nil,
			Guards = {},
		}
		table.insert(arguments, definition)
	end

	return arguments, nil
end

----- Alias -----
const Alias = {}

--[[
	Creates an alias command. Returns nil and a reason when a declared argument type is unknown.
]]
function Alias.Create(registry: Registry, name: string, commandString: string): (AnyCommand?, string?)
	const parts = string.split(name, ALIAS_SEPARATOR)
	const encoded = Tokenizer.EncodeEscapedOperators(commandString)

	const arguments, reason = ParseArguments(registry, encoded)
	if arguments == nil then
		return nil, reason
	end

	const keys: { ArgumentKey } = {}
	for _ = 1, #arguments do
		const key: ArgumentKey = { _ArgumentKey = true }
		table.insert(keys, table.freeze(key))
	end

	const definition: CommandDefinition = {
		Name = parts[NAME_INDEX],
		Aliases = {},
		Description = `{DESCRIPTION_PREFIX} {parts[DESCRIPTION_INDEX] or encoded}`,
		Group = Groups.USER_ALIAS,
		AutoExec = {},
		Arguments = arguments,
		ArgumentKeys = keys,
		Guards = {},
		ClientRun = function(context: CommandContext): string?
			-- Not `Substitute`: that would run operators and embeds typed into the arguments.
			return CommandString.Run(context.Cmdr.Dispatcher, encoded, context.RawArguments)
		end,
		ServerRun = nil,
		Data = nil,
	}

	return { Definition = definition }, nil
end

----- Return -----
return table.freeze(Alias)
