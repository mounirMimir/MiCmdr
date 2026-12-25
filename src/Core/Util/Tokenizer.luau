--!strict
-- Splits command text into arguments, respecting quotes and escapes.

----- Shared -----
const PATTERNS = require("../../Constants/Patterns")
const Syntax = require("../../Constants/Syntax")
const Limits = require("../../Constants/Limits")
const Text = require("./Text")

----- CONFIG -----
const ANY_CHARACTER: "(.)" = "(.)"
const ESCAPE_EACH_CHARACTER: "%%%1" = "%%%1"
const ANY_SINGLE_CHARACTER: "." = "."
const PATTERN_ESCAPE: "%" = "%"

const PATTERN_ESCAPED_BACKSLASH = PATTERNS.ESCAPED_BACKSLASH
const PATTERN_ESCAPED_DOUBLE_QUOTE = PATTERNS.ESCAPED_DOUBLE_QUOTE
const PATTERN_ESCAPED_SINGLE_QUOTE = PATTERNS.ESCAPED_SINGLE_QUOTE
const PATTERN_ESCAPED_NEW_LINE = PATTERNS.ESCAPED_NEW_LINE
const PATTERN_START_QUOTE = PATTERNS.START_QUOTE
const PATTERN_END_QUOTE = PATTERNS.END_QUOTE
const PATTERN_ESCAPED_QUOTE = PATTERNS.ESCAPED_QUOTE
const PATTERN_WORD = PATTERNS.WORD

const TOKENS = Syntax.Tokens
const TOKEN_ESCAPE = TOKENS.ESCAPE
const TOKEN_QUOTE = TOKENS.QUOTE
const TOKEN_SINGLE_QUOTE = TOKENS.SINGLE_QUOTE
const TOKEN_NEW_LINE = TOKENS.NEW_LINE

const SEPARATORS = Syntax.Separators
const SEPARATOR_WORD = SEPARATORS.WORD
const SEPARATOR_BACKSLASH = SEPARATORS.BACKSLASH
const SEPARATOR_DOUBLE_QUOTE = SEPARATORS.DOUBLE_QUOTE
const SEPARATOR_SINGLE_QUOTE = SEPARATORS.SINGLE_QUOTE
const SEPARATOR_LINE = SEPARATORS.LINE

const LIMIT_UNICODE_ESCAPE_FORMAT = Limits.UNICODE_ESCAPE_FORMAT

const gsub: (string, string, ((...string) -> string) | string | { [string]: string }, number?) -> (string, number) =
	string.gsub

----- Helpers -----
--[[
	Replaces escaped characters with placeholder tokens so the quote scanning in `Split` does
	not mistake them for real quotes: `\\`, `\"`, `\'` and backslash-newline (in that order).

	The backslash pair must be replaced first, so that in `\\"` the backslashes are used up
	before the quote can be paired with one of them. Pair it with `DecodeControlChars`, which
	turns the tokens back into the plain characters (the escaping backslash is dropped).

	Example:

		EncodeControlChars(`say \"hi\" there`) --> "say ___!MICMDR_QUOTE!___hi___!MICMDR_QUOTE!___ there"
]]
const function EncodeControlChars(text: string): string
	const escapes = gsub(text, PATTERN_ESCAPED_BACKSLASH, TOKEN_ESCAPE)
	const doubleQuotes = gsub(escapes, PATTERN_ESCAPED_DOUBLE_QUOTE, TOKEN_QUOTE)
	const singleQuotes = gsub(doubleQuotes, PATTERN_ESCAPED_SINGLE_QUOTE, TOKEN_SINGLE_QUOTE)
	return (gsub(singleQuotes, PATTERN_ESCAPED_NEW_LINE, TOKEN_NEW_LINE))
end

