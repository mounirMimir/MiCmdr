--!strict
-- Builds argument type definitions. Exposed publicly as `MiCmdr.Type`.

----- Shared -----
const Core = require("../Typedef/Core")
const Messages = require("../Constants/Messages")
const Limits = require("../Constants/Limits")
const Patterns = require("../Constants/Patterns")
const Syntax = require("../Constants/Syntax")
const Fuzzy = require("./Util/Fuzzy")
const Text = require("./Util/Text")
const Log = require("./Util/Log")

----- Types -----
type TypeSpec<T, P> = Core.TypeSpec<T, P>
type TypeDefinition<T, P> = Core.TypeDefinition<T, P>
type PrefixEntry = Core.PrefixEntry
type AutocompleteOptions = Core.AutocompleteOptions
type AnyType = Core.AnyType

export type SequenceOptions<E, P> = {
	read DisplayName: string?,
	read Length: number?,
	read TransformEach: (text: string) -> E,
	read ValidateEach: ((value: E, index: number) -> (boolean, string?))?,
	read Construct: (components: { E }) -> P,
	-- Replaces the default comma/whitespace splitting.
	read Transform: ((text: string, executor: Player) -> { E })?,
}

export type TypeBuilder = {
	read Define: <T, P>(name: string, spec: TypeSpec<T, P>) -> TypeDefinition<T, P>,
	read Listable: <T, P>(name: string, item: TypeDefinition<T, P>) -> TypeDefinition<T, { P }>,
	read WithPrefix: <T, P>(
		typeDefinition: TypeDefinition<T, P>,
		prefix: string,
		prefixedType: TypeDefinition<any, P>
	) -> TypeDefinition<T, P>,
	read Union: <T, P, U, Q>(
		name: string,
		base: TypeDefinition<T, P>,
		prefix: string,
		alternate: TypeDefinition<U, Q>
	) -> TypeDefinition<T, P | Q>,
	read Enum: (name: string, values: { string }) -> TypeDefinition<{ string }, string>,
	read NamedEnum: <V>(
		name: string,
		items: { V } | { read V },
		nameOf: (item: V) -> string
	) -> TypeDefinition<{ V }, V>,
	read Sequence: <E, P>(name: string, options: SequenceOptions<E, P>) -> TypeDefinition<{ E }, P>,
	read Extended: (base: AnyType, prefixes: { PrefixEntry }) -> AnyType,
	read Identity: (text: string, executor: Player) -> string,
	read FirstOf: <V>(values: { V }) -> V,
	read HasAny: <V>(values: { V }) -> boolean,
}

----- CONFIG -----
const ERROR_LEVEL = Limits.CALLER_ERROR_LEVEL
const EXPECTED_NAME = "string"
const FIRST = 1

----- Helpers -----
const function AssertName(name: string)
	if typeof(name) ~= "string" then
		Log.Fail(Messages.Errors.INVALID_ARGUMENT(Limits.FIRST_ARGUMENT, EXPECTED_NAME, typeof(name)), ERROR_LEVEL)
	end
	if not string.find(name, Patterns.TYPE_NAME) then
		Log.Fail(Messages.Errors.INVALID_TYPE_NAME(name), ERROR_LEVEL)
	end
end

const function Identity(text: string, _executor: Player): string
	return text
end

const function FirstOf<V>(values: { V }): V
	return values[FIRST]
end

const function HasAny<V>(values: { V }): boolean
	return #values > 0
end

const function Build<T, P>(name: string, spec: TypeSpec<T, P>, prefixes: { PrefixEntry }): TypeDefinition<T, P>
	return {
		Name = name,
		DisplayName = spec.DisplayName or name,
		Listable = spec.Listable == true,
		Prefixes = prefixes,
		Transform = spec.Transform,
		Validate = spec.Validate,
		ValidateOnce = spec.ValidateOnce,
		Autocomplete = spec.Autocomplete,
		Parse = spec.Parse,
		Default = spec.Default,
		OperatorAliases = spec.OperatorAliases,
	}
end

----- Type -----
const Type = {}

--[[
	Defines a new argument type. `name` must be alphanumeric and start with a lowercase
	letter or digit. Use `Type.Identity` as `Transform` when the raw text is all you need.
]]
function Type.Define<T, P>(name: string, spec: TypeSpec<T, P>): TypeDefinition<T, P>
	AssertName(name)
	return Build(name, spec, {})
end

--[[
	Creates the comma-separated list form of `item`. Each segment is handled by `item`
	and the parsed values are merged into one de-duplicated array.
]]
function Type.Listable<T, P>(name: string, item: TypeDefinition<T, P>): TypeDefinition<T, { P }>
	AssertName(name)
	return Build(name, {
		DisplayName = name,
		Listable = true,
		Transform = item.Transform,
		Validate = item.Validate,
		ValidateOnce = item.ValidateOnce,
		Autocomplete = item.Autocomplete,
		Default = item.Default,
		OperatorAliases = item.OperatorAliases,
		Parse = function(value: T): { P }
			return { item.Parse(value) }
		end,
	}, {})
