--!strict
----- Dependencies -----
const Patterns = require("../../Constants/Patterns")
const Syntax = require("../../Constants/Syntax")
const Limits = require("../../Constants/Limits")

----- Constants -----
const WHITESPACE_CLASS = "%s"
const ESCAPE_REPLACEMENTS = table.freeze({
	t = Syntax.Separators.TAB,
	n = Syntax.Separators.LINE,
})

----- Functions -----
const function HexToChar(value: string): string
	return utf8.char(tonumber(value, Limits.HEX_RADIX) :: number)
end

const Text = {}

--[[
	Removes leading and trailing whitespace.
]]
function Text.Trim(text: string): string
	const _, from = string.find(text, Patterns.LEADING_WHITESPACE)
	if from == #text then
		return ""
	end
	return string.match(text, Patterns.LAST_NON_WHITESPACE, (from or 0) + 1) or ""
end

function Text.IsBlank(text: string): boolean
	return string.match(text, Patterns.BLANK) ~= nil
end

function Text.HasWhitespace(text: string): boolean
	return string.find(text, Patterns.HAS_WHITESPACE) ~= nil
end

--[[
	Splits on every run of `separator`, which is a single pattern item (defaults to whitespace).
	Empty segments are dropped.
]]
function Text.SplitSimple(text: string, separator: string?): { string }
	const segments: { string } = {}
	for segment in string.gmatch(text, `([^{separator or WHITESPACE_CLASS}]+)`) do
		table.insert(segments, segment)
	end
	return segments
end

--[[
	Splits by the first delimiter found in `text`, falling back to the last delimiter.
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
]]
function Text.ParseEscapeSequences(text: string): string
	const expanded = string.gsub(text, Patterns.ESCAPE_SEQUENCE, ESCAPE_REPLACEMENTS)
	const unicode = string.gsub(expanded, Patterns.UNICODE_ESCAPE, HexToChar)
	return (string.gsub(unicode, Patterns.HEX_ESCAPE, HexToChar))
end

function Text.Quote(text: string): string
	return string.format(Limits.QUOTED_FORMAT, text)
end

--[[
	Quotes `text` when it would otherwise be split into several words.
]]
function Text.QuoteIfNeeded(text: string): string
	if text == "" or Text.HasWhitespace(text) then
		return Text.Quote(text)
	end
	return text
end

function Text.Capitalize(text: string): string
	return `{string.upper(string.sub(text, 1, 1))}{string.sub(text, 2)}`
end

--[[
	Replaces tab characters with spaces aligned to `tabWidth` columns.
]]
function Text.EmulateTabstops(text: string, tabWidth: number): string
	local column = 0
	const result: { string } = table.create(#text)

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

----- Return -----
return table.freeze(Text)
