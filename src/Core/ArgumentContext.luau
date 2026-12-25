--!strict
-- One parsed argument of a command being evaluated. Everything is resolved up front in
-- `new`: the prefixed type, value operators (`.`, `*`, `**`, `?`, `?N`), list segments
-- and transformed values.

----- Shared -----
const Enums = require("../Enums")
const Messages = require("../Constants/Messages")
const Syntax = require("../Constants/Syntax")
const Text = require("./Util/Text")
const Log = require("./Util/Log")

----- Types -----
const Limits = require("../Constants/Limits")
const Core = require("../Typedef/Core")

type ArgumentContext = Core.ArgumentContext
type ArgumentDefinition = Core.ArgumentDefinition
type CommandContext = Core.CommandContext
type AnyType = Core.AnyType
type AutocompleteOptions = Core.AutocompleteOptions

type ResolvedType = {
	Type: AnyType,
	Value: string,
	Prefix: string,
}

type TransformResult = {
	RawSegments: { string },
	TransformedValues: { any },
	TextSegmentInProgress: string,
	FromAutocomplete: boolean,
}

----- CONFIG -----
const Operators = Syntax.ArgumentOperators
const LIST_SEPARATOR = Syntax.Separators.LIST
const ESCAPE_CHARACTER = Syntax.Separators.BACKSLASH
const PATTERN_ESCAPE = "%%"
const EMPTY_OPTIONS: AutocompleteOptions = table.freeze { IsPartial = nil }
const FIRST = 1

----- Helpers -----
const function UnescapeOperators(text: string): string
	local result = text
	for _, operatorPattern in Operators.ESCAPABLE_PATTERNS do
		const literal = string.gsub(operatorPattern, PATTERN_ESCAPE, "")
		result = string.gsub(result, `{ESCAPE_CHARACTER}{operatorPattern}`, literal)
	end
	return result
end