--[[
	Reverses `EncodeControlChars`: replaces the placeholder tokens with the plain characters
	they stand for. The escaping backslash is not restored, so `\"` ends up as `"` and `\\`
	as a single `\`.

	The steps are independent (the tokens do not overlap), so their order does not matter.
	Call it after `StripQuotes`, otherwise a quote the user escaped would be stripped like a
	real one. Text that literally contains a token is decoded too.

	Example:

		DecodeControlChars("say ___!MICMDR_QUOTE!___hi___!MICMDR_QUOTE!___") --> 'say "hi"'
]]
const function DecodeControlChars(text: string): string
	const escapes = gsub(text, TOKEN_ESCAPE, SEPARATOR_BACKSLASH)
	const doubleQuotes = gsub(escapes, TOKEN_QUOTE, SEPARATOR_DOUBLE_QUOTE)
	const singleQuotes = gsub(doubleQuotes, TOKEN_SINGLE_QUOTE, SEPARATOR_SINGLE_QUOTE)
	return (gsub(singleQuotes, TOKEN_NEW_LINE, SEPARATOR_LINE))
end

--[[
	Removes one quote character (' or ") from the start of `text` and one from the end, if
	present. The two ends are handled independently: the quotes do not have to match, and
	only one is removed per end. Quotes in the middle are untouched.

	Escaped quotes are already placeholder tokens when this runs, so they are not removed;
	call it before `DecodeControlChars`.

	Example:

		StripQuotes('"hello world"') --> "hello world"
		StripQuotes('say "x"')       --> 'say "x'
]]
const function StripQuotes(text: string): string
	const withoutStart = gsub(text, PATTERN_START_QUOTE, "")
	return (gsub(withoutStart, PATTERN_END_QUOTE, ""))
end

--[[
	Returns `character` written as a `\uXXXX` escape (its code in four lowercase hex digits),
	e.g. "&" -> "\u0026". Used to hide operator characters from the chaining split;
	`Text.ParseEscapeSequences` turns it back into the character.

	Works on a single byte only: the first byte of a multi-byte character would be encoded
	alone, and an empty string raises an error. It is only called with ASCII operator characters.

	Example:

		EncodeCharacter("&") --> "\u0026"
]]
const function EncodeCharacter(character: string): string
	return string.format(LIMIT_UNICODE_ESCAPE_FORMAT, string.byte(character))
end

--[[
	Tokenizer: turns the text a player types into a list of arguments.

	`Split` cuts a command into words, keeping quoted text together and expanding escapes.
	`MashExcessArguments` joins extra words into the last argument. `EncodeEscapedOperators`
	lets `&&`, `||` and `;` be typed as plain text (repeat the first character: `&&&` is a
	literal `&&`).
]]
const Tokenizer = {}

--[[
	Splits `text` into arguments. Words are separated by single spaces. A quoted section
	('...' or "...") stays together as one argument with its outer quotes removed; it opens
	on a word that starts with a quote (and does not end with the same one) and closes on a word that
	ends with the same kind of unescaped quote. Escaped quotes, backslashes and line breaks
	(`\"`, `\'`, `\\`, backslash-newline) become the plain character, and `\t`, `\n`,
	`\uXXXX` and `\xXX` escapes are expanded.

	Notes: only the space character separates words; runs of spaces inside quotes collapse to
	one; an unclosed quote keeps its quote character and swallows the rest of the text, except
	that a quote with nothing after it is an empty argument.

	Example:

		Tokenizer.Split('say "hello world" ok') --> { "say", "hello world", "ok" }

	@param text The raw command text.
	@return The arguments, in order.
]]
function Tokenizer.Split(text: string): { string }
	const segments: { string } = {}
	-- Words of the open quote, joined once at the end: appending to a string copies it every time.
	local buffer: { string }? = nil
	local quoteChar: string? = nil

	for rawSegment in string.gmatch(EncodeControlChars(text), PATTERN_WORD) do
		const segment = Text.ParseEscapeSequences(rawSegment)
		const startsWithQuote = string.match(segment, PATTERN_START_QUOTE)
		const endsWithQuote = string.match(segment, PATTERN_END_QUOTE)
		const escapedQuotes = string.match(segment, PATTERN_ESCAPED_QUOTE)
		const quoteIsUnescaped = escapedQuotes ~= nil and #escapedQuotes % 2 == 0
		-- The quoted text starts with a space, so the quote is a word of its own.
		const isLoneQuote = segment == startsWithQuote

		if startsWithQuote and not quoteChar and (isLoneQuote or endsWithQuote ~= startsWithQuote) then
			buffer = { segment }
			quoteChar = startsWithQuote
		elseif buffer and endsWithQuote == quoteChar and quoteIsUnescaped then
			table.insert(buffer, segment)
			table.insert(segments, DecodeControlChars(StripQuotes(table.concat(buffer, SEPARATOR_WORD))))
			buffer = nil
			quoteChar = nil
		elseif buffer then
			table.insert(buffer, segment)
		else
			table.insert(segments, DecodeControlChars(StripQuotes(segment)))
		end
	end

	if buffer then
		const rest = table.concat(buffer, SEPARATOR_WORD)
		table.insert(segments, if rest == quoteChar then "" else DecodeControlChars(rest))
	end

	return segments
