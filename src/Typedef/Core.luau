--!strict
-- Core types shared by the registry, dispatcher, contexts, types and transports.
-- These types reference each other, so they all live in one module.
-- Public object types expose read-only members; every `*Internal` type adds the
-- private `_Fields` / `__Methods` used by the implementation.

----- Dependencies -----
const Enums = require("../Enums")

export type HookType = Enums.HookType
export type ArgumentKind = Enums.ArgumentKind
export type Realm = Enums.Realm

----- Shared -----
-- Arbitrary per-name state shared by commands (`bind`, `var`, ...). Its shape is owned by the caller.
export type Store = { [any]: any }

export type LineOptions = {
	read Color: Color3?,
	read RichText: boolean?,
}

export type AutocompleteOptions = {
	read IsPartial: boolean?,
}

export type EventHandler = (...any) -> ()

----- Type Definitions -----
-- What you pass to `Type.Define`. `Transformed` is the intermediate value every callback
-- receives, `Parsed` is the value command handlers receive.
export type TypeSpec<Transformed, Parsed> = {
	read DisplayName: string?,
	read Listable: boolean?,
	read Transform: (text: string, executor: Player) -> Transformed,
	read Validate: ((value: Transformed) -> (boolean, string?))?,
	read ValidateOnce: ((value: Transformed) -> (boolean, string?))?,
	read Autocomplete: ((value: Transformed) -> ({ string }, AutocompleteOptions?))?,
	read Parse: (value: Transformed) -> Parsed,
	read Default: ((executor: Player) -> string)?,
	read OperatorAliases: { [string]: string }?,
}

export type PrefixEntry = {
	read Prefix: string,
	read Type: AnyType,
}

export type TypeDefinition<Transformed, Parsed> = {
	read Name: string,
	read DisplayName: string,
	read Listable: boolean,
	read Prefixes: { PrefixEntry },
	read Transform: (text: string, executor: Player) -> Transformed,
	read Validate: ((value: Transformed) -> (boolean, string?))?,
	read ValidateOnce: ((value: Transformed) -> (boolean, string?))?,
	read Autocomplete: ((value: Transformed) -> ({ string }, AutocompleteOptions?))?,
	read Parse: (value: Transformed) -> Parsed,
	read Default: ((executor: Player) -> string)?,
	read OperatorAliases: { [string]: string }?,
}

-- The erased form every TypeDefinition<T, P> is assignable to.
export type AnyType = {
	read Name: string,
	read DisplayName: string,
	read Listable: boolean,
	read Prefixes: { PrefixEntry },
	read Transform: (text: string, executor: Player) -> any,
	read Validate: ((value: any) -> (boolean, string?))?,
	read ValidateOnce: ((value: any) -> (boolean, string?))?,
	read Autocomplete: ((value: any) -> ({ string }, AutocompleteOptions?))?,
	read Parse: (value: any) -> any,
	read Default: ((executor: Player) -> string)?,
	read OperatorAliases: { [string]: string }?,
}

-- What an argument handle needs to know about a type: only what it parses to.
-- Every TypeDefinition<T, Parsed> satisfies it, and keeping it small keeps the solver fast.
export type ArgumentType<Parsed> = {
	read Parse: (value: any) -> Parsed,
}

----- Argument Definitions -----
export type AnyArgumentGuard = (context: CommandContext, value: any, argument: ArgumentContext) -> string?

export type ArgumentDefinition = {
	read Kind: ArgumentKind,
	read Type: AnyType,
	read Name: string,
	read Description: string,
	read Default: any,
	read Guards: { AnyArgumentGuard },
}

export type DynamicArgumentSpec = {
	read Type: AnyType,
	read Name: string,
	read Description: string?,
	read Optional: boolean?,
}

export type DynamicArgumentResolver = (context: CommandContext) -> DynamicArgumentSpec?

export type ArgumentSlot = ArgumentDefinition | DynamicArgumentResolver

