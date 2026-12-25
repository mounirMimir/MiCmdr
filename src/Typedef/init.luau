--!strict
-- Every public MiCmdr type, re-exported from one place.

----- Shared -----
const Core = require("@self/Core")
const Client = require("@self/Client")

----- Core -----
export type Store = Core.Store
export type LineOptions = Core.LineOptions
export type AutocompleteOptions = Core.AutocompleteOptions
export type EventHandler = Core.EventHandler
export type HookType = Core.HookType
export type ArgumentKind = Core.ArgumentKind
export type Realm = Core.Realm

----- Types -----
export type TypeSpec<Transformed, Parsed> = Core.TypeSpec<Transformed, Parsed>
export type TypeDefinition<Transformed, Parsed> = Core.TypeDefinition<Transformed, Parsed>
export type ArgumentType<Transformed, Parsed> = Core.ArgumentType<Transformed, Parsed>
export type AnyType = Core.AnyType
export type PrefixEntry = Core.PrefixEntry

----- Commands -----
export type CommandDefinition = Core.CommandDefinition
export type AnyCommand = Core.AnyCommand
export type CommandFilter = Core.CommandFilter
export type CommandGuard = Core.CommandGuard
export type ArgumentDefinition = Core.ArgumentDefinition
export type DynamicArgumentSpec = Core.DynamicArgumentSpec
export type DynamicArgumentResolver = Core.DynamicArgumentResolver
export type ArgumentKey = Core.ArgumentKey
export type Argument<T> = Core.Argument<T>
export type ArgumentGuard<T> = Core.ArgumentGuard<T>
export type ArgumentOptions<T> = Core.ArgumentOptions<T>
export type CommandSpec = Core.CommandSpec
export type Command = Core.Command
export type CommandHandler = Core.CommandHandler
export type DataCollector = Core.DataCollector

----- Contexts -----
export type CommandContext = Core.CommandContext
export type ArgumentContext = Core.ArgumentContext
export type RunOptions = Core.RunOptions

----- Hooks -----
export type RunHook = Core.RunHook
export type VisibilityHook = Core.VisibilityHook
export type HookInstaller = Core.HookInstaller

----- Systems -----
export type Registry = Core.Registry
export type Dispatcher = Core.Dispatcher
export type Runtime = Core.Runtime
export type InterfaceController = Core.InterfaceController

----- Transport -----
export type Transport = Core.Transport
export type ServerTransport = Core.ServerTransport
export type ClientTransport = Core.ClientTransport
export type InvokeRequest = Core.InvokeRequest
export type ServerInvokeHandler = Core.ServerInvokeHandler
export type ClientEventHandler = Core.ClientEventHandler

----- Entry Points -----
export type DataStoreOptions = Core.DataStoreOptions
export type ServerOptions = Client.ServerOptions
export type ClientOptions = Client.ClientOptions
export type CmdrServer = Client.CmdrServer
export type CmdrClient = Client.CmdrClient

return {}
