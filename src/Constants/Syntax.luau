--!strict
--- Argument Value Operators ---
const ArgumentOperators = table.freeze({
	ME = ".",
	ALL = "*",
	OTHERS = "**",
	RANDOM = "?",
	RANDOM_COUNT_PATTERN = "^%?(%d+)$",
	-- Lua patterns of the operators that can be escaped with a backslash, longest last.
	ESCAPABLE_PATTERNS = table.freeze({ "%.", "%?", "%*", "%*%*" }),
})

--- Argument Operator Aliases ---
const OperatorAliases = table.freeze({
	ME = "me",
	ALL = "all",
	OTHERS = "others",
	RANDOM = "random",
})

--- Command Chaining ---
const Chaining = table.freeze({
	AND = "&&",
	PIPE = "||",
	SEQUENCE = ";",
	ESCAPABLE = table.freeze({ "&&", "||", ";" }),
})

--- Type Prefixes ---
const TypePrefixes = table.freeze({
	TEAM = "%",
	HEX = "#",
	USER_ID = "#",
	BRICK_COLOR = "!",
	POSITION = "@",
	PLAYER = "@",
	NONE = "",
})

--- Separators ---
const Separators = table.freeze({
	LIST = ",",
	WORD = " ",
	ALIAS = "|",
	LINE = "\n",
	CARRIAGE_RETURN = "\r",
	TAB = "\t",
	BACKSLASH = "\\",
	DOUBLE_QUOTE = '"',
	SINGLE_QUOTE = "'",
	-- Sequence types (vectors, colors) split by commas first, then by whitespace.
	SEQUENCE = table.freeze({ ",", "%s" }),
})

--- Embedding & Aliases ---
const Embedding = table.freeze({
	EMBED = "$",
	OPTIONAL_TYPE_SUFFIX = "?",
	COMMENT = "#",
	-- `${command}` runs a command and quotes its output, `${{command}}` inserts it raw.
	EMBED_PATTERN = "$(%b{})",
	EMBED_REPLACE_PATTERN = "%$(%b{})",
	RAW_EMBED_PATTERN = "^{.+}$",
	ALIAS_ARGUMENT_PATTERN = "$(%d+)",
	ALIAS_ARGUMENT_OPTIONS_PATTERN = function(index: string): string
		return `${index}(%b\{})`
	end,
	SUBSTITUTE_STRIP_PATTERN = "%$(%d+)%b{}",
	SUBSTITUTE_PATTERN = "%$(%w+)",
	ESCAPED_DOLLAR = "\\x24",
})

--- Stored Keys ---
const StoredKeys = table.freeze({
	GAME_WIDE = "$",
	UNSAVED = ".",
})

--- Tokenizer Placeholders ---
-- Temporary markers swapped in while splitting so escaped characters survive.
const Tokens = table.freeze({
	ESCAPE = "___!MICMDR_ESCAPE!___",
	QUOTE = "___!MICMDR_QUOTE!___",
	SINGLE_QUOTE = "___!MICMDR_SQUOTE!___",
	NEW_LINE = "___!MICMDR_NL!___",
	DOLLAR = "___!MICMDR_DOLLAR!___",
})

--[[
	The command-line grammar: argument operators, chaining operators, type prefixes,
	embed markers, alias syntax and the placeholder tokens the tokenizer uses.
]]
return table.freeze({
	ArgumentOperators = ArgumentOperators,
	OperatorAliases = OperatorAliases,
	Chaining = Chaining,
	TypePrefixes = TypePrefixes,
	Separators = Separators,
	Embedding = Embedding,
	StoredKeys = StoredKeys,
	Tokens = Tokens,
})
