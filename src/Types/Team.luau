--!strict
----- Services -----
const Teams = game:GetService("Teams")

----- Typedef -----
const Core = require("../Typedef/Core")
type TypeDefinition<T, P> = Core.TypeDefinition<T, P>
type AutocompleteOptions = Core.AutocompleteOptions

----- Dependencies -----
const Type = require("../Core/Type")
const Fuzzy = require("../Core/Util/Fuzzy")
const Messages = require("../Constants/Messages")

----- Functions -----
const function FindTeams(text: string, _executor: Player): { Team }
	return Fuzzy.Named(Teams:GetTeams(), Fuzzy.InstanceName)(text)
end

const function ValidateTeams(teams: { Team }): (boolean, string?)
	return Type.HasAny(teams), Messages.Validation.NO_TEAM
end

const function TeamNames(teams: { Team }): ({ string }, AutocompleteOptions?)
	return Fuzzy.Names(teams, Fuzzy.InstanceName), nil
end

----- Types -----
const TeamType: TypeDefinition<{ Team }, Team> = Type.Define("team", {
	Transform = FindTeams,
	Validate = ValidateTeams,
	Autocomplete = TeamNames,
	Parse = function(teams: { Team }): Team
		return Type.FirstOf(teams)
	end,
})

-- Each listed team expands to its players, so this is listable on its own.
const TeamPlayersType: TypeDefinition<{ Team }, { Player }> = Type.Define("teamPlayers", {
	Listable = true,
	Transform = FindTeams,
	Validate = ValidateTeams,
	Autocomplete = TeamNames,
	Parse = function(teams: { Team }): { Player }
		return Type.FirstOf(teams):GetPlayers()
	end,
})

const TeamColorType: TypeDefinition<{ Team }, BrickColor> = Type.Define("teamColor", {
	Transform = FindTeams,
	Validate = ValidateTeams,
	Autocomplete = TeamNames,
	Parse = function(teams: { Team }): BrickColor
		return Type.FirstOf(teams).TeamColor
	end,
})

----- Return -----
return table.freeze({
	Team = TeamType,
	Teams = Type.Listable("teams", TeamType),
	TeamPlayers = TeamPlayersType,
	TeamColor = TeamColorType,
	TeamColors = Type.Listable("teamColors", TeamColorType),
})
