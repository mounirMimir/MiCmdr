--!strict
-- Text-shaped types (json, url, storedKey) and lookups (mathOperator, userInput, command, type).

----- Services -----
const HttpService = game:GetService "HttpService"

----- Shared -----
const Type = require("../Core/Type")
const ActiveRuntime = require("../Core/ActiveRuntime")
const Fuzzy = require("../Core/Util/Fuzzy")
const Messages = require("../Constants/Messages")
const Names = require("../Constants/Names")
const Patterns = require("../Constants/Patterns")

----- Types -----
const Core = require("../Typedef/Core")
type TypeDefinition<T, P> = Core.TypeDefinition<T, P>
type AutocompleteOptions = Core.AutocompleteOptions
type UserInput = Enum.KeyCode | Enum.UserInputType

export type MathOperation = {
	read Name: string,
	read Perform: (a: number, b: number) -> number,
}

----- CONFIG -----
const MATH_OPERATIONS: { read MathOperation } = table.freeze {
	{
		Name = "+",
		Perform = function(a: number, b: number): number
			return a + b
		end,
	},
	{
		Name = "-",
		Perform = function(a: number, b: number): number
			return a - b
		end,
	},
	{
		Name = "*",
		Perform = function(a: number, b: number): number
			return a * b
		end,
	},
	{
		Name = "/",
		Perform = function(a: number, b: number): number
			return a / b
		end,
	},
	{
		Name = "**",
		Perform = function(a: number, b: number): number
			return a ^ b
		end,
	},
	{
		Name = "%",
		Perform = function(a: number, b: number): number
			return a % b
		end,
	},
}

const USER_INPUTS: { UserInput } = {}
for _, item in Enum.UserInputType:GetEnumItems() do
	table.insert(USER_INPUTS, item)
end
for _, item in Enum.KeyCode:GetEnumItems() do
	table.insert(USER_INPUTS, item)
end
table.freeze(USER_INPUTS)

----- Helpers -----
const FindUserInputs = Fuzzy.Named(USER_INPUTS, Fuzzy.EnumItemName)

const function Identity(value: string): string
	return value
end

const function Strings(values: { string }): ({ string }, AutocompleteOptions?)
	return values, nil
end

const function FirstString(values: { string }): string
	return Type.FirstOf(values)
end

const function DecodeJson(text: string): any
	return HttpService:JSONDecode(text)
end

const function MatchesStoredKey(text: string): boolean
	for _, pattern in Patterns.STORED_KEYS do
		if string.match(text, pattern) then
			return true
		end
	end
	return false
end

----- Type Definitions -----
const JsonType: TypeDefinition<string, any> = Type.Define("json", {
	Transform = Type.Identity,
	Validate = function(text: string): (boolean, string?)
		return (pcall(DecodeJson, text)), Messages.Validation.INVALID_JSON
	end,
	Parse = DecodeJson,
})

const UrlType: TypeDefinition<string, string> = Type.Define("url", {
	Transform = Type.Identity,
	Validate = function(text: string): (boolean, string?)
		return string.match(text, Patterns.URL) ~= nil, Messages.Validation.INVALID_URL
	end,
	Parse = Identity,
})

const StoredKeyType: TypeDefinition<string, string> = Type.Define("storedKey", {
	Transform = Type.Identity,
	Validate = function(text: string): (boolean, string?)
		return MatchesStoredKey(text), Messages.Validation.INVALID_STORED_KEY
	end,
	Autocomplete = function(text: string): ({ string }, AutocompleteOptions?)
		const store = ActiveRuntime.Get().Registry:GetStore(Names.Stores.VARS_USED)
		const keys: { string } = {}
		for key in store do
			if typeof(key) == "string" then
				table.insert(keys, key)
			end
		end
		return Fuzzy.Strings(keys)(text), nil
	end,
	Parse = Identity,
})

const MathOperatorType: TypeDefinition<{ MathOperation }, MathOperation> = Type.NamedEnum(
	"mathOperator",
	MATH_OPERATIONS,
	function(operation: MathOperation): string
		return operation.Name
	end
)

const UserInputType: TypeDefinition<{ UserInput }, UserInput> = Type.Define("userInput", {
	Transform = function(text: string, _executor: Player): { UserInput }
		return FindUserInputs(text)
	end,
	Validate = function(items: { UserInput }): (boolean, string?)
		return Type.HasAny(items), Messages.Validation.NO_INPUT
	end,
	Autocomplete = function(items: { UserInput }): ({ string }, AutocompleteOptions?)
		return Fuzzy.Names(items, Fuzzy.EnumItemName), nil
	end,
	Parse = function(items: { UserInput }): UserInput
		return Type.FirstOf(items)
	end,
})

const CommandType: TypeDefinition<{ string }, string> = Type.Define("command", {
	Transform = function(text: string, _executor: Player): { string }
		return Fuzzy.Strings(ActiveRuntime.Get().Registry:GetCommandNames())(text)
	end,
	Validate = function(names: { string }): (boolean, string?)
		return Type.HasAny(names), Messages.Validation.NO_COMMAND
	end,
	Autocomplete = Strings,
	Parse = FirstString,
})

const TypeNameType: TypeDefinition<{ string }, string> = Type.Define("type", {
	Transform = function(text: string, _executor: Player): { string }
		return Fuzzy.Strings(ActiveRuntime.Get().Registry:GetTypeNames())(text)
	end,
	Validate = function(names: { string }): (boolean, string?)
		return Type.HasAny(names), Messages.Validation.NO_TYPE
	end,
	Autocomplete = Strings,
	Parse = FirstString,
})

----- Return -----
return table.freeze {
	Json = JsonType,
	Url = UrlType,
	Urls = Type.Listable("urls", UrlType),
	StoredKey = StoredKeyType,
	StoredKeys = Type.Listable("storedKeys", StoredKeyType),
	MathOperator = MathOperatorType,
	UserInput = UserInputType,
	UserInputs = Type.Listable("userInputs", UserInputType),
	Command = CommandType,
	Commands = Type.Listable("commands", CommandType),
	TypeName = TypeNameType,
	TypeNames = Type.Listable("types", TypeNameType),
}
