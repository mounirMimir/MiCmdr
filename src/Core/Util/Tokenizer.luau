--!strict
-- Splits command text into arguments, respecting quotes and escapes.

----- Dependencies -----
const Patterns = require("../../Constants/Patterns")
const Syntax = require("../../Constants/Syntax")
const Limits = require("../../Constants/Limits")
const Text = require("./Text")

----- Constants -----
const Tokens = Syntax.Tokens
const Separators = Syntax.Separators
const WORD_SEPARATOR = Syntax.Separators.WORD
const EVEN = 2
const ANY_CHARACTER = "(.)"
const ESCAPE_EACH_CHARACTER = "%%%1"
const ANY_SINGLE_CHARACTER = "."
const PATTERN_ESCAPE = "%"

----- Functions -----
const function EncodeControlChars(text: string): string
	const escapes = string.gsub(text, Patterns.ESCAPED_BACKSLASH, Tokens.ESCAPE)
	const doubleQuotes = string.gsub(escapes, Patterns.ESCAPED_DOUBLE_QUOTE, Tokens.QUOTE)
	const singleQuotes = string.gsub(doubleQuotes, Patterns.ESCAPED_SINGLE_QUOTE, Tokens.SINGLE_QUOTE)
	return (string.gsub(singleQuotes, Patterns.ESCAPED_NEW_LINE, Tokens.NEW_LINE))
end

const function DecodeControlChars(text: string): string
	const escapes = string.gsub(text, Tokens.ESCAPE, Separators.BACKSLASH)
	const doubleQuotes = string.gsub(escapes, Tokens.QUOTE, Separators.DOUBLE_QUOTE)
	const singleQuotes = string.gsub(doubleQuotes, Tokens.SINGLE_QUOTE, Separators.SINGLE_QUOTE)
	return (string.gsub(singleQuotes, Tokens.NEW_LINE, Separators.LINE))
end

const function StripQuotes(text: string): string
	const withoutStart = string.gsub(text, Patterns.START_QUOTE, "")
	return (string.gsub(withoutStart, Patterns.END_QUOTE, ""))
end

const function EncodeCharacter(character: string): string
	return string.format(Limits.UNICODE_ESCAPE_FORMAT, string.byte(character))
end

const Tokenizer = {}

--[[
	Splits `text` into words. Quoted runs ('...' or "...") stay together, escaped quotes
	(\" and \') are kept literally and escape sequences are expanded.
]]
function Tokenizer.Split(text: string): { string }
	const segments: { string } = {}
	local buffer: string? = nil
	local quoteChar: string? = nil

	for rawSegment in string.gmatch(EncodeControlChars(text), Patterns.WORD) do
		const segment = Text.ParseEscapeSequences(rawSegment)
		const startsWithQuote = string.match(segment, Patterns.START_QUOTE)
		const endsWithQuote = string.match(segment, Patterns.END_QUOTE)
		const escapedQuotes = string.match(segment, Patterns.ESCAPED_QUOTE)
		const quoteIsUnescaped = escapedQuotes ~= nil and #escapedQuotes % EVEN == 0

		if startsWithQuote and not quoteChar and not endsWithQuote then
			buffer = segment
			quoteChar = startsWithQuote
		elseif buffer and endsWithQuote == quoteChar and quoteIsUnescaped then
			table.insert(segments, DecodeControlChars(StripQuotes(`{buffer}{WORD_SEPARATOR}{segment}`)))
			buffer = nil
			quoteChar = nil
		elseif buffer then
			buffer = `{buffer}{WORD_SEPARATOR}{segment}`
		else
			table.insert(segments, DecodeControlChars(StripQuotes(segment)))
		end
	end

	if buffer then
		table.insert(segments, DecodeControlChars(buffer))
	end

	return segments
end

--[[
	Joins every argument past `max` into the last one, so the final argument can contain spaces.
]]
function Tokenizer.MashExcessArguments(arguments: { string }, max: number): { string }
	const results: { string } = {}

	for index, argument in arguments do
		if index > max then
			results[max] = `{results[max] or ""}{WORD_SEPARATOR}{argument}`
		else
			results[index] = argument
		end
	end

	return results
end

--[[
	Turns an escaped chaining operator (e.g. `\&&`) into unicode escapes so it is not
	treated as an operator.
]]
function Tokenizer.EncodeEscapedOperator(text: string, operator: string): string
	const escapedFirst = `{PATTERN_ESCAPE}{string.sub(operator, 1, 1)}`
	const escapedOperator = string.gsub(operator, ANY_CHARACTER, ESCAPE_EACH_CHARACTER)

	return (
		string.gsub(text, `({escapedFirst}+)({escapedOperator})`, function(escapes: string, matched: string): string
			const literal = `{string.sub(escapes, 1, #escapes - 1)}{matched}`
			return (string.gsub(literal, ANY_SINGLE_CHARACTER, EncodeCharacter))
		end)
	)
end

function Tokenizer.EncodeEscapedOperators(text: string): string
	local encoded = text
	for _, operator in Syntax.Chaining.ESCAPABLE do
		encoded = Tokenizer.EncodeEscapedOperator(encoded, operator)
	end
	return encoded
end

----- Return -----
return table.freeze(Tokenizer)