end

--[[
	Joins every argument past `max` into the last one, so the final argument can contain spaces.

	Arguments up to `max` are copied unchanged; later ones are appended to slot `max`, separated
	by a single space (the original spacing and quotes are already gone after `Split`). Returns a
	new list and does not modify `arguments`. With `max` below 1 there is no slot to join into, so
	the extras are dropped from the result.

	Example:

		Tokenizer.MashExcessArguments({ "Bob", "being", "very", "rude" }, 2)
		--> { "Bob", "being very rude" }

	@param arguments The arguments from `Split`, without the command name.
	@param max How many arguments the command declares.
	@return The arguments, with any excess joined into the last one.
]]
function Tokenizer.MashExcessArguments(arguments: { string }, max: number): { string }
	if #arguments <= max then
		return table.clone(arguments)
	end
	if max < 1 then
		return {}
	end

	const results = table.move(arguments, 1, max - 1, 1, {})
	results[max] = table.concat(arguments, SEPARATOR_WORD, max)
	return results
end

--[[
	Rewrites an "escaped" chaining operator as `\uXXXX` text so it is not treated as an
	operator. An escaped operator is the operator with its first character repeated once more:
	for `&&`, `&&&` becomes a literal `&&` (N characters become N - 1), and for `;`, `;;`
	becomes a literal `;`. A plain operator is left unchanged, and a backslash does not
	escape anything. The `\uXXXX` text is expanded back into characters by `Split`.

	Example:

		Tokenizer.EncodeEscapedOperator("a &&& b", "&&") --> "a \u0026\u0026 b"

	@param text The command text.
	@param operator The chaining operator to look for (for example `&&`).
	@return The text with escaped operators hidden.
]]
function Tokenizer.EncodeEscapedOperator(text: string, operator: string): string
	const escapedFirst = `{PATTERN_ESCAPE}{string.sub(operator, 1, 1)}`
	const escapedOperator = gsub(operator, ANY_CHARACTER, ESCAPE_EACH_CHARACTER)

	return (
		gsub(text, `({escapedFirst}+)({escapedOperator})`, function(escapes: string, matched: string): string
			const literal = `{string.sub(escapes, 1, #escapes - 1)}{matched}`
			return (gsub(literal, ANY_SINGLE_CHARACTER, EncodeCharacter))
		end)
	)
end

--[[
	Hides escaped chaining operators for every operator in `Syntax.Chaining.ESCAPABLE`
	(`&&`, `||`, `;`) by applying `EncodeEscapedOperator` for each in turn. Plain operators
	are left unchanged. The passes are independent, so their order does not matter.

	Example:

		Tokenizer.EncodeEscapedOperators("a &&& b ||| c") --> "a \u0026\u0026 b \u007c\u007c c"

	@param text The command text.
	@return The text with escaped operators written as `\uXXXX` escapes.
]]
function Tokenizer.EncodeEscapedOperators(text: string): string
	local encoded = text
	for _, operator in Syntax.Chaining.ESCAPABLE do
		encoded = Tokenizer.EncodeEscapedOperator(encoded, operator)
	end
	return encoded
end

----- Return -----
return table.freeze(Tokenizer)
