--!strict
----- Shared -----
const Type = require("../Core/Type")
const Text = require("../Core/Util/Text")
const Log = require("../Core/Util/Log")
const Limits = require("../Constants/Limits")
const Messages = require("../Constants/Messages")
const Syntax = require("../Constants/Syntax")

----- Types -----
const Core = require("../Typedef/Core")
type TypeDefinition<T, P> = Core.TypeDefinition<T, P>
type Components = { number? }

----- CONFIG -----
const VECTOR_DISPLAY_NAME = "Vector"
const UNVALIDATED_VECTOR = Log.Format(Messages.Errors.UNVALIDATED_PARSE(VECTOR_DISPLAY_NAME))
-- `~` means "my current coordinate", `~5` means "my current coordinate + 5".
const RELATIVE_MARKER = "~"
const X = 1
const Y = 2
const Z = 3

----- Helpers -----
const function ToNumber(text: string): number?
	return tonumber(text)
end

const function ValidateComponent(value: number?, index: number): (boolean, string?)
	if value == nil then
		return false, Messages.Validation.SEQUENCE_MISSING(index, VECTOR_DISPLAY_NAME)
	end
	return true, nil
end

-- Validation rejected missing components, so every one is a number here.
const function ToVector3(components: Components): Vector3
	const x, y, z = components[X], components[Y], components[Z]
	assert(x and y and z, UNVALIDATED_VECTOR)
	return Vector3.new(x, y, z)
end

const function ToVector2(components: Components): Vector2
	const x, y = components[X], components[Y]
	assert(x and y, UNVALIDATED_VECTOR)
	return Vector2.new(x, y)
end

const function GetExecutorPosition(executor: Player): Vector3
	const character = executor.Character
	return if character then character:GetPivot().Position else Vector3.zero
end

const function TransformPosition(text: string, executor: Player): Components
	const position = GetExecutorPosition(executor)
	const current = { position.X, position.Y, position.Z }
	const components: Components = {}

	for index, segment in Text.SplitPrioritized(text, Syntax.Separators.SEQUENCE) do
		if string.sub(segment, 1, #RELATIVE_MARKER) ~= RELATIVE_MARKER then
			components[index] = tonumber(segment)
			continue
		end

		const base = current[index] or 0
		const offset = string.sub(segment, #RELATIVE_MARKER + 1)
		if offset == "" then
			components[index] = base
		else
			const amount = tonumber(offset)
			components[index] = if amount then base + amount else nil
		end
	end

	return components
end

----- Type Definitions -----
const Vector3Type: TypeDefinition<Components, Vector3> = Type.Sequence("vector3", {
	Length = Limits.VECTOR3_COMPONENTS,
	TransformEach = ToNumber,
	ValidateEach = ValidateComponent,
	Construct = ToVector3,
})

const Vector2Type: TypeDefinition<Components, Vector2> = Type.Sequence("vector2", {
	Length = Limits.VECTOR2_COMPONENTS,
	TransformEach = ToNumber,
	ValidateEach = ValidateComponent,
	Construct = ToVector2,
})

const PositionOptions: Type.SequenceOptions<number?, Vector3> = {
	Length = Limits.VECTOR3_COMPONENTS,
	Transform = TransformPosition,
	TransformEach = ToNumber,
	ValidateEach = ValidateComponent,
	Construct = ToVector3,
}
const PositionVector3Type: TypeDefinition<Components, Vector3> = Type.Sequence("positionVector3", PositionOptions)

----- Return -----
return table.freeze {
	Vector3 = Vector3Type,
	Vector3s = Type.Listable("vector3s", Vector3Type),
	Vector2 = Vector2Type,
	Vector2s = Type.Listable("vector2s", Vector2Type),
	PositionVector3 = PositionVector3Type,
	PositionVector3s = Type.Listable("positionVector3s", PositionVector3Type),
}