----- Argument Handles -----
-- An identity token tying an argument handle to its slot in a command.
export type ArgumentKey = {
	read __ArgumentKey: true,
}

-- A typed handle to one argument, read inside handlers with `context:Get(handle)`.
-- `__Value` only carries `T` for the type checker; it is never called.
export type Argument<T> = {
	read Key: ArgumentKey,
	read Name: string,
	read __Value: () -> T,
}

export type ArgumentGuard<T> = (context: CommandContext, value: T, argument: ArgumentContext) -> string?

export type ArgumentOptions<T> = {
	read Name: string,
	read Description: string?,
	read Guards: { ArgumentGuard<T> }?,
}

----- Command Definitions -----
export type CommandHandler = (context: CommandContext) -> string?
export type DataCollector = (context: CommandContext) -> any
export type CommandGuard = (context: CommandContext) -> string?

-- What you pass to `Command.new`.
export type CommandSpec = {
	read Name: string,
	read Aliases: { string }?,
	read Description: string?,
	read Group: string?,
	read AutoExec: { string }?,
	read Arguments: { Argument<any> }?,
	read Guards: { CommandGuard }?,
	-- Runs on the client. Return a string to finish there, or nil to continue on the server.
	read Client: CommandHandler?,
	-- Collects client-only data before the command is sent; read it with `context:GetData()`.
	read Data: DataCollector?,
}

export type CommandDefinition = {
	read Name: string,
	read Aliases: { string },
	read Description: string,
	read Group: string,
	read AutoExec: { string },
	read Arguments: { ArgumentSlot },
	-- Parallel to Arguments: the key of the handle each slot came from.
	read ArgumentKeys: { ArgumentKey },
	read Guards: { CommandGuard },
	read ClientRun: CommandHandler?,
	read ServerRun: CommandHandler?,
	read Data: DataCollector?,
}

-- The writable view only Core/Command holds.
export type CommandDefinitionInternal = {
	Name: string,
	Aliases: { string },
	Description: string,
	Group: string,
	AutoExec: { string },
	Arguments: { ArgumentSlot },
	ArgumentKeys: { ArgumentKey },
	Guards: { CommandGuard },
	ClientRun: CommandHandler?,
	ServerRun: CommandHandler?,
	Data: DataCollector?,
}

-- What `Command.new` returns and the registry accepts.
export type Command = {
	read Definition: CommandDefinition,
}

export type AnyCommand = Command

export type CommandFilter = (definition: CommandDefinition) -> boolean

----- Hooks -----
export type RunHook = (context: CommandContext) -> string?
-- Return `false` to hide the command from this client's autocomplete and help.
export type VisibilityHook = (context: CommandContext) -> boolean?

export type HookEntry<Callback> = {
	read Callback: Callback,
	read Priority: number,
}

-- What a hooks module returns, so it can run on both realms.
export type HookInstaller = (registry: Registry) -> ()

----- Argument Context -----
export type ArgumentContextPublicMethods<self> = {
	read Validate: (self: self, isFinal: boolean?) -> (boolean, string?),
	read GetAutocomplete: (self: self) -> ({ string }, AutocompleteOptions),
	read GetTransformedValue: (self: self, segment: number) -> any,
	read GetValue: (self: self) -> any,
}

export type ArgumentContext = {
	read Command: CommandContext,
	read Definition: ArgumentDefinition,
	read Type: AnyType,
	read Name: string,
	read Description: string,
	read Required: boolean,
	read Executor: Player,
	read RawValue: string,
	read Prefix: string,
	read RawSegments: { string },
	read TransformedValues: { any },
	read TextSegmentInProgress: string,
	read RawSegmentsAreAutocomplete: boolean,
} & ArgumentContextPublicMethods<any>

----- Command Context -----
export type RunOptions = {
	read Data: any?,
	read IsHuman: boolean?,
}

