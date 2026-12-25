--!strict
-- Every user-facing and developer-facing message. Formatted messages are functions so
-- call sites never build text by hand.

----- Developer Errors -----
const Errors = table.freeze {
	SERVER_ONLY = function(api: string): string
		return `{api} can only be used on the server.`
	end,
	CLIENT_ONLY = function(api: string): string
		return `{api} can only be used on the client.`
	end,
	ALREADY_STARTED = function(realm: string): string
		return `{realm} has already been started.`
	end,
	NOT_STARTED = function(realm: string): string
		return `{realm} has not been started yet, call Start() first.`
	end,
	INVALID_ARGUMENT = function(index: number, expected: string, got: string): string
		return `Invalid argument #{index} ({expected} expected, got {got})`
	end,
	INVALID_DATA_STORE_OPTION = function(field: string, got: string): string
		return `Invalid DataStore option "{field}" (non-empty string expected, got {got}).`
	end,
	DATA_STORE_CONFIGURED_TOO_LATE = "The data store settings cannot be changed after the data store has been used.",
	INVALID_TYPE_NAME = function(name: string): string
		return `Invalid type name "{name}", type names must be alphanumeric and start with a lowercase letter or digit.`
	end,
	TYPE_ALREADY_REGISTERED = function(name: string): string
		return `Type "{name}" has already been registered.`
	end,
	TYPE_ALIAS_EXISTS = function(name: string): string
		return `Type alias "{name}" already exists.`
	end,
	INVALID_MODULE_RETURN = function(moduleName: string, expected: string, got: string): string
		return `Invalid return value from module "{moduleName}" ({expected} expected, got {got}).`
	end,
	REQUIRED_AFTER_OPTIONAL = function(commandName: string): string
		return `Command "{commandName}" has required arguments after optional arguments.`
	end,
	UNKNOWN_ARGUMENT = function(argumentName: string, commandName: string): string
		return `Argument "{argumentName}" does not belong to command "{commandName}".`
	end,
	HANDLER_ALREADY_SET = function(commandName: string, handler: string): string
		return `Command "{commandName}" already has a {handler} handler.`
	end,
	EMPTY_COMMAND_NAME = "Command names cannot be empty.",
	MUST_VALIDATE_BEFORE_RUN = "A command must be validated before it is run.",
	LISTABLE_PARSE_TABLE = function(typeName: string): string
		return `Listable type "{typeName}" must return a table from Parse.`
	end,
	LOCAL_PLAYER_ONLY = "The client can only evaluate commands sent by the local player.",
	LOCAL_EVENTS_ONLY = "Event messages can only be sent to the local player on the client.",
	BROADCAST_SERVER_ONLY = "Event messages can only be broadcast from the server.",
	HOOK_PLAYER_ON_SERVER = "A Player must be passed when running BeforeCommandRegister hooks from the server.",
	HOOK_PLAYER_ON_CLIENT = "The Player argument must be omitted when running BeforeCommandRegister hooks on the client.",
	MODULE_NOT_REPLICATED = function(moduleName: string): string
		return `Module "{moduleName}" is not inside ReplicatedStorage, so the client will not receive it.`
	end,
	UNKNOWN_DEFAULT_COMMAND = function(commandName: string): string
		return `Unknown default command "{commandName}" in the manifest.`
	end,
	EXPECTED_TYPE = function(expected: string, got: string): string
		return `{expected} expected, got {got}.`
	end,
	INVALID_ARGUMENT_HANDLE = function(commandName: string, index: number): string
		return `Argument #{index} of command "{commandName}" was not created with Argument.new.`
	end,
	UNVALIDATED_PARSE = function(typeName: string): string
		return `Type "{typeName}" parsed a value that did not pass validation.`
	end,
}

----- Developer Warnings -----
const Warnings = table.freeze {
	DEFAULT_IGNORED = function(commandName: string): string
		return `Ignored default command "{commandName}" because a custom command is already registered with this name.`
	end,
	DEFAULT_REPLACED = function(commandName: string): string
		return `Custom command "{commandName}" has replaced the default built-in command.`
	end,
	CUSTOM_OVERWRITTEN = function(commandName: string): string
		return `Custom command "{commandName}" was overwritten by a newer custom command.`
	end,
	DEFAULT_OVERWRITTEN = function(commandName: string): string
		return `Default command "{commandName}" was overwritten by a newer default command.`
	end,
	FELL_BACK_WITHOUT_SERVER = function(commandName: string): string
		return `{commandName} fell back to the server because its client handler returned nil, but there is no server handler.`
	end,
	NO_IMPLEMENTATION = function(commandName: string): string
		return `{commandName} has no implementation.`
	end,
	EVALUATION_ERROR = function(text: string, trace: string): string
		return `Error occurred while evaluating command string {string.format("%q", text)}\n{trace}`
	end,
	NO_CHARACTER = function(commandName: string, playerName: string): string
		return `{commandName} did nothing because {playerName} has no character.`
	end,
}

