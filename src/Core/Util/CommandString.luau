--!strict
--- Typedef ---
const Core = require("../../Typedef/Core")
type Dispatcher = Core.Dispatcher

--- Dependencies ---
const Patterns = require("../../Constants/Patterns")
const Syntax = require("../../Constants/Syntax")
const Text = require("./Text")
const Tokenizer = require("./Tokenizer")

--- Constants ---
const Embedding = Syntax.Embedding
const Chaining = Syntax.Chaining
const DOLLAR_TOKEN = Syntax.Tokens.DOLLAR
const BRACE_LENGTH = 1
const CAPTURED_INDEX = "$%1"

--- Functions ---

--[[
	Hides escaped dollar signs (`\$`) behind a placeholder token so that the embed and
	substitute scans do not treat them as the start of `${...}` or `$1`.

	Pair it with `DecodeCommandEscape`, which turns the token back into a plain `$`
	(the backslash is consumed). Always decode after the scan is finished.

	Example:

		EncodeCommandEscape(`say \$5 and ${getname}`)
		--> "say ___!MICMDR_DOLLAR!___5 and ${getname}"

	@param text The raw command text, possibly containing `\$`.
	@return The same text with every `\$` replaced by `DOLLAR_TOKEN`.
]]
const function EncodeCommandEscape(text: string): string
	return (string.gsub(text, Patterns.ESCAPED_DOLLAR, DOLLAR_TOKEN))
end

--[[
	Restores the plain `$` that `EncodeCommandEscape` hid behind `DOLLAR_TOKEN`.

	The backslash of the original `\$` is gone by this point, so `\$5` ends up as `$5`.
	Call it only after the embed or substitute scan is finished; decoding earlier would
	expose the dollar to that scan again.

	Example:

		DecodeCommandEscape("say ___!MICMDR_DOLLAR!___5")
		--> "say $5"

	@param text Text that may contain `DOLLAR_TOKEN`.
	@return The same text with every `DOLLAR_TOKEN` replaced by `$`.
]]
const function DecodeCommandEscape(text: string): string
	return (string.gsub(text, DOLLAR_TOKEN, Embedding.EMBED))
end

--[[
	Makes `output` safe to use as a gsub replacement string.

	Two characters are escaped:
	  `%` becomes `%%`, because `%` is special in a replacement string (gsub turns `%%` back into `%`).
	  `$` becomes `\x24`, so that piped output can never start a `${...}` embed. The tokenizer
	  expands `\x24` back into `$` when it splits the final command text.

	Example:

		EncodeReplacement("50% of $5")
		--> "50%% of \x245"

	@param output The previous command's output.
	@return The escaped text, ready to be used as a replacement string.
]]
const function EncodeReplacement(output: string): string
	const withoutDollars = string.gsub(output, Patterns.LITERAL_DOLLAR, Embedding.ESCAPED_DOLLAR)
	return (string.gsub(withoutDollars, Patterns.LITERAL_PERCENT, Patterns.ESCAPED_PERCENT))
end