export type CommandContextOptions = {
	read Cmdr: Runtime,
	read Definition: CommandDefinition,
	read Alias: string,
	read Executor: Player,
	read RawText: string,
	read RawArguments: { string },
	read Data: any?,
}

export type CommandContextPublicMethods<self = any> = {
	read Parse: (self: self, allowIncompleteArguments: boolean?) -> (boolean, string?),
	read Validate: (self: self, isFinal: boolean?) -> (boolean, string),
	read Run: (self: self) -> string,
	read GetArgument: (self: self, index: number) -> ArgumentContext?,
	read GetLastArgument: (self: self) -> ArgumentContext?,
	read Get: <T>(self: self, argument: Argument<T>) -> T,
	read GatherArgumentValues: (self: self) -> ({ any }, number),
	read GetData: (self: self) -> any,
	read GetResponse: (self: self) -> string?,
	read GetStore: (self: self, name: string) -> Store,
	read SendEvent: (self: self, player: Player, event: string, ...any) -> (),
	read BroadcastEvent: (self: self, event: string, ...any) -> (),
	read Reply: (self: self, text: string, options: (LineOptions | Color3)?) -> (),
	read HasImplementation: (self: self) -> boolean,
}

export type CommandContext = {
	read Cmdr: Runtime,
	read Definition: CommandDefinition,
	read Name: string,
	read Alias: string,
	read Group: string,
	read Executor: Player,
	read RawText: string,
	read RawArguments: { string },
	read Arguments: { ArgumentContext },
	-- Free-form state hooks and guards can share during one run.
	read State: Store,
} & CommandContextPublicMethods

----- Registry -----
export type RegistryPublicMethods<self = any> = {
	-- Types
	read RegisterType: (self: self, typeDefinition: AnyType) -> (),
	read RegisterTypes: (self: self, typeDefinitions: { AnyType }) -> (),
	read RegisterTypeAlias: (self: self, name: string, typeDefinition: AnyType) -> (),
	read AddTypePrefix: (self: self, typeDefinition: AnyType, prefix: string, prefixedType: AnyType) -> (),
	read RegisterTypeModule: (self: self, module: ModuleScript) -> (),
	read RegisterTypesIn: (self: self, container: Instance) -> (),
	read GetType: (self: self, name: string) -> AnyType?,
	-- Resolves `name` or `name prefix otherName ...` (e.g. `player @ positionVector3`).
	read ResolveTypeExpression: (self: self, expression: string) -> AnyType?,
	read GetTypeNames: (self: self) -> { string },

	-- Commands
	read RegisterCommand: (self: self, command: AnyCommand, isDefault: boolean?) -> boolean,
	read RegisterCommandModule: (self: self, module: ModuleScript, filter: CommandFilter?) -> boolean,
	read RegisterCommandsIn: (self: self, container: Instance, filter: CommandFilter?) -> (),
	read RegisterServerHandlersIn: (self: self, container: Instance) -> (),
	read RegisterDefaultCommands: (self: self, groupsOrFilter: ({ string } | CommandFilter)?) -> (),
	read GetCommand: (self: self, name: string) -> CommandDefinition?,
	read GetCommands: (self: self) -> { CommandDefinition },
	read GetCommandNames: (self: self, includeAliases: boolean?) -> { string },
	read IsCommandHidden: (self: self, definition: CommandDefinition) -> boolean,
	read IsDefaultCommand: (self: self, definition: CommandDefinition) -> boolean,
	read SetCommandHidden: (self: self, definition: CommandDefinition, hidden: boolean) -> (),

	-- Hooks
	read RegisterHook: (self: self, hookType: HookType, callback: RunHook, priority: number?) -> (),
	read RegisterVisibilityHook: (self: self, callback: VisibilityHook, priority: number?) -> (),
	read RegisterHookModule: (self: self, module: ModuleScript) -> (),
	read RegisterHooksIn: (self: self, container: Instance) -> (),
	read GetHooks: (self: self, hookType: HookType) -> { HookEntry<RunHook> },
	read GetVisibilityHooks: (self: self) -> { HookEntry<VisibilityHook> },

	-- State
	read GetStore: (self: self, name: string) -> Store,
}

