--!strict
----- Shared -----
const Type = require("../Core/Type")
const Log = require("../Core/Util/Log")
const Limits = require("../Constants/Limits")
const Messages = require("../Constants/Messages")

----- Types -----
const Core = require("../Typedef/Core")
type TypeDefinition<T, P> = Core.TypeDefinition<T, P>

----- CONFIG -----
const UNVALIDATED_NUMBER = Log.Format(Messages.Errors.UNVALIDATED_PARSE "number")
const TRUTHY_VALUES = table.freeze { "true", "t", "yes", "y", "on", "enable", "enabled", "1", "+" }
const FALSY_VALUES = table.freeze { "false", "f", "no", "n", "off", "disable", "disabled", "0", "-" }

----- Helpers -----
const function ToNumber(text: string, _executor: Player): number?
	return tonumber(text)
end

const function IsWhole(value: number): boolean
	return value == math.floor(value)
end

-- Validate rejected nil, so Parse only ever sees a number.
const function UnwrapNumber(value: number?): number
	assert(value, UNVALIDATED_NUMBER)
	return value
end

const function NumberType(
	name: string,
	isValid: (value: number) -> boolean,
	reason: string
): TypeDefinition<number?, number>
	return Type.Define(name, {
		Transform = ToNumber,
		Validate = function(value: number?): (boolean, string?)
			if value == nil then
				return false, Messages.Validation.NUMBER
			end
			return isValid(value), reason
		end,
		Parse = UnwrapNumber,
	})
end

const function ToSet(values: { string }): { [string]: true }
	const set: { [string]: true } = {}
	for _, value in values do
		set[value] = true
	end
	return set
end

const TRUTHY = ToSet(TRUTHY_VALUES)
const FALSY = ToSet(FALSY_VALUES)

----- Type Definitions -----
const String: TypeDefinition<string, string> = Type.Define("string", {
	Transform = Type.Identity,
	Parse = function(value: string): string
		return value
	end,
})

const Number = NumberType("number", function(_value: number): boolean
	return true
end, Messages.Validation.NUMBER)

const Integer = NumberType("integer", IsWhole, Messages.Validation.WHOLE_NUMBER)

const PositiveInteger = NumberType("positiveInteger", function(value: number): boolean
	return IsWhole(value) and value > 0
end, Messages.Validation.POSITIVE_INTEGER)

const NonNegativeInteger = NumberType("nonNegativeInteger", function(value: number): boolean
	return IsWhole(value) and value >= 0
end, Messages.Validation.NON_NEGATIVE_INTEGER)

const Byte = NumberType("byte", function(value: number): boolean
	return IsWhole(value) and value >= Limits.BYTE_MIN and value <= Limits.BYTE_MAX
end, Messages.Validation.BYTE)

const Digit = NumberType("digit", function(value: number): boolean
	return IsWhole(value) and value >= Limits.DIGIT_MIN and value <= Limits.DIGIT_MAX
end, Messages.Validation.DIGIT)

const Boolean: TypeDefinition<string, boolean> = Type.Define("boolean", {
	Transform = function(text: string, _executor: Player): string
		return string.lower(text)
	end,
	Validate = function(value: string): (boolean, string?)
		return TRUTHY[value] ~= nil or FALSY[value] ~= nil, Messages.Validation.BOOLEAN
	end,
	Parse = function(value: string): boolean
		return TRUTHY[value] == true
	end,
})

----- Return -----
return table.freeze {
	String = String,
	Strings = Type.Listable("strings", String),
	Number = Number,
	Numbers = Type.Listable("numbers", Number),
	Integer = Integer,
	Integers = Type.Listable("integers", Integer),
	PositiveInteger = PositiveInteger,
	PositiveIntegers = Type.Listable("positiveIntegers", PositiveInteger),
	NonNegativeInteger = NonNegativeInteger,
	NonNegativeIntegers = Type.Listable("nonNegativeIntegers", NonNegativeInteger),
	Byte = Byte,
	Bytes = Type.Listable("bytes", Byte),
	Digit = Digit,
	Digits = Type.Listable("digits", Digit),
	Boolean = Boolean,
	Booleans = Type.Listable("booleans", Boolean),
}
