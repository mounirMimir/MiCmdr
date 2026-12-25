--!strict
----- Shared -----
const Patterns = require("../../Constants/Patterns")
const Syntax = require("../../Constants/Syntax")
const Text = require("./Text")
const Tokenizer = require("./Tokenizer")

----- Types -----
const Core = require("../../Typedef/Core")
type Dispatcher = Core.Dispatcher

----- CONFIG -----
const Embedding = Syntax.Embedding
const Chaining = Syntax.Chaining
const DOLLAR_TOKEN = Syntax.Tokens.DOLLAR
const PIPE_TOKEN = Syntax.Tokens.PIPE
const BRACE_LENGTH = 1
const CAPTURED_INDEX = "$%1"

----- Helpers -----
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
	Hides every `$` in text that is already final (such as the output of an embed), so that the
	substitute scan does not treat it as a placeholder. Undone by `DecodeCommandEscape`.
]]
const function HideDollars(text: string): string
	return (string.gsub(text, Patterns.LITERAL_DOLLAR, DOLLAR_TOKEN))
end

--[[
	Removes the `{...}` type declarations after `$1`, `$2`, ... placeholders. Expects text from
	`EncodeCommandEscape`, so escaped dollars are left alone.
]]
const function StripDeclarations(encoded: string): string
	return (string.gsub(encoded, Embedding.SUBSTITUTE_STRIP_PATTERN, CAPTURED_INDEX))
end

--[[
	Replaces `$1`, `$2`, ... with `arguments`, quoted when needed so each stays one argument.
	The inserted values are not scanned again.
]]
const function InsertArguments(encoded: string, arguments: { string }): string
	const replacements: { [string]: string } = {}
	for index, argument in arguments do
		replacements[tostring(index)] = Text.QuoteIfNeeded(argument)
	end
	return (string.gsub(encoded, Embedding.SUBSTITUTE_PATTERN, replacements))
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

--[[ 
	Runs command strings: `a && b` chains, `||` pipes the previous output, `${cmd}` embeds
	a command's (quoted) output and `${{cmd}}` embeds it raw.
]]
const CommandString = {}

--[[
	Runs a full command line.

	The line is split on `&&` and the segments run in order (a segment does not wait for
	the previous one to succeed; failures are just error strings). Inside a segment, every
	`||` is replaced by the previous segment's output, quoted when needed.
	Embeds (`${cmd}`, `${{cmd}}`) are resolved by `RunEmbedded` before each segment runs.

	Pass values that come from somebody else through `arguments` instead of building them into
	`commandString`. They replace `$1`, `$2`, ... (and `$1{...}` alias declarations) only once the
	operators and embeds have been handled, so a value containing `&&`, `||` or `${...}` stays
	plain text. The same goes for the output inserted by `||`.

	Example:
	
		Run(dispatcher, "getname && say ||")
		--> runs `getname`, then runs `say "Bob Smith"` if getname returned `Bob Smith`

		Run(dispatcher, "say $1", { "hi && kill *" })
		--> runs `say "hi && kill *"`

	@param dispatcher The dispatcher used to evaluate and run each segment.
	@param commandString The raw command line, possibly containing `&&`, `||` and embeds.
	@param arguments The values of the `$1`, `$2`, ... placeholders, by position.
	@param piped The output that `||` stands for in the first segment (used for embeds).
	@return The output of the last segment (an empty string if the line was empty).
]]
function CommandString.Run(
	dispatcher: Dispatcher,
	commandString: string,
	arguments: { string }?,
	piped: string?
): string
	-- Declarations go first: their descriptions may contain operators.
	const template = if arguments then StripDeclarations(EncodeCommandEscape(commandString)) else commandString
	const encoded = Tokenizer.EncodeEscapedOperators(Text.ParseEscapeSequences(template))
	local output = piped or ""

	for _, command in string.split(encoded, Chaining.AND) do
		const marked = string.gsub(command, Chaining.PIPE, PIPE_TOKEN)
		output = dispatcher:EvaluateAndRun(CommandString.RunEmbedded(dispatcher, marked, arguments, output))
	end

	return output
end

--[[
	Resolves every embed in `text` and returns the text with each one replaced by its output.

	`${cmd}` runs `cmd` and pastes its output, quoted when needed so it stays one argument.
	`${{cmd}}` pastes the output raw. Each embedded command goes through `Run`, so it may
	contain `&&`, `||` and further embeds. Embeds run before the outer command, in text order.
	This function does not run the outer command; the caller does.

	When `arguments` is given, `$1`, `$2`, ... are then replaced as in `Run`.

	`\$` is hidden while scanning and restored as a plain `$`, so it never starts an embed.

	Note: results are keyed by the embed text, so the same embed written twice runs twice
	but both places receive the last result.

	Example:

		RunEmbedded(dispatcher, "kick ${getname}")    --> 'kick "Bob Smith"'

		RunEmbedded(dispatcher, "kick ${{getname}}")  --> 'kick Bob Smith'

	@param dispatcher The dispatcher used to run each embedded command.
	@param text Command text that may contain embeds.
	@param arguments The values of the `$1`, `$2`, ... placeholders, by position.
	@param piped The output that `||` stands for. Only set by `Run`, which marks each `||` first.
	@return The text with every embed and placeholder replaced.
]]
function CommandString.RunEmbedded(
	dispatcher: Dispatcher,
	text: string,
	arguments: { string }?,
	piped: string?
): string
	const escaped = EncodeCommandEscape(text)
	const encoded = if arguments then StripDeclarations(escaped) else escaped
	const results: { [string]: string } = {}

	for embed in string.gmatch(encoded, Embedding.EMBED_PATTERN) do
		local command = StripBraces(embed)
		local quote = true

		if string.match(command, Embedding.RAW_EMBED_PATTERN) then
			quote = false
			command = StripBraces(command)
		end

		const output = CommandString.Run(dispatcher, command, arguments, piped)
		results[embed] = HideDollars(if quote then Text.QuoteIfNeeded(output) else output)
	end

	-- Nothing inserted below is scanned for embeds again.
	const embedded = string.gsub(encoded, Embedding.EMBED_REPLACE_PATTERN, results)
	const withPipe = string.gsub(embedded, PIPE_TOKEN, {
		[PIPE_TOKEN] = HideDollars(Text.QuoteIfNeeded(piped or "")),
	})
	return DecodeCommandEscape(if arguments then InsertArguments(withPipe, arguments) else withPipe)
end

--[[
	Replaces `$1`, `$2`, ... (and `$1{...}` alias declarations) with `arguments`.

	Arguments are quoted when needed so they stay a single argument. The `{...}`
	type declaration after a placeholder is removed first, then each `$word` is looked up
	by its index. Placeholders with no matching argument (and non-numeric ones such as
	`$foo`) are left in the text, and `\$` yields a literal `$`.

	This only builds text. Do not pass the result to `Run` or `RunEmbedded` when the arguments
	come from somebody else: a value containing `&&` or `${...}` would run as a command. Pass the
	arguments to those functions instead.

	Example:

		Substitute("kick $1 $2{string}", { "Bob", "spam reason" })
		--> 'kick Bob "spam reason"'

	@param text The alias template containing `$1`, `$2`, ... placeholders.
	@param arguments The values to insert, by position.
	@return The template with the placeholders filled in.
]]
function CommandString.Substitute(text: string, arguments: { string }): string
	return DecodeCommandEscape(InsertArguments(StripDeclarations(EncodeCommandEscape(text)), arguments))
end

return table.freeze(CommandString)
