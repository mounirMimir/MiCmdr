--!strict
-- Core types shared by the registry, dispatcher, contexts, types and transports.
-- These types reference each other, so they all live in one module.
-- Every object has one concrete type on purpose: methods typed `self: any` lose their generics on
-- `:` calls. Fields starting with `_` are internal, don't touch them from outside.

----- Shared -----
const Enums = require("../Enums")

----- Types -----
export type HookType = Enums.HookType
export type ArgumentKind = Enums.ArgumentKind
export type Realm = Enums.Realm

----- Common -----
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
-- Every TypeDefinition satisfies it, and keeping it small keeps the solver fast. `Transformed` is
-- named because the solver would otherwise mix it into `Parsed` (`number?` instead of `number`).
export type ArgumentType<Transformed, Parsed> = {
	read Parse: (value: Transformed) -> Parsed,
}

----- Argument Definitions -----
export type AnyArgumentGuard = (context: CommandContext, value: any, argument: ArgumentContext) -> string?

export type ArgumentDefinition = {
	read Kind: ArgumentKind,
	read Type: AnyType,
	read Name: string,
	read Description: string,
	read Default: any,
	read Guards: { read AnyArgumentGuard },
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
	read _ArgumentKey: true,
}

-- A typed handle to one argument, read inside handlers with `context:Get(handle)`.
-- `_Value` only carries `T` for the type checker; it is never called.
export type Argument<T> = {
	read Key: ArgumentKey,
	read Name: string,
	read _Value: () -> T,
}

export type ArgumentGuard<T> = (context: CommandContext, value: T, argument: ArgumentContext) -> string?