const function ResolvePrefixedType(baseType: AnyType, rawValue: string): ResolvedType
	local best: Core.PrefixEntry? = nil

	for _, entry in baseType.Prefixes do
		const prefix = entry.Prefix
		const matches = prefix ~= "" and string.sub(rawValue, 1, #prefix) == prefix
		if matches and (best == nil or #prefix > #best.Prefix) then
			best = entry
		end
	end

	if best then
		return {
			Type = best.Type,
			Value = string.sub(rawValue, #best.Prefix + 1),
			Prefix = best.Prefix,
		}
	end

	return {
		Type = baseType,
		Value = rawValue,
		Prefix = Syntax.TypePrefixes.NONE,
	}
end

const function GetDefaultAutocomplete(argumentType: AnyType, executor: Player): ({ string }, AutocompleteOptions)
	const autocomplete = argumentType.Autocomplete
	if not autocomplete then
		return {}, EMPTY_OPTIONS
	end

	const strings, options = autocomplete(argumentType.Transform("", executor))
	return table.clone(strings), options or EMPTY_OPTIONS
end

const function PickRandom(strings: { string }): string
	return strings[math.random(FIRST, #strings)]
end

-- Lists made by an operator such as `*` are as long as they need to be, unlike typed ones.
const function IsTooLong(segments: { string }, fromAutocomplete: boolean): boolean
	return not fromAutocomplete and #segments > Limits.MAX_LIST_SEGMENTS
end

-- Applies operator aliases and the value operators, returning the text to split.
const function ExpandOperators(argumentType: AnyType, executor: Player, rawValue: string): (string, boolean)
	local value = rawValue
	local fromAutocomplete = false

	const aliases = argumentType.OperatorAliases
	if aliases then
		value = aliases[value] or value
	end

	const default = argumentType.Default
	if value == Operators.ME and default then
		return default(executor), true
	end

	if value == Operators.RANDOM and argumentType.Autocomplete then
		const strings, options = GetDefaultAutocomplete(argumentType, executor)
		if not options.IsPartial and #strings > 0 then
			value = PickRandom(strings)
			fromAutocomplete = true
		end
	end

	if not argumentType.Listable or #rawValue == 0 then
		return value, fromAutocomplete
	end

	const randomCount = tonumber((string.match(value, Operators.RANDOM_COUNT_PATTERN)))
	if randomCount and randomCount > 0 then
		const remaining, options = GetDefaultAutocomplete(argumentType, executor)
		if not options.IsPartial and #remaining > 0 then
			const picked: { string } = {}
			for _ = 1, math.min(randomCount, #remaining) do
				const item = table.remove(remaining, math.random(FIRST, #remaining))
				if item then
					table.insert(picked, item)
				end
			end
			return table.concat(picked, LIST_SEPARATOR), true
		end
	elseif value == Operators.ALL or value == Operators.OTHERS then
		const strings, options = GetDefaultAutocomplete(argumentType, executor)
		if not options.IsPartial and #strings > 0 then
			if value == Operators.OTHERS and default then
				const own = default(executor)
				for index = #strings, 1, -1 do
					if strings[index] == own then
						table.remove(strings, index)
					end
				end
			end
			return table.concat(strings, LIST_SEPARATOR), true
		end
	end

	return value, fromAutocomplete
end

const function TransformValue(argumentType: AnyType, executor: Player, rawValue: string): TransformResult
	const expanded, fromAutocomplete = ExpandOperators(argumentType, executor, rawValue)
	const value = UnescapeOperators(expanded)

	if not argumentType.Listable then
		return {
			RawSegments = { value },
			TransformedValues = { argumentType.Transform(value, executor) },
			TextSegmentInProgress = rawValue,
			FromAutocomplete = fromAutocomplete,
		}
	end

	const segments = Text.SplitSimple(value, LIST_SEPARATOR)
	if #segments == 0 then
		table.insert(segments, "")
	end
	-- A trailing separator starts a new, empty segment so autocomplete moves on.
	if string.sub(value, -1) == LIST_SEPARATOR then
		table.insert(segments, "")
	end

	const result: TransformResult = {
		RawSegments = segments,
		TransformedValues = {},
		TextSegmentInProgress = segments[#segments],
		FromAutocomplete = fromAutocomplete,
	}
	-- `Validate` rejects these. Transforming them first would let one request stall the server.
	if IsTooLong(segments, fromAutocomplete) then
		return result
	end

	for index, segment in segments do
		result.TransformedValues[index] = argumentType.Transform(segment, executor)
	end
	return result
end

-- The empty segment after a trailing separator only exists for autocomplete. Most types match
-- everything with "", so using it as a value would add an arbitrary item to the list.
const function IsPlaceholderSegment(argument: ArgumentContext, index: number): boolean
	return argument.Type.Listable and argument.RawSegments[index] == ""
end

----- Methods -----
const function Validate(self: ArgumentContext, isFinal: boolean?): (boolean, string?)
	if IsTooLong(self.RawSegments, self.RawSegmentsAreAutocomplete) then
		return false, Messages.Feedback.TOO_MANY_VALUES
	end

	if #self.RawValue == 0 and not self.Required then
		return true, nil
	end

	const firstSegment = self.RawSegments[FIRST]
	if self.Required and (firstSegment == nil or #firstSegment == 0) then
		return false, Messages.Feedback.ARGUMENT_REQUIRED
	end

	const validate = self.Type.Validate
	const validateOnce = self.Type.ValidateOnce

	-- Counted by segment: text that is not a number transforms to nil, which iterating over the
	-- values would skip.
	for index = FIRST, #self.RawSegments do
		if IsPlaceholderSegment(self, index) then
			continue
		end

		const transformed = self.TransformedValues[index]
		if validate then
			const valid, reason = validate(transformed)
			if not valid then
				return false, reason or Messages.Feedback.DEFAULT_VALIDATION_ERROR
			end
		end

		if isFinal and validateOnce then
			const valid, reason = validateOnce(transformed)
			if not valid then
				return false, reason or Messages.Feedback.DEFAULT_VALIDATION_ERROR
			end
		end
	end

	return true, nil
end

const function GetAutocomplete(self: ArgumentContext): ({ string }, AutocompleteOptions)
	const autocomplete = self.Type.Autocomplete
	if not autocomplete or IsTooLong(self.RawSegments, self.RawSegmentsAreAutocomplete) then
		return {}, EMPTY_OPTIONS
	end

	const strings, options = autocomplete(self.TransformedValues[#self.TransformedValues])
	return strings, options or EMPTY_OPTIONS
end

const function GetTransformedValue(self: ArgumentContext, segment: number): any
	return self.TransformedValues[segment]
end

const function GetValue(self: ArgumentContext): any
	const definition = self.Definition
	-- An empty optional argument counts as omitted, as in `Validate`, which skips it. Its value
	-- was never validated, so it must not reach `Parse`. `Default` is nil for optional arguments.
	if #self.RawValue == 0 and not self.Required then
		return definition.Default
	end

	if not self.Type.Listable then
		return self.Type.Parse(self.TransformedValues[FIRST])
	end

	const seen: { [any]: true } = {}
	const values: { any } = {}

	for index, transformed in self.TransformedValues do
		if IsPlaceholderSegment(self, index) then
			continue
		end

		const parsed = self.Type.Parse(transformed)
		if typeof(parsed) ~= "table" then
			return Log.Fail(Messages.Errors.LISTABLE_PARSE_TABLE(self.Type.Name), 1)
		end

		for _, value in parsed do
			if not seen[value] then
				seen[value] = true
				table.insert(values, value)
			end
		end
	end

	return values
end

----- Class -----
const function NewArgumentContext(
	command: CommandContext,
	definition: ArgumentDefinition,
	rawValue: string
): ArgumentContext
	const resolved = ResolvePrefixedType(definition.Type, rawValue)
	const result = TransformValue(resolved.Type, command.Executor, resolved.Value)

	const self: ArgumentContext = {
		Command = command,
		Definition = definition,
		Type = resolved.Type,
		Name = definition.Name,
		Description = definition.Description,
		Required = definition.Kind == Enums.ArgumentKind.Required,
		Executor = command.Executor,
		RawValue = resolved.Value,
		Prefix = resolved.Prefix,
		RawSegments = result.RawSegments,
		TransformedValues = result.TransformedValues,
		TextSegmentInProgress = result.TextSegmentInProgress,
		RawSegmentsAreAutocomplete = result.FromAutocomplete,

		Validate = Validate,
		GetAutocomplete = GetAutocomplete,
		GetTransformedValue = GetTransformedValue,
		GetValue = GetValue,
	}

	return self
end

const ArgumentContextClass: Core.ArgumentContextClass = {
	new = NewArgumentContext,
}

----- Return -----
return ArgumentContextClass