export type Registry = RegistryPublicMethods

----- Dispatcher -----
export type DispatcherPublicMethods<self = any> = {
	read Evaluate: (
		self: self,
		text: string,
		executor: Player,
		allowIncompleteArguments: boolean?,
		data: any?
	) -> (CommandContext?, string?),
	read EvaluateAndRun: (self: self, text: string, executor: Player?, options: RunOptions?) -> string,
	read Run: (self: self, ...string) -> string,
	read Send: (self: self, text: string, data: any?) -> string,
	read SendEvent: (self: self, player: Player, event: string, ...any) -> (),
	read BroadcastEvent: (self: self, event: string, ...any) -> (),
	read RunGuards: (self: self, context: CommandContext) -> string?,
	read RunHooks: (self: self, hookType: HookType, context: CommandContext) -> string?,
	read IsCommandVisible: (self: self, definition: CommandDefinition) -> boolean,
	read RunBeforeCommandRegisterHooks: (self: self, player: Player?) -> (),
	read GetHistory: (self: self) -> { string },
}

export type Dispatcher = DispatcherPublicMethods

----- Transport -----
export type InvokeRequest = {
	read Text: string,
	read Data: any,
}

export type ServerInvokeHandler = (player: Player, request: InvokeRequest) -> string
export type ClientEventHandler = (event: string, ...any) -> ()

--[[
	Settings for the data store behind the `var` commands. Every field is optional and falls
	back to the default in `Names.Persistence`.
	  - `Name`: the data store name.
	  - `KeyPrefix`: prefix of the namespace of every key (default `var_`).
	  - `GlobalNamespace`: namespace used by game-wide `$` keys (default `global`).
]]
export type DataStoreOptions = {
	read Name: string?,
	read KeyPrefix: string?,
	read GlobalNamespace: string?,
}

export type ServerTransport<self = any> = {
	read SetInvokeHandler: (self: self, handler: ServerInvokeHandler) -> (),
	read FireClient: (self: self, player: Player, event: string, ...any) -> (),
	read FireAllClients: (self: self, event: string, ...any) -> (),
	read Destroy: (self: self) -> (),
}

export type ClientTransport<self = any> = {
	-- Returns `false` and a reason when the request could not reach the server.
	read InvokeServer: (self: self, request: InvokeRequest) -> (boolean, string),
	read SetEventHandler: (self: self, handler: ClientEventHandler) -> (),
	read Destroy: (self: self) -> (),
}

-- Both halves must be created from the same Transport on each realm.
export type Transport = {
	read CreateServer: () -> ServerTransport,
	read CreateClient: () -> ClientTransport,
}

----- Interface -----
-- The part of the console that commands and the dispatcher talk to.
export type InterfaceController<self = any> = {
	read Show: (self: self) -> (),
	read Hide: (self: self) -> (),
	read Toggle: (self: self) -> (),
	read IsVisible: (self: self) -> boolean,
	read AddLine: (self: self, text: string, options: LineOptions?) -> (),
	read ClearLines: (self: self) -> (),
}

----- Runtime -----
-- One per realm. Commands reach it through `context.Cmdr`.
export type RuntimePublicMethods<self = any> = {
	read GetInterface: (self: self) -> InterfaceController?,
	read GetEventHandler: (self: self, event: string) -> EventHandler?,
	read GetServerTransport: (self: self) -> ServerTransport?,
	read GetClientTransport: (self: self) -> ClientTransport?,
}

export type Runtime = {
	read Realm: Realm,
	read IsServer: boolean,
	read IsClient: boolean,
	read Registry: Registry,
	read Dispatcher: Dispatcher,
} & RuntimePublicMethods<any>

return {}
