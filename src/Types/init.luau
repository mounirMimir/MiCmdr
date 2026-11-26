--!strict
-- Every built-in argument type, exposed as `MiCmdr.Types`.

----- Typedef -----
const Core = require("./Typedef/Core")
type AnyType = Core.AnyType

----- Dependencies -----
const Type = require("./Core/Type")
const Syntax = require("./Constants/Syntax")
const Primitives = require("@self/Primitives")
const PlayerTypes = require("@self/Player")
const TeamTypes = require("@self/Team")
const ColorTypes = require("@self/Color")
const VectorTypes = require("@self/Vector")
const DurationTypes = require("@self/Duration")
const MiscTypes = require("@self/Misc")

export type MathOperation = MiscTypes.MathOperation

----- Constants -----
const Prefixes = Syntax.TypePrefixes

----- Prefixes -----
-- `%Red` -> players of team Red, `#123` -> a user id, `#ff0000` / `!Bright red` -> colors.
Type.WithPrefix(PlayerTypes.Players, Prefixes.TEAM, TeamTypes.TeamPlayers)
Type.WithPrefix(PlayerTypes.PlayerId, Prefixes.USER_ID, Primitives.PositiveInteger)
Type.WithPrefix(PlayerTypes.PlayerIds, Prefixes.USER_ID, Primitives.PositiveIntegers)
Type.WithPrefix(ColorTypes.BrickColor, Prefixes.TEAM, TeamTypes.TeamColor)
Type.WithPrefix(ColorTypes.BrickColors, Prefixes.TEAM, TeamTypes.TeamColors)
Type.WithPrefix(ColorTypes.Color3, Prefixes.HEX, ColorTypes.HexColor3)
Type.WithPrefix(ColorTypes.Color3, Prefixes.BRICK_COLOR, ColorTypes.BrickColor3)
Type.WithPrefix(ColorTypes.Color3s, Prefixes.HEX, ColorTypes.HexColor3s)
Type.WithPrefix(ColorTypes.Color3s, Prefixes.BRICK_COLOR, ColorTypes.BrickColor3s)

----- Unions -----
-- `@x,y,z` switches a player argument to a position.
const PlayerOrPosition =
	Type.Union("playerOrPosition", PlayerTypes.Player, Prefixes.POSITION, VectorTypes.PositionVector3)

-- `@name` switches an input argument to a player (chat binds).
const UserInputOrPlayer = Type.Union("userInputOrPlayer", MiscTypes.UserInput, Prefixes.PLAYER, PlayerTypes.Player)

----- Types -----
const Types = table.freeze({
	String = Primitives.String,
	Strings = Primitives.Strings,
	Number = Primitives.Number,
	Numbers = Primitives.Numbers,
	Integer = Primitives.Integer,
	Integers = Primitives.Integers,
	PositiveInteger = Primitives.PositiveInteger,
	PositiveIntegers = Primitives.PositiveIntegers,
	NonNegativeInteger = Primitives.NonNegativeInteger,
	NonNegativeIntegers = Primitives.NonNegativeIntegers,
	Byte = Primitives.Byte,
	Bytes = Primitives.Bytes,
	Digit = Primitives.Digit,
	Digits = Primitives.Digits,
	Boolean = Primitives.Boolean,
	Booleans = Primitives.Booleans,

	Player = PlayerTypes.Player,
	Players = PlayerTypes.Players,
	PlayerId = PlayerTypes.PlayerId,
	PlayerIds = PlayerTypes.PlayerIds,

	Team = TeamTypes.Team,
	Teams = TeamTypes.Teams,
	TeamPlayers = TeamTypes.TeamPlayers,
	TeamColor = TeamTypes.TeamColor,
	TeamColors = TeamTypes.TeamColors,

	BrickColor = ColorTypes.BrickColor,
	BrickColors = ColorTypes.BrickColors,
	BrickColor3 = ColorTypes.BrickColor3,
	BrickColor3s = ColorTypes.BrickColor3s,
	HexColor3 = ColorTypes.HexColor3,
	HexColor3s = ColorTypes.HexColor3s,
	Color3 = ColorTypes.Color3,
	Color3s = ColorTypes.Color3s,

	Vector3 = VectorTypes.Vector3,
	Vector3s = VectorTypes.Vector3s,
	Vector2 = VectorTypes.Vector2,
	Vector2s = VectorTypes.Vector2s,
	PositionVector3 = VectorTypes.PositionVector3,
	PositionVector3s = VectorTypes.PositionVector3s,

	Duration = DurationTypes.Duration,
	Durations = DurationTypes.Durations,

	Json = MiscTypes.Json,
	Url = MiscTypes.Url,
	Urls = MiscTypes.Urls,
	StoredKey = MiscTypes.StoredKey,
	StoredKeys = MiscTypes.StoredKeys,
	MathOperator = MiscTypes.MathOperator,
	UserInput = MiscTypes.UserInput,
	UserInputs = MiscTypes.UserInputs,
	Command = MiscTypes.Command,
	Commands = MiscTypes.Commands,
	TypeName = MiscTypes.TypeName,
	TypeNames = MiscTypes.TypeNames,

	PlayerOrPosition = PlayerOrPosition,
	UserInputOrPlayer = UserInputOrPlayer,
})

----- All -----
-- Registered on both realms at start-up so aliases and `help` can refer to them by name.
const All: { AnyType } = table.freeze({
	Types.String,
	Types.Strings,
	Types.Number,
	Types.Numbers,
	Types.Integer,
	Types.Integers,
	Types.PositiveInteger,
	Types.PositiveIntegers,
	Types.NonNegativeInteger,
	Types.NonNegativeIntegers,
	Types.Byte,
	Types.Bytes,
	Types.Digit,
	Types.Digits,
	Types.Boolean,
	Types.Booleans,
	Types.Player,
	Types.Players,
	Types.PlayerId,
	Types.PlayerIds,
	Types.Team,
	Types.Teams,
	Types.TeamPlayers,
	Types.TeamColor,
	Types.TeamColors,
	Types.BrickColor,
	Types.BrickColors,
	Types.BrickColor3,
	Types.BrickColor3s,
	Types.HexColor3,
	Types.HexColor3s,
	Types.Color3,
	Types.Color3s,
	Types.Vector3,
	Types.Vector3s,
	Types.Vector2,
	Types.Vector2s,
	Types.PositionVector3,
	Types.PositionVector3s,
	Types.Duration,
	Types.Durations,
	Types.Json,
	Types.Url,
	Types.Urls,
	Types.StoredKey,
	Types.StoredKeys,
	Types.MathOperator,
	Types.UserInput,
	Types.UserInputs,
	Types.Command,
	Types.Commands,
	Types.TypeName,
	Types.TypeNames,
	Types.PlayerOrPosition,
	Types.UserInputOrPlayer,
})

----- Return -----
return table.freeze({
	Types = Types,
	All = All,
})
