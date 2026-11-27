--!strict
--==============================================================
-- MiCmdr Module
-- Author: Mimir
-- Created: 2026
-- Version: 1.0.0
-- MIT License
-- A strictly typed rewrite of Cmdr (https://github.com/evaera/Cmdr) by Eryn L. K.
-- AI GENERATED
--==============================================================

--- Typedef ---
const Typedef = require("@self/Typedef")

export type TypeDefinition<Transformed, Parsed> = Typedef.TypeDefinition<Transformed, Parsed>
export type TypeSpec<Transformed, Parsed> = Typedef.TypeSpec<Transformed, Parsed>
export type ArgumentType<Parsed> = Typedef.ArgumentType<Parsed>
export type AnyType = Typedef.AnyType
export type AnyCommand = Typedef.AnyCommand
export type Command = Typedef.Command
export type CommandSpec = Typedef.CommandSpec
export type CommandHandler = Typedef.CommandHandler
export type Argument<T> = Typedef.Argument<T>
export type CommandDefinition = Typedef.CommandDefinition
export type CommandContext = Typedef.CommandContext
export type ArgumentContext = Typedef.ArgumentContext
export type ArgumentGuard<T> = Typedef.ArgumentGuard<T>
export type ArgumentOptions<T> = Typedef.ArgumentOptions<T>
export type CommandGuard = Typedef.CommandGuard
export type RunHook = Typedef.RunHook
export type VisibilityHook = Typedef.VisibilityHook
export type HookInstaller = Typedef.HookInstaller
export type HookType = Typedef.HookType
export type Registry = Typedef.Registry
export type Dispatcher = Typedef.Dispatcher
export type Runtime = Typedef.Runtime
export type Transport = Typedef.Transport
export type ServerTransport = Typedef.ServerTransport
export type ClientTransport = Typedef.ClientTransport
export type DataStoreOptions = Typedef.DataStoreOptions
export type ServerOptions = Typedef.ServerOptions
export type ClientOptions = Typedef.ClientOptions
export type CmdrServer = Typedef.CmdrServer
export type CmdrClient = Typedef.CmdrClient
export type Store = Typedef.Store
export type LineOptions = Typedef.LineOptions

--- MiCmdr ---
return table.freeze({
	-- Entry points
	Server = require("@self/Server"),
	Client = require("@self/Client"),

	-- Building commands and types
	Command = require("@self/Core/Command"),
	Argument = require("@self/Core/Argument"),
	Type = require("@self/Core/Type"),
	Types = require("@self/Types").Types,
	Guards = require("@self/Guards"),

	-- Enums, transports and shared constants
	Enums = require("@self/Enums"),
	Transport = require("@self/Transport"),
	Groups = require("@self/Constants/Groups"),

	-- Helpers commands commonly need
	Util = table.freeze({
		Text = require("@self/Core/Util/Text"),
		Fuzzy = require("@self/Core/Util/Fuzzy"),
		Tokenizer = require("@self/Core/Util/Tokenizer"),
		CommandString = require("@self/Core/Util/CommandString"),
		Mutex = require("@self/Core/Util/Mutex"),
	}),
})
