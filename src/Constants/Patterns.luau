--!strict
-- Lua string patterns shared across modules.
return table.freeze {
	TYPE_NAME = "^[%d%l]%w*$" :: "^[%d%l]%w*$",
	BLANK = "^%s*$" :: "^%s*$",
	HAS_WHITESPACE = "%s" :: "%s",
	WHITESPACE_OR_BACKSLASH = "[%s\\]" :: "[%s\\]",
	TRAILING_WHITESPACE = "%s$" :: "%s$",
	LEADING_WHITESPACE = "^%s*" :: "^%s*",
	LAST_NON_WHITESPACE = ".*%S" :: ".*%S",
	WORD = "[^ ]+" :: "[^ ]+",
	NEW_LINES = "[\r\n]" :: "[\r\n]",
	REPEATED_NEW_LINES = "\n+" :: "\n+",
	TAB = "\t" :: "\t",

	START_QUOTE = "^(['\"])" :: "^(['\"])",
	END_QUOTE = "(['\"])$" :: "(['\"])$",
	ESCAPED_QUOTE = "(\\*)['\"]$" :: "(\\*)['\"]$",

	ESCAPE_SEQUENCE = "\\(.)" :: "\\(.)",
	UNICODE_ESCAPE = "\\u(%x%x%x%x)" :: "\\u(%x%x%x%x)",
	HEX_ESCAPE = "\\x(%x%x)" :: "\\x(%x%x)",
	ESCAPED_BACKSLASH = "\\\\" :: "\\\\",
	ESCAPED_DOUBLE_QUOTE = '\\"' :: '\\"',
	ESCAPED_SINGLE_QUOTE = "\\'" :: "\\'",
	ESCAPED_NEW_LINE = "\\\n" :: "\\\n",
	ESCAPED_DOLLAR = "\\%$" :: "\\%$",
	LITERAL_DOLLAR = "%$" :: "%$",

	HEX_COLOR = "^#?(%x%x?)(%x%x?)(%x%x?)$" :: "^#?(%x%x?)(%x%x?)(%x%x?)$",
	URL = "^https?://.+$" :: "^https?://.+$",
	RICH_TEXT_SPECIAL = "[&<>\"']" :: "[&<>\"']",
	USERNAME_IN_DISPLAY = "%(@([^%)]+)%)" :: "%(@([^%)]+)%)",

	STORED_KEYS = table.freeze {
		"^%a[%w_]*$",
		"^%$%a[%w_]*$",
		"^%.%a[%w_]*$",
		"^%$%.%a[%w_]*$",
	},
}