-- If the type checker rejects an optional argument's options, add `Guards = {}`: it trips over the
-- missing field, and an empty list means the same.
export type ArgumentOptions<T> = {
	read Name: string,
	read Description: string?,
	-- Read-only so that a guard for a wider type, such as `ArgumentGuard<unknown>`, fits any argument
	-- without widening its value.
	read Guards: { read ArgumentGuard<T> }?,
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
export type ArgumentContext = {
	--> public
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

	--> methods
	read Validate: (self: ArgumentContext, isFinal: boolean?) -> (boolean, string?),
	read GetAutocomplete: (self: ArgumentContext) -> ({ string }, AutocompleteOptions),
	read GetTransformedValue: (self: ArgumentContext, segment: number) -> any,
	read GetValue: (self: ArgumentContext) -> any,
}

export type ArgumentContextClass = {
	read new: (command: CommandContext, definition: ArgumentDefinition, rawValue: string) -> ArgumentContext,
}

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

export type CommandContext = {
	--> public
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

	--> private
	_Data: any,
	_Values: { any }?,
	_Response: string?,
	_Validated: boolean,
	_FinalValidated: boolean,

	--> methods
	read Parse: (self: CommandContext, allowIncompleteArguments: boolean?) -> (boolean, string?),
	read Validate: (self: CommandContext, isFinal: boolean?) -> (boolean, string),
	read Run: (self: CommandContext) -> string,
	read GetArgument: (self: CommandContext, index: number) -> ArgumentContext?,
	read GetLastArgument: (self: CommandContext) -> ArgumentContext?,
	read Get: <T>(self: CommandContext, argument: Argument<T>) -> T,
	read GatherArgumentValues: (self: CommandContext) -> ({ any }, number),
	read GetData: (self: CommandContext) -> any,
	read GetResponse: (self: CommandContext) -> string?,
	read GetStore: (self: CommandContext, name: string) -> Store,
	read SendEvent: (self: CommandContext, player: Player, event: string, ...any) -> (),
	read BroadcastEvent: (self: CommandContext, event: string, ...any) -> (),
	read Reply: (self: CommandContext, text: string, options: (LineOptions | Color3)?) -> (),
	read HasImplementation: (self: CommandContext) -> boolean,
}

export type CommandContextClass = {
	read new: (options: CommandContextOptions) -> CommandContext,
}

----- Registry -----
export type Registry = {
	--> private
	_Runtime: Runtime?,
	_Types: { [string]: AnyType },
	_TypeAliases: { [string]: AnyType },
	_Commands: { [string]: CommandDefinition },
	_CommandList: { CommandDefinition },
	_Hidden: { [CommandDefinition]: true },
	_Defaults: { [CommandDefinition]: true },
	_Hooks: { [HookType]: { HookEntry<RunHook> } },
	_VisibilityHooks: { HookEntry<VisibilityHook> },
	_Stores: { [string]: Store },
	_AutoExecBuffer: { { string } },
	_AutoExecScheduled: boolean,

	--> Types
	read RegisterType: (self: Registry, typeDefinition: AnyType) -> (),
	read RegisterTypes: (self: Registry, typeDefinitions: { AnyType }) -> (),
	read RegisterTypeAlias: (self: Registry, name: string, typeDefinition: AnyType) -> (),
	read AddTypePrefix: (self: Registry, typeDefinition: AnyType, prefix: string, prefixedType: AnyType) -> (),
	read RegisterTypeModule: (self: Registry, module: ModuleScript) -> (),
	read RegisterTypesIn: (self: Registry, container: Instance) -> (),
	read GetType: (self: Registry, name: string) -> AnyType?,
	-- Resolves `name` or `name prefix otherName ...` (e.g. `player @ positionVector3`).
	read ResolveTypeExpression: (self: Registry, expression: string) -> AnyType?,
	read GetTypeNames: (self: Registry) -> { string },

	--> Commands
	read RegisterCommand: (self: Registry, command: AnyCommand, isDefault: boolean?) -> boolean,
	read RegisterCommandModule: (self: Registry, module: ModuleScript, filter: CommandFilter?) -> boolean,
	read RegisterCommandsIn: (self: Registry, container: Instance, filter: CommandFilter?) -> (),
	read RegisterServerHandlersIn: (self: Registry, container: Instance) -> (),
	read RegisterDefaultCommands: (self: Registry, groupsOrFilter: ({ string } | CommandFilter)?) -> (),
	read GetCommand: (self: Registry, name: string) -> CommandDefinition?,
	read GetCommands: (self: Registry) -> { CommandDefinition },
	read GetCommandNames: (self: Registry, includeAliases: boolean?) -> { string },
	read IsCommandHidden: (self: Registry, definition: CommandDefinition) -> boolean,
	read IsDefaultCommand: (self: Registry, definition: CommandDefinition) -> boolean,
	read SetCommandHidden: (self: Registry, definition: CommandDefinition, hidden: boolean) -> (),

	--> Hooks
	read RegisterHook: (self: Registry, hookType: HookType, callback: RunHook, priority: number?) -> (),
	read RegisterVisibilityHook: (self: Registry, callback: VisibilityHook, priority: number?) -> (),
	read RegisterHookModule: (self: Registry, module: ModuleScript) -> (),
	read RegisterHooksIn: (self: Registry, container: Instance) -> (),
	read GetHooks: (self: Registry, hookType: HookType) -> { HookEntry<RunHook> },
	read GetVisibilityHooks: (self: Registry) -> { HookEntry<VisibilityHook> },

	--> State
	read GetStore: (self: Registry, name: string) -> Store,
}

export type RegistryClass = {
	read new: () -> Registry,
}

----- Dispatcher -----
export type Dispatcher = {
	--> private
	_Runtime: Runtime?,
	_HasWarnedAboutHooks: boolean,

	--> methods
	read Evaluate: (
		self: Dispatcher,
		text: string,
		executor: Player,
		allowIncompleteArguments: boolean?,
		data: any?
	) -> (CommandContext?, string?),
	read EvaluateAndRun: (self: Dispatcher, text: string, executor: Player?, options: RunOptions?) -> string,
	read Run: (self: Dispatcher, ...string) -> string,
	read Send: (self: Dispatcher, text: string, data: any?) -> string,
	read SendEvent: (self: Dispatcher, player: Player, event: string, ...any) -> (),
	read BroadcastEvent: (self: Dispatcher, event: string, ...any) -> (),
	read RunGuards: (self: Dispatcher, context: CommandContext) -> string?,
	read RunHooks: (self: Dispatcher, hookType: HookType, context: CommandContext) -> string?,
	read IsCommandVisible: (self: Dispatcher, definition: CommandDefinition) -> boolean,
	read RunBeforeCommandRegisterHooks: (self: Dispatcher, player: Player?) -> (),
	read GetHistory: (self: Dispatcher) -> { string },
}

export type DispatcherClass = {
	read new: () -> Dispatcher,
}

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

-- Transports and the interface are contracts, not classes: `self` is `any` so that an implementation
-- can use its own object type.
export type ServerTransport = {
	read SetInvokeHandler: (self: any, handler: ServerInvokeHandler) -> (),
	read FireClient: (self: any, player: Player, event: string, ...any) -> (),
	read FireAllClients: (self: any, event: string, ...any) -> (),
	read Destroy: (self: any) -> (),
}

export type ClientTransport = {
	-- Returns `false` and a reason when the request could not reach the server.
	read InvokeServer: (self: any, request: InvokeRequest) -> (boolean, string),
	read SetEventHandler: (self: any, handler: ClientEventHandler) -> (),
	read Destroy: (self: any) -> (),
}

-- Both halves must be created from the same Transport on each realm.
export type Transport = {
	read CreateServer: () -> ServerTransport,
	read CreateClient: () -> ClientTransport,
}

----- Interface -----
-- The part of the console that commands and the dispatcher talk to.
export type InterfaceController = {
	read Show: (self: any) -> (),
	read Hide: (self: any) -> (),
	read Toggle: (self: any) -> (),
	read IsVisible: (self: any) -> boolean,
	read AddLine: (self: any, text: string, options: LineOptions?) -> (),
	read ClearLines: (self: any) -> (),
}

----- Runtime -----
-- One per realm. Commands reach it through `context.Cmdr`.
export type Runtime = {
	--> public
	read Realm: Realm,
	read IsServer: boolean,
	read IsClient: boolean,
	read Registry: Registry,
	read Dispatcher: Dispatcher,

	--> private
	_Interface: InterfaceController?,
	_EventHandlers: { [string]: EventHandler },
	_ServerTransport: ServerTransport?,
	_ClientTransport: ClientTransport?,

	--> methods
	read GetInterface: (self: Runtime) -> InterfaceController?,
	read GetEventHandler: (self: Runtime, event: string) -> EventHandler?,
	read GetServerTransport: (self: Runtime) -> ServerTransport?,
	read GetClientTransport: (self: Runtime) -> ClientTransport?,
}

export type RuntimeClass = {
	read new: () -> Runtime,
}

return {}
