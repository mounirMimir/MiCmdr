--!strict
-- Typed argument handles. Exposed publicly as `MiCmdr.Argument`.
--   const Players = Argument.new(Types.Players, { Name = "Players" })
--   ... context:Get(Players) -- { Player }

----- Typedef -----
const Core = require("../Typedef/Core")

type Argument<T> = Core.Argument<T>
type ArgumentType<T> = Core.ArgumentType<T>
type ArgumentOptions<T> = Core.ArgumentOptions<T>
type ArgumentKey = Core.ArgumentKey
type ArgumentKind = Core.ArgumentKind
type ArgumentSlot = Core.ArgumentSlot
type AnyType = Core.AnyType
type DynamicArgumentResolver = Core.DynamicArgumentResolver

-- The runtime shape: the public handle plus the slot `Command.new` copies into the definition.
export type ArgumentInternal = Argument<any> & {
	read _Slot: ArgumentSlot,
}

export type ArgumentClass = {
	read new: <T>(argumentType: ArgumentType<T>, options: ArgumentOptions<T>) -> Argument<T>,
	read Optional: <T>(argumentType: ArgumentType<T>, options: ArgumentOptions<T>) -> Argument<T?>,
	read Default: <T>(argumentType: ArgumentType<T>, default: T, options: ArgumentOptions<T>) -> Argument<T>,
	read Dynamic: (name: string, resolver: DynamicArgumentResolver) -> Argument<unknown>,
}

----- Dependencies -----
const Enums = require("../Enums")

----- Functions -----
const function NeverCalled(): any
	return nil
end

const function NewKey(): ArgumentKey
	return table.freeze({ __ArgumentKey = true })
end

const function Create(
	kind: ArgumentKind,
	argumentType: ArgumentType<any>,
	default: any,
	options: ArgumentOptions<any>
): ArgumentInternal
	-- Every ArgumentType at runtime is a full TypeDefinition.
	const fullType = argumentType

	return table.freeze({
		Key = NewKey(),
		Name = options.Name,
		__Value = NeverCalled,
		_Slot = {
			Kind = kind,
			Type = fullType,
			Name = options.Name,
			Description = options.Description or "",
			Default = default,
			Guards = if options.Guards then table.clone(options.Guards) else {},
		},
	})
end

----- Argument -----
const ArgumentClass: ArgumentClass = {
	-- A required argument.
	new = function(argumentType, options)
		return Create(Enums.ArgumentKind.Required, argumentType, nil, options)
	end,

	-- An argument that may be omitted; reads as nil when it is.
	Optional = function(argumentType, options)
		return Create(Enums.ArgumentKind.Optional, argumentType, nil, options)
	end,

	-- An argument that may be omitted; reads as `default` when it is.
	Default = function(argumentType, default, options)
		return Create(Enums.ArgumentKind.Defaulted, argumentType, default, options)
	end,

	-- An argument whose type is decided while parsing, from the arguments before it.
	Dynamic = function(name, resolver)
		return table.freeze({
			Key = NewKey(),
			Name = name,
			__Value = NeverCalled,
			_Slot = resolver,
		})
	end,
}

----- Return -----
return ArgumentClass
