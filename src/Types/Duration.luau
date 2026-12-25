--!strict
-- Durations such as `1d6h`, `30m` or `10s`, parsed to seconds.

----- Shared -----
const Type = require("../Core/Type")
const Fuzzy = require("../Core/Util/Fuzzy")
const Log = require("../Core/Util/Log")
const Limits = require("../Constants/Limits")
const Messages = require("../Constants/Messages")

----- Types -----
const Core = require("../Typedef/Core")
type TypeDefinition<T, P> = Core.TypeDefinition<T, P>
type AutocompleteOptions = Core.AutocompleteOptions

type Unit = {
	read Name: string,
	read Seconds: number,
}

type DurationValue = {
	read Text: string,
	read Seconds: number?,
	read LastNumber: number?,
	read MissingUnit: boolean,
}

----- CONFIG -----
const UNVALIDATED = Log.Format(Messages.Errors.UNVALIDATED_PARSE "duration")
const UNITS: { read Unit } = table.freeze {
	{ Name = "Years", Seconds = Limits.SECONDS_PER_YEAR },
	{ Name = "Months", Seconds = Limits.SECONDS_PER_MONTH },
	{ Name = "Weeks", Seconds = Limits.SECONDS_PER_WEEK },
	{ Name = "Days", Seconds = Limits.SECONDS_PER_DAY },
	{ Name = "Hours", Seconds = Limits.SECONDS_PER_HOUR },
	{ Name = "Minutes", Seconds = Limits.SECONDS_PER_MINUTE },
	{ Name = "Seconds", Seconds = 1 },
}

-- `m` alone means minutes, not months.
const MINUTE_SHORTHAND = "m"
const SINGULAR = 1
const MATCH_START = true

const COMPONENT_PATTERN = "-?%d+%a+"
const COMPONENT_PARTS_PATTERN = "(-?%d+)(%a+)"
const BARE_NUMBER_PATTERN = "-?%d+"
const ENDING_UNIT_PATTERN = "^.*-?%d+(%a+)%s?$"

----- Helpers -----
const function UnitName(unit: Unit): string
	return unit.Name
end

const FindUnits = Fuzzy.Named(UNITS, UnitName)

const function Empty(text: string): DurationValue
	return { Text = text, Seconds = nil, LastNumber = nil, MissingUnit = false }
end

const function ParseDuration(text: string): DurationValue
	if text == "" or #text > Limits.MAX_DURATION_LENGTH then
		return Empty(text)
	end

	if tonumber(text) == 0 then
		return { Text = text, Seconds = 0, LastNumber = 0, MissingUnit = true }
	end

	const withoutComponents = string.gsub(text, COMPONENT_PATTERN, "")
	const bareNumber = string.match(withoutComponents, BARE_NUMBER_PATTERN)
	if bareNumber then
		return { Text = text, Seconds = nil, LastNumber = tonumber(bareNumber), MissingUnit = true }
	end

	local seconds = 0
	local lastNumber: number? = nil

	for component in string.gmatch(text, COMPONENT_PATTERN) do
		const rawNumber, rawUnit = string.match(component, COMPONENT_PARTS_PATTERN)
		const amount = tonumber(rawNumber)
		if amount == nil or rawUnit == nil then
			continue
		end
		lastNumber = amount

		const matches = FindUnits(rawUnit, MATCH_START)
		if #matches == 0 then
			return { Text = text, Seconds = nil, LastNumber = lastNumber, MissingUnit = false }
		end

		const unitSeconds = if string.lower(rawUnit) == MINUTE_SHORTHAND
			then Limits.SECONDS_PER_MINUTE
			else matches[1].Seconds
		seconds += unitSeconds * amount
	end

	if seconds == 0 then
		return Empty(text)
	end

	return { Text = text, Seconds = seconds, LastNumber = lastNumber, MissingUnit = false }
end

-- Appends each unit to what was typed, singular when the last number is 1.
const function SuggestUnits(units: { Unit }, value: DurationValue, startIndex: number): { string }
	const results = table.create(#units, "")
	for index, unit in units do
		const name = unit.Name
		const suffix = if value.LastNumber == SINGULAR
			then string.sub(name, startIndex, #name - 1)
			else string.sub(name, startIndex)
		results[index] = `{value.Text}{suffix}`
	end
	return results
end

----- Type Definitions -----
const DurationType: TypeDefinition<DurationValue, number> = Type.Define("duration", {
	Transform = function(text: string, _executor: Player): DurationValue
		return ParseDuration(text)
	end,
	Validate = function(value: DurationValue): (boolean, string?)
		return value.Seconds ~= nil, Messages.Validation.INVALID_DURATION
	end,
	Autocomplete = function(value: DurationValue): ({ string }, AutocompleteOptions?)
		if value.MissingUnit then
			return SuggestUnits(FindUnits("", MATCH_START), value, 1), nil
		end

		if value.Seconds == nil then
			return {}, nil
		end

		const endingUnit = string.match(value.Text, ENDING_UNIT_PATTERN) or ""
		const suggestions = SuggestUnits(FindUnits(endingUnit, MATCH_START), value, #endingUnit + 1)
		table.sort(suggestions)
		return suggestions, nil
	end,
	Parse = function(value: DurationValue): number
		const seconds = value.Seconds
		assert(seconds, UNVALIDATED)
		return seconds
	end,
})

----- Return -----
return table.freeze {
	Duration = DurationType,
	Durations = Type.Listable("durations", DurationType),
}