end

--[[
	Lets `typeDefinition` accept values starting with `prefix`, handled by `prefixedType`
	(e.g. `%Red` resolving players through the team type). Mutates and returns `typeDefinition`.
]]
function Type.WithPrefix<T, P>(
	typeDefinition: TypeDefinition<T, P>,
	prefix: string,
	prefixedType: TypeDefinition<any, P>
): TypeDefinition<T, P>
	table.insert(typeDefinition.Prefixes, {
		Prefix = prefix,
		Type = prefixedType,
	})
	return typeDefinition
end

--[[
	A new type that behaves like `base`, but switches to `alternate` when the value starts
	with `prefix`. The parsed value is either type.
]]
function Type.Union<T, P, U, Q>(
	name: string,
	base: TypeDefinition<T, P>,
	prefix: string,
	alternate: TypeDefinition<U, Q>
): TypeDefinition<T, P | Q>
	AssertName(name)

	const prefixes = table.clone(base.Prefixes)
	table.insert(prefixes, {
		Prefix = prefix,
		Type = alternate,
	})

	-- Annotated so `base.Parse` (returning P) is checked as returning P | Q.
	const spec: TypeSpec<T, P | Q> = {
		DisplayName = name,
		Listable = base.Listable,
		Transform = base.Transform,
		Validate = base.Validate,
		ValidateOnce = base.ValidateOnce,
		Autocomplete = base.Autocomplete,
		Parse = base.Parse,
		Default = base.Default,
		OperatorAliases = base.OperatorAliases,
	}
	return Build(name, spec, prefixes)
end

--[[
	A copy of `base` (same name) that additionally accepts `prefixes`. Used to resolve type
	expressions such as `player @ positionVector3` at runtime.
]]
function Type.Extended(base: AnyType, prefixes: { PrefixEntry }): AnyType
	const merged = table.clone(base.Prefixes)
	for _, entry in prefixes do
		table.insert(merged, entry)
	end

	return Build(base.Name, {
		DisplayName = base.DisplayName,
		Listable = base.Listable,
		Transform = base.Transform,
		Validate = base.Validate,
		ValidateOnce = base.ValidateOnce,
		Autocomplete = base.Autocomplete,
		Parse = base.Parse,
		Default = base.Default,
		OperatorAliases = base.OperatorAliases,
	}, merged)
end

--[[
	A type matching one of `items` by fuzzy name.
]]
function Type.NamedEnum<V>(name: string, items: { V } | { read V }, nameOf: (item: V) -> string): TypeDefinition<{ V }, V>
	AssertName(name)
	const find = Fuzzy.Named(items, nameOf)
	const displayName = Text.Capitalize(name)

	return Build(name, {
		DisplayName = displayName,
		Transform = function(text: string, _executor: Player): { V }
			return find(text)
		end,
		Validate = function(matches: { V }): (boolean, string?)
			return HasAny(matches), Messages.Validation.NOT_IN_ENUM(displayName)
		end,
		Autocomplete = function(matches: { V }): ({ string }, AutocompleteOptions?)
			return Fuzzy.Names(matches, nameOf), nil
		end,
		Parse = FirstOf,
	}, {})
end

--[[
	A type matching one of `values` by fuzzy name.
]]
function Type.Enum(name: string, values: { string }): TypeDefinition<{ string }, string>
	return Type.NamedEnum(name, values, function(value: string): string
		return value
	end)
end

--[[
	A type made of several components, such as a Vector3 written as `1,2,3` or `1 2 3`.
]]
function Type.Sequence<E, P>(name: string, options: SequenceOptions<E, P>): TypeDefinition<{ E }, P>
	AssertName(name)

	const validateEach = options.ValidateEach
	const transform = options.Transform
		or function(text: string, _executor: Player): { E }
			const components: { E } = {}
			for index, segment in Text.SplitPrioritized(text, Syntax.Separators.SEQUENCE) do
				components[index] = options.TransformEach(segment)
			end
			return components
		end

	return Build(name, {
		DisplayName = options.DisplayName,
		Transform = transform,
		Validate = function(components: { E }): (boolean, string?)
			const length = options.Length
			if length and #components > length then
				return false, Messages.Validation.SEQUENCE_TOO_LONG(length)
			end

			if validateEach then
				for index = 1, length or #components do
					const valid, reason = validateEach(components[index], index)
					if not valid then
						return false, reason
					end
				end
			end

			return true, nil
		end,
		Parse = options.Construct,
	}, {})
end

Type.Identity = Identity
Type.FirstOf = FirstOf
Type.HasAny = HasAny

----- Return -----
-- A cast, not an annotation: the solver can't prove the generic methods equal to TypeBuilder's,
-- even though their signatures are identical. There is no runtime value here to narrow.
return table.freeze(Type) :: TypeBuilder
