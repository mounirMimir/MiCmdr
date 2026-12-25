--!strict
-- Typed argument handles. Exposed publicly as `MiCmdr.Argument`.
--   const Players = Argument.new(Types.Players, { Name = "Players" })
--   ... context:Get(Players) -- { Player }

----- Shared -----
const Enums = require("../Enums")

----- Types -----
const Core = require("../Typedef/Core")

type Argument<T> = Core.Argument<T>
type ArgumentType<T, P> = Core.ArgumentType<T, P>
type ArgumentOptions<T> = Core.ArgumentOptions<T>
type ArgumentKey = Core.ArgumentKey
type ArgumentKind = Core.ArgumentKind
type ArgumentSlot = Core.ArgumentSlot
type AnyType = Core.AnyType
type DynamicArgumentResolver = Core.DynamicArgumentResolver

export type ArgumentClass = {
	read new: <T, P>(argumentType: ArgumentType<T, P>, options: ArgumentOptions<P>) -> Argument<P>,
	read Optional: <T, P>(argumentType: ArgumentType<T, P>, options: ArgumentOptions<P>) -> Argument<P?>,
	read Default: <T, P>(argumentType: ArgumentType<T, P>, default: P, options: ArgumentOptions<P>) -> Argument<P>,
	read Dynamic: (name: string, resolver: DynamicArgumentResolver) -> Argument<unknown>,
	-- Internal: the slot `Command.new` copies into the definition, or nil if `argument` is not a handle.
	read _SlotOf: (argument: Argument<any>) -> ArgumentSlot?,
}

----- variables -----
-- Each handle's slot, kept off the public handle so `Command.new` can read it without a cast.
const slots: { [Argument<any>]: ArgumentSlot } = {}
setmetatable(slots, { __mode = "k" })

----- Helpers -----
const function NeverCalled(): any
	return nil
end

const function NewKey(): ArgumentKey
	const key: ArgumentKey = { _ArgumentKey = true }
	return table.freeze(key)
end

const function NewHandle(name: string, slot: ArgumentSlot): Argument<any>
	const handle = table.freeze {
		Key = NewKey(),
		Name = name,
		_Value = NeverCalled,
	}
	slots[handle] = slot
	return handle
end

const function Create(
	kind: ArgumentKind,
	argumentType: ArgumentType<any, any>,
	default: any,
	options: ArgumentOptions<any>
): Argument<any>
	-- Every ArgumentType at runtime is a full TypeDefinition.
	const fullType = argumentType :: AnyType

	return NewHandle(options.Name, {
		Kind = kind,
		Type = fullType,
		Name = options.Name,
		Description = options.Description or "",
		Default = default,
		Guards = if options.Guards then table.clone(options.Guards) else {},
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
		return NewHandle(name, resolver)
	end,

	_SlotOf = function(argument)
		return slots[argument]
	end,
}

----- Return -----
return ArgumentClass
