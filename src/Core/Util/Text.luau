--!strict
----- Shared -----
const Patterns = require("../../Constants/Patterns")
const Syntax = require("../../Constants/Syntax")
const Limits = require("../../Constants/Limits")

----- CONFIG -----
const WHITESPACE_CLASS = "%s"
const ESCAPE_REPLACEMENTS = {
	["t"] = Syntax.Separators.TAB,
	["n"] = Syntax.Separators.LINE,
}
const RICH_TEXT_ENTITIES = {
	["&"] = "&amp;",
	["<"] = "&lt;",
	[">"] = "&gt;",
	['"'] = "&quot;",
	["'"] = "&apos;",
}

----- Helpers -----
--[[
	Converts the hex digits of an escape sequence into the character they stand for, e.g.
	"41" -> "A", "00e9" -> "é". Used as the `gsub` replacement for `\uXXXX` and `\xXX`, which
	pass it only the captured digits.

	The escape patterns only match real hex digits, so the `assert` should never fire; it
	narrows `tonumber`'s `number?` to `number` for the type checker and fails loudly if that
	assumption is ever broken. Code points above 127 produce several bytes.

	Example:

		HexToChar("41")   --> "A"
		HexToChar("0026") --> "&"

	@param value Hexadecimal digits (no `\u` or `\x` prefix).
	@return The UTF-8 character for that code point.
]]
const function HexToChar(value: string): string
	return utf8.char(assert(tonumber(value, Limits.HEX_RADIX)))
end

--[[
	String helpers used across MiCmdr: whitespace checks and trimming (`IsBlank`,
	`HasWhitespace`, `Trim`), splitting (`SplitSimple`, `SplitPrioritized`), escape handling and
	quoting (`ParseEscapeSequences`, `Quote`, `QuoteIfNeeded`) and display helpers
	(`Capitalize`, `EscapeRichText`, `EmulateTabstops`).

	Pure functions: no state, no Roblox services, no side effects. `Quote` is the counterpart of
	`Tokenizer.Split`, which reads quoted arguments back.
]]
const Text = {}

--[[
	Removes leading and trailing whitespace. Whitespace inside the text is kept.

	Finds where the leading whitespace ends, then matches up to the last non-whitespace
	character from there. Returns "" for empty or whitespace-only text. Whitespace means
	Lua's `%s` (space, tab, newline, carriage return, ...); a non-breaking space is not
	whitespace here.

	Example:

		Text.Trim("  hi there  ") --> "hi there"

	@param text The text to trim.
	@return The trimmed text.
]]
function Text.Trim(text: string): string
	const _, from = string.find(text, Patterns.LEADING_WHITESPACE)
	if from == #text then
		return ""
	end
	return string.match(text, Patterns.LAST_NON_WHITESPACE, (from or 0) + 1) or ""
end

--[[
	Returns true when `text` is empty or contains only whitespace.

	Example:

		Text.IsBlank("   ") --> true
		Text.IsBlank(" a ") --> false
]]
function Text.IsBlank(text: string): boolean
	return string.match(text, Patterns.BLANK) ~= nil
end

--[[
	Returns true when `text` contains at least one whitespace character.

	Example:

		Text.HasWhitespace("a b") --> true
		Text.HasWhitespace("ab")  --> false
]]
function Text.HasWhitespace(text: string): boolean
	return string.find(text, Patterns.HAS_WHITESPACE) ~= nil
end

--[[
	Splits `text` into the runs of characters that are not separators. Empty pieces are
	skipped, so repeated, leading or trailing separators produce nothing.

	`separator` is used as the body of a character class (`[^...]`): every character in it is
	a separator on its own (", " splits on commas and spaces), and class syntax such as `%d`
	works. It is not escaped, so pass only fixed, simple separators; an empty string or a lone
	`%` raises a "malformed pattern" error. Defaults to whitespace. Does not understand quotes.

	Example:

		Text.SplitSimple("a,,b", ",")  --> { "a", "b" }
		Text.SplitSimple("a  b\tc")    --> { "a", "b", "c" }

	@param text The text to split.
	@param separator Separator characters (default: whitespace).
	@return The non-empty pieces, in order.
]]
function Text.SplitSimple(text: string, separator: string?): { string }
	const segments: { string } = {}
	for segment in string.gmatch(text, `([^{separator or WHITESPACE_CLASS}]+)`) do
		table.insert(segments, segment)
	end
	return segments
end

