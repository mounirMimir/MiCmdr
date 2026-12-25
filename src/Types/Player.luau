--!strict
----- Services -----
const Players = game:GetService "Players"

----- Shared -----
const Type = require("../Core/Type")
const Fuzzy = require("../Core/Util/Fuzzy")
const Log = require("../Core/Util/Log")
const Messages = require("../Constants/Messages")
const Patterns = require("../Constants/Patterns")
const Syntax = require("../Constants/Syntax")

----- Types -----
const Core = require("../Typedef/Core")
type TypeDefinition<T, P> = Core.TypeDefinition<T, P>
type AutocompleteOptions = Core.AutocompleteOptions

type PlayerIdValue = {
	read Text: string,
	read Matches: { Player },
}

----- CONFIG -----
const Operators = Syntax.ArgumentOperators
const Aliases = Syntax.OperatorAliases
const PLAYER_DISPLAY_NAME = "Full Player Name"
const MISS_TTL_SECONDS = 60
-- Part of the error Roblox raises when nobody has the username.
const UNKNOWN_USER_ERROR = "Unknown user"
const UNVALIDATED_PLAYER_ID = Log.Format(Messages.Errors.UNVALIDATED_PARSE "playerId")

const PLAYER_OPERATOR_ALIASES: { [string]: string } = {
	[Aliases.ME] = Operators.ME,
	[Aliases.ALL] = Operators.ALL,
	[Aliases.OTHERS] = Operators.OTHERS,
	[Aliases.RANDOM] = Operators.RANDOM,
}
-- Frozen after the annotation, since `table.freeze` on the literal would type it read-only.
table.freeze(PLAYER_OPERATOR_ALIASES)

----- variables -----
const userIdCache: { [string]: number } = {}
const missCache: { [string]: number } = {}

----- Helpers -----
const function FindPlayers(text: string, _executor: Player): { Player }
	return Fuzzy.Named(Players:GetPlayers(), Fuzzy.InstanceName)(text)
end

const function PlayerNames(players: { Player }): ({ string }, AutocompleteOptions?)
	return Fuzzy.Names(players, Fuzzy.InstanceName), nil
end

const function ExecutorName(executor: Player): string
	return executor.Name
end

const function RememberMiss(username: string)
	const now = os.clock()
	for name, expiresAt in missCache do
		if expiresAt <= now then
			missCache[name] = nil
		end
	end
	missCache[username] = now + MISS_TTL_SECONDS
end

-- Returns the id, or nil and the reason there is none.
const function GetUserId(text: string): (number?, string?)
	const username = string.match(text, Patterns.USERNAME_IN_DISPLAY) or text

	const cached = userIdCache[username]
	if cached then
		return cached, nil
	end

	const player = Players:FindFirstChild(username)
	if player and player:IsA "Player" then
		userIdCache[username] = player.UserId
		return player.UserId, nil
	end

	const missUntil = missCache[username]
	if missUntil and os.clock() < missUntil then
		return nil, Messages.Validation.NO_PLAYER
	end

	const success, result = pcall(Players.GetUserIdFromNameAsync, Players, username)
	if success then
		userIdCache[username] = result
		return result, nil
	end

	-- Any other failure, such as throttling, can pass, so it is neither remembered nor reported as
	-- a missing player.
	if string.find(tostring(result), UNKNOWN_USER_ERROR, 1, true) == nil then
		return nil, Messages.Validation.PLAYER_LOOKUP_FAILED
	end

	RememberMiss(username)
	return nil, Messages.Validation.NO_PLAYER
end

----- Type Definitions -----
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
		const userId, reason = GetUserId(value.Text)
		return userId ~= nil, reason
	end,
	Autocomplete = function(value: PlayerIdValue): ({ string }, AutocompleteOptions?)
		return PlayerNames(value.Matches)
	end,
	Parse = function(value: PlayerIdValue): number
		-- ValidateOnce looked the id up already, so this is a cache hit.
		const userId = GetUserId(value.Text)
		assert(userId, UNVALIDATED_PLAYER_ID)
		return userId
	end,
	Default = ExecutorName,
	OperatorAliases = PLAYER_OPERATOR_ALIASES,
})

----- Return -----
return table.freeze {
	Player = PlayerType,
	Players = Type.Listable("players", PlayerType),
	PlayerId = PlayerIdType,
	PlayerIds = Type.Listable("playerIds", PlayerIdType),
}
