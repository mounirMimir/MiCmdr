--!strict
--- Lua string patterns shared across modules.
return table.freeze({
	TYPE_NAME = "^[%d%l]%w*$",
	BLANK = "^%s*$",
	HAS_WHITESPACE = "%s",
	TRAILING_WHITESPACE = "%s$",
	LEADING_WHITESPACE = "^%s*",
	LAST_NON_WHITESPACE = ".*%S",
	WORD = "[^ ]+",
	NEW_LINES = "[\r\n]",
	REPEATED_NEW_LINES = "\n+",
	TAB = "\t",

	START_QUOTE = [=[^(['"])]=],
	END_QUOTE = [=[(['"])$]=],
	ESCAPED_QUOTE = [=[(\*)['"]$]=],

	ESCAPE_SEQUENCE = "\\(.)",
	UNICODE_ESCAPE = "\\u(%x%x%x%x)",
	HEX_ESCAPE = "\\x(%x%x)",
	ESCAPED_BACKSLASH = "\\\\",
	ESCAPED_DOUBLE_QUOTE = '\\"',
	ESCAPED_SINGLE_QUOTE = "\\'",
	ESCAPED_NEW_LINE = "\\\n",
	ESCAPED_DOLLAR = "\\%$",
	LITERAL_DOLLAR = "%$",
	LITERAL_PERCENT = "%%",
	ESCAPED_PERCENT = "%%%%",

	HEX_COLOR = "^#?(%x%x?)(%x%x?)(%x%x?)$",
	URL = "^https?://.+$",
	USERNAME_IN_DISPLAY = "%(@([^%)]+)%)",

	STORED_KEYS = table.freeze({
		"^%a[%w_]*$",
		"^%$%a[%w_]*$",
		"^%.%a[%w_]*$",
		"^%$%.%a[%w_]*$",
	}),
})