--[[
	Splits `text` using the first delimiter in `delimiters` that appears in it; the order of
	the list is the priority. The last delimiter is the fallback and is used even when it does
	not appear. Only the chosen delimiter splits, so mixed text keeps the other separators
	inside its pieces. Returns {} when `delimiters` is empty.

	Delimiters are used both as a `string.find` pattern and as the body of a character class
	in `Text.SplitSimple`, so they must be valid and mean the same in both (like "," or "%s").

	Example:

		Text.SplitPrioritized("1,2,3", { ",", "%s" }) --> { "1", "2", "3" }
		Text.SplitPrioritized("1 2 3", { ",", "%s" }) --> { "1", "2", "3" }
		Text.SplitPrioritized("1, 2 3", { ",", "%s" }) --> { "1", " 2 3" }

	@param text The text to split.
	@param delimiters Separator characters in priority order.
	@return The non-empty pieces, in order.
]]
function Text.SplitPrioritized(text: string, delimiters: { string }): { string }
	for index, delimiter in delimiters do
		if string.find(text, delimiter) or index == #delimiters then
			return Text.SplitSimple(text, delimiter)
		end
	end
	return {}
end

--[[
	Expands `\t`, `\n`, `\uXXXX` and `\xXX` escapes.

	Runs three passes in order (`\t`/`\n`, then `\uXXXX`, then `\xXX`), each on the result of
	the previous one. Other backslash pairs, and a trailing backslash, are left unchanged.
	An escaped backslash (`\\`) only protects `\t` and `\n`: `\\x41` becomes `\A`, because the
	`\x` pass does not treat `\\` specially.

	Example:

		Text.ParseEscapeSequences("a\tb")   --> "a", a tab, "b"
		Text.ParseEscapeSequences("\u0041") --> "A"

	@param text Text that may contain escape sequences.
	@return The text with the escapes replaced by the characters they stand for.
]]
function Text.ParseEscapeSequences(text: string): string
	const expanded = string.gsub(text, Patterns.ESCAPE_SEQUENCE, ESCAPE_REPLACEMENTS)
	const unicode = string.gsub(expanded, Patterns.UNICODE_ESCAPE, HexToChar)
	return (string.gsub(unicode, Patterns.HEX_ESCAPE, HexToChar))
end

--[[
	Wraps `text` in double quotes with `%q`, escaping `"`, `\` and newlines so that
	`Tokenizer.Split` reads it back as a single argument.

	Example:

		Text.Quote('say "hi"') --> "say \"hi\""

	@param text The text to quote.
	@return The quoted text.
]]
function Text.Quote(text: string): string
	return string.format(Limits.QUOTED_FORMAT, text)
end

--[[
	Quotes `text` when `Tokenizer.Split` would otherwise not read it back as that one argument.

	Empty text, text containing whitespace or backslashes and text that starts or ends with a
	quote are quoted with `Text.Quote`; anything else is returned unchanged.

	Example:

		Text.QuoteIfNeeded("a b") --> "\"a b\""
		Text.QuoteIfNeeded("hi")  --> "hi"
]]
function Text.QuoteIfNeeded(text: string): string
	const isSplitAsIs = text ~= ""
		and not string.find(text, Patterns.WHITESPACE_OR_BACKSLASH)
		and not string.find(text, Patterns.START_QUOTE)
		and not string.find(text, Patterns.END_QUOTE)
	return if isSplitAsIs then text else Text.Quote(text)
end

--[[
	Upper-cases the first character and leaves the rest unchanged. Only plain ASCII letters
	are affected, and empty text returns "".

	Example:

		Text.Capitalize("kick") --> "Kick"
]]
function Text.Capitalize(text: string): string
	return `{string.upper(string.sub(text, 1, 1))}{string.sub(text, 2)}`
end

--[[
	Escapes the characters rich text treats as markup, so `text` is displayed exactly as written.

	Example:

		Text.EscapeRichText("5 < 6") --> "5 &lt; 6"
]]
function Text.EscapeRichText(text: string): string
	return (string.gsub(text, Patterns.RICH_TEXT_SPECIAL, RICH_TEXT_ENTITIES))
end

--[[
	Replaces tab characters with spaces aligned to `tabWidth` columns.

	Tracks the current column: a tab adds enough spaces to reach the next multiple of
	`tabWidth` (a full `tabWidth` when already on a tab stop), a newline resets the column,
	and a carriage return is ignored. Columns are counted in bytes, so non-ASCII characters
	before a tab misalign it. `tabWidth` must be at least 1.

	Example:

		Text.EmulateTabstops("ab\tc", 4) --> "ab  c"

	@param text The text, possibly containing tabs and newlines.
	@param tabWidth The tab stop spacing, in columns.
	@return The text with every tab replaced by spaces.
]]
function Text.EmulateTabstops(text: string, tabWidth: number): string
	local column = 0
	const result = table.create(#text, "")

	for index = 1, #text do
		const character = string.sub(text, index, index)

		if character == Syntax.Separators.TAB then
			const spaces = tabWidth - column % tabWidth
			table.insert(result, string.rep(Syntax.Separators.WORD, spaces))
			column += spaces
		else
			table.insert(result, character)
			if character == Syntax.Separators.LINE then
				column = 0
			elseif character ~= Syntax.Separators.CARRIAGE_RETURN then
				column += 1
			end
		end
	end

	return table.concat(result)
end

return table.freeze(Text)
