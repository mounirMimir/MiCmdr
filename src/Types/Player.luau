--!strict
----- Services -----
const Players = game:GetService("Players")

----- Typedef -----
const Core = require("../Typedef/Core")
type TypeDefinition<T, P> = Core.TypeDefinition<T, P>
type AutocompleteOptions = Core.AutocompleteOptions

type PlayerIdValue = {
	read Text: string,
	read Matches: { Player },
}

----- Dependencies -----
const Type = require("../Core/Type")
const Fuzzy = require("../Core/Util/Fuzzy")
const Messages = require("../Constants/Messages")
const Patterns = require("../Constants/Patterns")
const Syntax = require("../Constants/Syntax")

----- Constants -----
const Operators = Syntax.ArgumentOperators
const Aliases = Syntax.OperatorAliases
const PLAYER_DISPLAY_NAME = "Full Player Name"

const PLAYER_OPERATOR_ALIASES = table.freeze({
	[Aliases.ME] = Operators.ME,
	[Aliases.ALL] = Operators.ALL,
	[Aliases.OTHERS] = Operators.OTHERS,
	[Aliases.RANDOM] = Operators.RANDOM,
})

----- State -----
const userIdCache: { [string]: number } = {}

----- Functions -----
const function FindPlayers(text: string, _executor: Player): { Player }
	return Fuzzy.Named(Players:GetPlayers(), Fuzzy.InstanceName)(text)
end

const function PlayerNames(players: { Player }): ({ string }, AutocompleteOptions?)
	return Fuzzy.Names(players, Fuzzy.InstanceName), nil
end

const function ExecutorName(executor: Player): string
	return executor.Name
end

const function GetUserId(text: string): number?
	const username = string.match(text, Patterns.USERNAME_IN_DISPLAY) or text

	const cached = userIdCache[username]
	if cached then
		return cached
	end

	const player = Players:FindFirstChild(username)
	if player and player:IsA("Player") then
		userIdCache[username] = player.UserId
		return player.UserId
	end

	const success, userId = pcall(Players.GetUserIdFromNameAsync, Players, username)
	if not success then
		return nil
	end

	userIdCache[username] = userId
	return userId
end

----- Types -----
const PlayerType: TypeDefinition<{ Player }, Player> = Type.Define("player", {
	Transform = FindPlayers,
	Validate = function(players: { Player }): (boolean, string?)
		return Type.HasAny(players), Messages.Validation.NO_PLAYER
	end,
	Autocomplete = PlayerNames,
	Parse = function(players: { Player }): Player
		return Type.FirstOf(players)
	end,
	Default = ExecutorName,
	OperatorAliases = PLAYER_OPERATOR_ALIASES,
})

const PlayerIdType: TypeDefinition<PlayerIdValue, number> = Type.Define("playerId", {
	DisplayName = PLAYER_DISPLAY_NAME,
	Transform = function(text: string, executor: Player): PlayerIdValue
		return {
			Text = text,
			Matches = FindPlayers(text, executor),
		}
	end,
	ValidateOnce = function(value: PlayerIdValue): (boolean, string?)
		return GetUserId(value.Text) ~= nil, Messages.Validation.NO_PLAYER
	end,
	Autocomplete = function(value: PlayerIdValue): ({ string }, AutocompleteOptions?)
		return PlayerNames(value.Matches)
	end,
	Parse = function(value: PlayerIdValue): number
		return GetUserId(value.Text) :: number
	end,
	Default = ExecutorName,
	OperatorAliases = PLAYER_OPERATOR_ALIASES,
})

----- Return -----
return table.freeze({
	Player = PlayerType,
	Players = Type.Listable("players", PlayerType),
	PlayerId = PlayerIdType,
	PlayerIds = Type.Listable("playerIds", PlayerIdType),
})
