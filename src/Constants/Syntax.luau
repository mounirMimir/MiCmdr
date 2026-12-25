--!strict
----- Argument Value Operators -----
const ArgumentOperators = table.freeze {
	ME = "." :: ".",
	ALL = "*" :: "*",
	OTHERS = "**" :: "**",
	RANDOM = "?" :: "?",
	RANDOM_COUNT_PATTERN = "^%?(%d+)$" :: "^%?(%d+)$",
	-- Lua patterns of the operators that can be escaped with a backslash, longest last.
	ESCAPABLE_PATTERNS = table.freeze { "%.", "%?", "%*", "%*%*" },
}

----- Argument Operator Aliases -----
const OperatorAliases = table.freeze {
	ME = "me" :: "me",
	ALL = "all" :: "all",
	OTHERS = "others" :: "others",
	RANDOM = "random" :: "random",
}

----- Command Chaining -----
const Chaining = table.freeze {
	AND = "&&" :: "&&",
	PIPE = "||" :: "||",
	SEQUENCE = ";" :: ";",
	ESCAPABLE = table.freeze { "&&", "||", ";" },
}

----- Type Prefixes -----
const TypePrefixes = table.freeze {
	TEAM = "%" :: "%",
	HEX = "#" :: "#",
	USER_ID = "#" :: "#",
	BRICK_COLOR = "!" :: "!",
	POSITION = "@" :: "@",
	PLAYER = "@" :: "@",
	NONE = "" :: "",
}

----- Separators -----
const Separators = table.freeze {
	LIST = "," :: ",",
	WORD = " " :: " ",
	ALIAS = "|" :: "|",
	LINE = "\n" :: "\n",
	CARRIAGE_RETURN = "\r" :: "\r",
	TAB = "\t" :: "\t",
	BACKSLASH = "\\" :: "\\",
	DOUBLE_QUOTE = '"' :: '"',
	SINGLE_QUOTE = "'" :: "'",
	-- Sequence types (vectors, colors) split by commas first, then by whitespace.
	SEQUENCE = table.freeze { ",", "%s" },
}

----- Embedding & Aliases -----
const Embedding = table.freeze {
	EMBED = "$" :: "$",
	OPTIONAL_TYPE_SUFFIX = "?" :: "?",
	COMMENT = "#" :: "#",
	-- `${command}` runs a command and quotes its output, `${{command}}` inserts it raw.
	EMBED_PATTERN = "$(%b{})" :: "$(%b{})",
	EMBED_REPLACE_PATTERN = "%$(%b{})" :: "%$(%b{})",
	RAW_EMBED_PATTERN = "^{.+}$" :: "^{.+}$",
	ALIAS_ARGUMENT_PATTERN = "$(%d+)" :: "$(%d+)",
	ALIAS_ARGUMENT_OPTIONS_PATTERN = function(index: string): string
		return `${index}(%b\{})`
	end,
	SUBSTITUTE_STRIP_PATTERN = "%$(%d+)%b{}" :: "%$(%d+)%b{}",
	SUBSTITUTE_PATTERN = "%$(%w+)" :: "%$(%w+)",
}

----- Stored Keys -----
const StoredKeys = table.freeze {
	GAME_WIDE = "$" :: "$",
	UNSAVED = "." :: ".",
}

----- Tokenizer Placeholders -----
-- Temporary markers swapped in while splitting so escaped characters survive.
const Tokens = table.freeze {
	ESCAPE = "___!MICMDR_ESCAPE!___" :: "___!MICMDR_ESCAPE!___",
	QUOTE = "___!MICMDR_QUOTE!___" :: "___!MICMDR_QUOTE!___",
	SINGLE_QUOTE = "___!MICMDR_SQUOTE!___" :: "___!MICMDR_SQUOTE!___",
	NEW_LINE = "___!MICMDR_NL!___" :: "___!MICMDR_NL!___",
	DOLLAR = "___!MICMDR_DOLLAR!___" :: "___!MICMDR_DOLLAR!___",
	PIPE = "___!MICMDR_PIPE!___" :: "___!MICMDR_PIPE!___",
}

--[[
	The command-line grammar: argument operators, chaining operators, type prefixes,
	embed markers, alias syntax and the placeholder tokens the tokenizer uses.
]]
return table.freeze {
	ArgumentOperators = ArgumentOperators,
	OperatorAliases = OperatorAliases,
	Chaining = Chaining,
	TypePrefixes = TypePrefixes,
	Separators = Separators,
	Embedding = Embedding,
	StoredKeys = StoredKeys,
	Tokens = Tokens,
}