----- Command Feedback -----
const Feedback = table.freeze {
	TOO_MANY_VALUES = "Too many values.",
	EMPTY_COMMAND = "Command cannot be empty.",
	INPUT_TOO_LONG = "Input too long.",
	TOO_MANY_REQUESTS = "You are sending commands too quickly. Try again in a moment.",
	COMMAND_EXECUTED = "Command executed.",
	NO_IMPLEMENTATION = "No implementation.",
	RUN_ERROR = "An error occurred while running this command. Check the console for more information.",
	NETWORK_ERROR = function(reason: string): string
		return `Could not reach the server: {reason}`
	end,
	INVALID_COMMAND = function(commandName: string): string
		return `{commandName} is not a valid command name. Use the help command to see all available commands.`
	end,
	MISSING_ARGUMENT = function(index: number, name: string): string
		return `Required argument #{index} {name} is missing.`
	end,
	ARGUMENT_ERROR = function(index: number, name: string, reason: string): string
		return `#{index} {name}: {reason}`
	end,
	ARGUMENT_ERROR_SEPARATOR = "; ",
	DEFAULT_VALIDATION_ERROR = "Invalid value",
	ARGUMENT_REQUIRED = "This argument is required.",
	VALIDATION_ERRORS = function(errors: string): string
		return `Validation errors: {errors}`
	end,
	UNKNOWN_ALIAS_TYPE = function(typeExpression: string, index: string): string
		return `Unknown type "{typeExpression}" for alias argument ${index}.`
	end,
	ALIAS_CREATED = function(name: string): string
		return `Created alias {name}.`
	end,
	HAS_REQUIRED_ARGUMENTS = "This command has required arguments.",
	USE_HELP = "Use the help command to see all available commands.",
	BLOCKED = "Command blocked.",
	BLOCKED_WITHOUT_HOOK = "Command blocked for security as no BeforeRun hook is configured.",
	HOOK_WARNING = function(realm: string): string
		return `<{realm}> Commands will not run in-game if no BeforeRun hook is configured.`
	end,
	REALM_SERVER = "Server",
	REALM_CLIENT = "Client",
}

----- Type Validation -----
const Validation = table.freeze {
	WHOLE_NUMBER = "Only whole numbers are valid.",
	POSITIVE_INTEGER = "Only positive whole numbers are valid.",
	NON_NEGATIVE_INTEGER = "Only non-negative whole numbers are valid.",
	BYTE = "Only bytes are valid.",
	DIGIT = "Only digits are valid.",
	NUMBER = "Only numbers are valid.",
	BOOLEAN = "Please use true/yes/on or false/no/off.",
	NO_PLAYER = "No player with that name could be found.",
	PLAYER_LOOKUP_FAILED = "Could not look up that player. Try again in a moment.",
	NO_TEAM = "No team with that name could be found.",
	NO_COMMAND = "No command with that name could be found.",
	NO_TYPE = "No type with that name could be found.",
	NO_BRICK_COLOR = "No valid brick colors with that name could be found.",
	NO_INPUT = "No key or input type with that name could be found.",
	INVALID_HEX = "Invalid hex color.",
	INVALID_JSON = "Invalid JSON.",
	INVALID_URL = "URLs must begin with http:// or https://",
	INVALID_DURATION = "Invalid duration format. Example: 1d6h, 30m, 10s.",
	INVALID_STORED_KEY = "Key names must start with an optional modifier: . $ or $. and must begin with a letter.",
	NOT_IN_ENUM = function(enumName: string): string
		return `No {enumName} with that name could be found.`
	end,
	SEQUENCE_TOO_LONG = function(maxLength: number): string
		return `Maximum of {maxLength} values allowed in sequence.`
	end,
	SEQUENCE_MISSING = function(index: number, typeName: string): string
		return `Invalid or missing number at position {index} in {typeName} type.`
	end,
	SEQUENCE_OUT_OF_RANGE = function(index: number, typeName: string, min: number, max: number): string
		return `Number out of acceptable range {min}-{max} at position {index} in {typeName} type.`
	end,
	SEQUENCE_NOT_INTEGER = function(index: number, typeName: string): string
		return `Number is not an integer at position {index} in {typeName} type.`
	end,
}

----- Guards -----
const Guards = table.freeze {
	NO_CHARACTER_SELF = "You don't have a character.",
	NO_CHARACTER_TARGET = "Target player has no character.",
	NO_CHARACTER_TARGETS = "One or more target players don't have a character.",
	DATA_STORE_UNAVAILABLE = "You must publish this place to the web to use saved keys.",
	MAX_ARRAY_LENGTH = function(name: string, maxCount: number): string
		return `{name} exceeds the maximum allowed limit of {maxCount} items.`
	end,
	MAX_STRING_LENGTH = function(name: string, maxLength: number): string
		return `{name} exceeds the maximum character limit of {maxLength}.`
	end,
	NON_EMPTY_STRING = function(name: string): string
		return `{name} cannot be empty or blank.`
	end,
	BAN_SELF = "You can't ban yourself.",
	NOT_EQUALS = function(name: string, forbidden: string): string
		return `{name} cannot be "{forbidden}".`
	end,
}

----- Return -----
return table.freeze {
	Errors = Errors,
	Warnings = Warnings,
	Feedback = Feedback,
	Validation = Validation,
	Guards = Guards,
}