--[[
	Removes the first and last character of `text`, which for an embed capture are the
	surrounding `{` and `}`.

	It does not verify that those characters are braces; the `%b{}` pattern that produced
	the capture already guarantees it. Called twice on a raw embed (`${{cmd}}`).

	Example:

		StripBraces("{getname}")   --> "getname"

		StripBraces("{{getname}}") --> "{getname}"

	@param text A string wrapped in a pair of braces.
	@return The text without its first and last character.
]]
const function StripBraces(text: string): string
	return string.sub(text, 1 + BRACE_LENGTH, #text - BRACE_LENGTH)
end

----- CommandString -----
const CommandString = {}

--[[
	Runs a full command line.

	The line is split on `&&` and the segments run in order (a segment does not wait for
	the previous one to succeed; failures are just error strings). Inside a segment, every
	`||` is replaced by the previous segment's output, quoted when it contains whitespace.
	Embeds (`${cmd}`, `${{cmd}}`) are resolved by `RunEmbedded` before each segment runs.

	Example:
	
		Run(dispatcher, "getname && say ||")
		--> runs `getname`, then runs `say "Bob Smith"` if getname returned `Bob Smith`

	@param dispatcher The dispatcher used to evaluate and run each segment.
	@param commandString The raw command line, possibly containing `&&`, `||` and embeds.
	@return The output of the last segment (an empty string if the line was empty).
]]
function CommandString.Run(dispatcher: Dispatcher, commandString: string): string
	const encoded = Tokenizer.EncodeEscapedOperators(Text.ParseEscapeSequences(commandString))
	local output = ""

	for _, command in string.split(encoded, Chaining.AND) do
		const replacement = EncodeReplacement(output)
		const piped = string.gsub(
			command,
			Chaining.PIPE,
			if Text.HasWhitespace(output) then Text.Quote(replacement) else replacement
		)
		output = dispatcher:EvaluateAndRun(CommandString.RunEmbedded(dispatcher, piped))
	end

	return output
end

--[[
	Resolves every embed in `text` and returns the text with each one replaced by its output.

	`${cmd}` runs `cmd` and pastes its output, quoted when it is empty or contains whitespace.
	`${{cmd}}` pastes the output raw. Each embedded command goes through `Run`, so it may
	contain `&&`, `||` and further embeds. Embeds run before the outer command, in text order.
	This function does not run the outer command; the caller does.

	`\$` is hidden while scanning and restored as a plain `$`, so it never starts an embed.

	Note: results are keyed by the embed text, so the same embed written twice runs twice
	but both places receive the last result.

	Example:

		RunEmbedded(dispatcher, "kick ${getname}")    --> 'kick "Bob Smith"'

		RunEmbedded(dispatcher, "kick ${{getname}}")  --> 'kick Bob Smith'

	@param dispatcher The dispatcher used to run each embedded command.
	@param text Command text that may contain embeds.
	@return The text with every embed replaced by its output.
]]
function CommandString.RunEmbedded(dispatcher: Dispatcher, text: string): string
	const encoded = EncodeCommandEscape(text)
	const results: { [string]: string } = {}

	for embed in string.gmatch(encoded, Embedding.EMBED_PATTERN) do
		local command = StripBraces(embed)
		local quote = true

		if string.match(command, Embedding.RAW_EMBED_PATTERN) then
			quote = false
			command = StripBraces(command)
		end

		const output = CommandString.Run(dispatcher, command)
		results[embed] = if quote then Text.QuoteIfNeeded(output) else output
	end

	return DecodeCommandEscape((string.gsub(encoded, Embedding.EMBED_REPLACE_PATTERN, results)))
end

--[[
	Replaces `$1`, `$2`, ... (and `$1{...}` alias declarations) with `arguments`.

	Arguments containing whitespace are quoted so they stay a single argument. The `{...}`
	type declaration after a placeholder is removed first, then each `$word` is looked up
	by its index. Placeholders with no matching argument (and non-numeric ones such as
	`$foo`) are left in the text, and `\$` yields a literal `$`.

	This only builds text; the caller runs it. Argument values are inserted verbatim, so a
	value containing `${...}` will be treated as an embed if the result is later passed
	through `RunEmbedded` or `Run`.

	Example:

		Substitute("kick $1 $2{string}", { "Bob", "spam reason" })
		--> 'kick Bob "spam reason"'

	@param text The alias template containing `$1`, `$2`, ... placeholders.
	@param arguments The values to insert, by position.
	@return The template with the placeholders filled in.
]]
function CommandString.Substitute(text: string, arguments: { string }): string
	const replacements: { [string]: string } = {}
	for index, argument in arguments do
		replacements[tostring(index)] = if Text.HasWhitespace(argument) then Text.Quote(argument) else argument
	end

	const encoded = EncodeCommandEscape(text)
	const stripped = string.gsub(encoded, Embedding.SUBSTITUTE_STRIP_PATTERN, CAPTURED_INDEX)
	return DecodeCommandEscape((string.gsub(stripped, Embedding.SUBSTITUTE_PATTERN, replacements)))
end

--[[ 
	Runs command strings: `a && b` chains, `||` pipes the previous output, `${cmd}` embeds
	a command's (quoted) output and `${{cmd}}` embeds it raw.
]]
return table.freeze(CommandString)
