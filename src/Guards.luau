--!strict
----- Services -----
const Players = game:GetService "Players"
const RunService = game:GetService "RunService"

----- Shared -----
const DataStore = require("./Core/Util/DataStore")
const Text = require("./Core/Util/Text")
const Messages = require("./Constants/Messages")
const Names = require("./Constants/Names")
const Syntax = require("./Constants/Syntax")

----- Types -----
const Core = require("./Typedef/Core")

type CommandContext = Core.CommandContext
type CommandGuard = Core.CommandGuard
type ArgumentContext = Core.ArgumentContext
type ArgumentGuard<T> = Core.ArgumentGuard<T>

----- CONFIG -----
const IS_SERVER = RunService:IsServer()
const UNPUBLISHED_PLACE_ID = 0

----- Helpers -----
const function HasCharacter(player: Player): boolean
	const character = player.Character
	return character ~= nil and character:FindFirstChild(Names.Instances.HUMANOID_ROOT_PART) ~= nil
end

const function CanVerify(player: Player): boolean
	-- With streaming on, clients can only see their own character reliably.
	return IS_SERVER or not workspace.StreamingEnabled or player == Players.LocalPlayer
end

const function CollectPlayers(value: unknown): { Player }?
	if typeof(value) == "Instance" and value:IsA "Player" then
		return { value }
	end

	if typeof(value) == "table" then
		const players: { Player } = {}
		for _, entry in value do
			if typeof(entry) == "Instance" and entry:IsA "Player" then
				table.insert(players, entry)
			end
		end
		return if #players > 0 then players else nil
	end

	return nil
end

----- Guards -----
--[[ 
	Built-in guards, exposed as `MiCmdr.Guards`.
	
	Argument guards go in an argument's `Guards` option and receive its parsed value:
	
		Argument.new(Types.String, { Name = "Text", Guards = { Guards.NonEmptyString } })

	Command guards go in the command's `Guards` list and receive only the context.
]]
const Guards: {
	read ExecutorHasCharacter: CommandGuard,
	read TargetHasCharacter: ArgumentGuard<unknown>,
	read NonEmptyString: ArgumentGuard<string>,
	read IsDataStoreAvailable: ArgumentGuard<string>,
	read MaxStringLength: (number) -> ArgumentGuard<string>,
	read MaxArrayLength: (number) -> ArgumentGuard<{ read unknown }>,
	read NotEquals: <T>(T) -> ArgumentGuard<T>,
} =
	table.freeze {

		--- The executor must have a character.
		ExecutorHasCharacter = function(context: CommandContext): string?
			if CanVerify(context.Executor) and not HasCharacter(context.Executor) then
				return Messages.Guards.NO_CHARACTER_SELF
			end
			return nil
		end,

		--[[
			Every player in a Player or { Player } argument must have a character. Other values
			(e.g. the position half of `playerOrPosition`) pass.
		]]
		TargetHasCharacter = function(_context: CommandContext, value: unknown, _argument: ArgumentContext): string?
			const players = CollectPlayers(value)
			if players == nil then
				return nil
			end

			for _, player in players do
				if CanVerify(player) and not HasCharacter(player) then
					return if #players == 1
						then Messages.Guards.NO_CHARACTER_TARGET
						else Messages.Guards.NO_CHARACTER_TARGETS
				end
			end

			return nil
		end,

		--- The string must contain something other than whitespace.
		NonEmptyString = function(_context: CommandContext, value: string, argument: ArgumentContext): string?
			return if Text.IsBlank(value) then Messages.Guards.NON_EMPTY_STRING(argument.Name) else nil
		end,

		--- Saved `var` keys need a published place with data stores enabled.
		IsDataStoreAvailable = function(_context: CommandContext, key: string, _argument: ArgumentContext): string?
			local name = key
			if string.sub(name, 1, #Syntax.StoredKeys.GAME_WIDE) == Syntax.StoredKeys.GAME_WIDE then
				name = string.sub(name, #Syntax.StoredKeys.GAME_WIDE + 1)
			end
			if string.sub(name, 1, #Syntax.StoredKeys.UNSAVED) == Syntax.StoredKeys.UNSAVED then
				return nil
			end

			const available = if IS_SERVER then DataStore.Get() ~= nil else game.PlaceId ~= UNPUBLISHED_PLACE_ID
			return if available then nil else Messages.Guards.DATA_STORE_UNAVAILABLE
		end,

		--- Limits a string to `maxLength` characters.
		MaxStringLength = function(maxLength: number)
			return function(_context: CommandContext, value: string, argument: ArgumentContext): string?
				return if #value > maxLength then Messages.Guards.MAX_STRING_LENGTH(argument.Name, maxLength) else nil
			end
		end,

		--- Limits a list argument to `maxCount` items.
		MaxArrayLength = function(maxCount: number)
			return function(_context: CommandContext, value: { read unknown }, argument: ArgumentContext): string?
				return if #value > maxCount then Messages.Guards.MAX_ARRAY_LENGTH(argument.Name, maxCount) else nil
			end
		end,

		--- Rejects one specific value.
		NotEquals = function<T>(forbidden)
			return function(_context: CommandContext, value: T, argument: ArgumentContext): string?
				return if value == forbidden
					then Messages.Guards.NOT_EQUALS(argument.Name, tostring(forbidden))
					else nil
			end
		end,
	}

----- Return -----
return Guards
