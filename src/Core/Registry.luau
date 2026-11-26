--!strict
-- Keeps track of every type, command and hook MiCmdr knows about on this realm.

----- Services -----
const RunService = game:GetService("RunService")

----- Typedef -----
const Core = require("../Typedef/Core")

type Registry = Core.Registry
type Runtime = Core.Runtime
type AnyType = Core.AnyType
type AnyCommand = Core.AnyCommand
type CommandDefinition = Core.CommandDefinition
type CommandFilter = Core.CommandFilter
type HookType = Core.HookType
type RunHook = Core.RunHook
type VisibilityHook = Core.VisibilityHook
type HookEntry<Callback> = Core.HookEntry<Callback>
type PrefixEntry = Core.PrefixEntry
type Store = Core.Store

type PrivateAttributes = {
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
}

type PrivateMethods<self> = {
	read __AttachRuntime: (self: self, runtime: Runtime) -> (),
	read __GetRuntime: (self: self) -> Runtime,
	read __EnsureType: (self: self, typeDefinition: AnyType) -> (),
	read __QueueAutoExec: (self: self, lines: { string }) -> (),
	read __FlushAutoExec: (self: self) -> (),
	read __RemoveCommandKeys: (self: self, definition: CommandDefinition) -> (),
}

export type RegistryInternal = Registry & PrivateAttributes & PrivateMethods<any>

type RegistryClass = {
	read new: () -> RegistryInternal,
}

----- Dependencies -----
const Enums = require("../Enums")
const Limits = require("../Constants/Limits")
const Messages = require("../Constants/Messages")
const Names = require("../Constants/Names")
const Patterns = require("../Constants/Patterns")
const Manifest = require("./Manifest")
const Type = require("./Type")
const Text = require("./Util/Text")
const RequireModule = require("./Util/RequireModule")

----- Constants -----
const IS_SERVER = RunService:IsServer()
const IS_CLIENT = RunService:IsClient()
const ERROR_LEVEL = Limits.CALLER_ERROR_LEVEL
const EXPECTED_COMMAND = "Command or { Command = Command }"
const EXPECTED_TYPE = "TypeDefinition or array of TypeDefinitions"
const EXPECTED_HOOK = "function(registry)"
const EXPECTED_TYPE_DEFINITION = "TypeDefinition"
const EXPECTED_HOOK_TYPE = "HookType"
const TYPE_EXPRESSION_BASE = 1
const TYPE_EXPRESSION_STEP = 2

----- Functions -----
const function Fail(message: string): never
	error(`{Names.LOG_PREFIX} {message}`, ERROR_LEVEL)
end

const function AssertServer(api: string)
	if not IS_SERVER then
		Fail(Messages.Errors.SERVER_ONLY(api))
	end
end

const function SortByPriority<Callback>(a: HookEntry<Callback>, b: HookEntry<Callback>): boolean
	return a.Priority < b.Priority
end

const function IsTypeDefinition(value: any): boolean
	return typeof(value) == "table" and typeof(value.Name) == "string" and typeof(value.Parse) == "function"
end

const function IsCommand(value: any): boolean
	return typeof(value) == "table" and typeof(value.Definition) == "table"
end

-- A command module returns either the command or a table of handles with a `Command` field.
const function ExtractCommand(value: any): AnyCommand?
	if IsCommand(value) then
		return value
	end

	if typeof(value) == "table" and IsCommand(value.Command) then
		return value.Command
	end

	return nil
end

const function ForEachModule(container: Instance, callback: (module: ModuleScript) -> ())
	for _, child in container:GetChildren() do
		if child:IsA("ModuleScript") then
			callback(child)
		else
			ForEachModule(child, callback)
		end
	end
end

const function ToFilter(groupsOrFilter: ({ string } | CommandFilter)?): CommandFilter?
	if typeof(groupsOrFilter) == "function" then
		return groupsOrFilter
	end

	if typeof(groupsOrFilter) == "table" then
		const groups: { [string]: true } = {}
		for _, group in groupsOrFilter do
			groups[group] = true
		end
		return function(definition: CommandDefinition): boolean
			return groups[definition.Group] == true
		end
	end

	return nil
end

----- Class -----
const PrivateMethods: PrivateMethods<RegistryInternal> = {
	__AttachRuntime = function(self, runtime)
		self._Runtime = runtime
	end,

	__GetRuntime = function(self)
		const runtime = self._Runtime
		if runtime == nil then
			Fail(Messages.Errors.NOT_STARTED(Names.PACKAGE))
		end
		return runtime :: Runtime
	end,

	-- Registers a type (and the types behind its prefixes) the first time a command uses it.
	__EnsureType = function(self, typeDefinition)
		if self._Types[typeDefinition.Name] == nil then
			self._Types[typeDefinition.Name] = typeDefinition
		end

		for _, entry in typeDefinition.Prefixes do
			if self._Types[entry.Type.Name] == nil then
				self:__EnsureType(entry.Type)
			end
		end
	end,

	__QueueAutoExec = function(self, lines)
		table.insert(self._AutoExecBuffer, lines)
		if self._AutoExecScheduled then
			return
		end

		-- Wait a frame so every command registered this frame exists before auto-exec runs.
		self._AutoExecScheduled = true
		RunService.Heartbeat:Once(function()
			self:__FlushAutoExec()
		end)
	end,

	__FlushAutoExec = function(self)
		const buffer = self._AutoExecBuffer
		self._AutoExecBuffer = {}
		self._AutoExecScheduled = false

		const dispatcher = self:__GetRuntime().Dispatcher
		for _, lines in buffer do
			for _, line in lines do
				dispatcher:EvaluateAndRun(line)
			end
		end
	end,

	__RemoveCommandKeys = function(self, definition)
		if self._Commands[string.lower(definition.Name)] == definition then
			self._Commands[string.lower(definition.Name)] = nil
		end
		for _, alias in definition.Aliases do
			if self._Commands[string.lower(alias)] == definition then
				self._Commands[string.lower(alias)] = nil
			end
		end
	end,
}

const PublicMethods: Core.RegistryPublicMethods<RegistryInternal> = {
	----- Types -----
	RegisterType = function(self, typeDefinition)
		if not IsTypeDefinition(typeDefinition) then
			Fail(
				Messages.Errors.INVALID_ARGUMENT(
					Limits.FIRST_ARGUMENT,
					EXPECTED_TYPE_DEFINITION,
					typeof(typeDefinition)
				)
			)
		end

		const name = typeDefinition.Name
		if not string.find(name, Patterns.TYPE_NAME) then
			Fail(Messages.Errors.INVALID_TYPE_NAME(name))
		end

		const existing = self._Types[name]
		if existing == typeDefinition then
			return
		end
		if existing ~= nil then
			Fail(Messages.Errors.TYPE_ALREADY_REGISTERED(name))
		end

		self._Types[name] = typeDefinition
	end,

	RegisterTypes = function(self, typeDefinitions)
		for _, typeDefinition in typeDefinitions do
			self:RegisterType(typeDefinition)
		end
	end,

	RegisterTypeAlias = function(self, name, typeDefinition)
		if self._TypeAliases[name] ~= nil or self._Types[name] ~= nil then
			Fail(Messages.Errors.TYPE_ALIAS_EXISTS(name))
		end
		self._TypeAliases[name] = typeDefinition
	end,

	AddTypePrefix = function(self, typeDefinition, prefix, prefixedType)
		table.insert(typeDefinition.Prefixes, {
			Prefix = prefix,
			Type = prefixedType,
		})
		self:__EnsureType(prefixedType)
	end,

	RegisterTypeModule = function(self, module)
		const result = RequireModule(module)

		if IsTypeDefinition(result) then
			self:RegisterType(result :: AnyType)
		elseif typeof(result) == "table" then
			for _, entry in result :: { any } do
				if not IsTypeDefinition(entry) then
					Fail(Messages.Errors.INVALID_MODULE_RETURN(module.Name, EXPECTED_TYPE, typeof(entry)))
				end
				self:RegisterType(entry :: AnyType)
			end
		else
			Fail(Messages.Errors.INVALID_MODULE_RETURN(module.Name, EXPECTED_TYPE, typeof(result)))
		end

		if IS_SERVER then
			Manifest.PublishModule(Names.Instances.MANIFEST_TYPES, module)
		end
	end,

	RegisterTypesIn = function(self, container)
		ForEachModule(container, function(module)
			self:RegisterTypeModule(module)
		end)
	end,

	GetType = function(self, name)
		return self._Types[name] or self._TypeAliases[name]
	end,

	ResolveTypeExpression = function(self, expression)
		const tokens = Text.SplitSimple(expression)
		const base = self:GetType(tokens[TYPE_EXPRESSION_BASE] or "")
		if base == nil then
			return nil
		end

		const prefixes: { PrefixEntry } = {}
		for index = TYPE_EXPRESSION_BASE + 1, #tokens, TYPE_EXPRESSION_STEP do
			const prefixedType = self:GetType(tokens[index + 1] or "")
			if prefixedType == nil then
				return nil
			end
			table.insert(prefixes, {
				Prefix = tokens[index],
				Type = prefixedType,
			})
		end

		return if #prefixes == 0 then base else Type.Extended(base, prefixes)
	end,

	GetTypeNames = function(self)
		const names: { string } = {}
		for name in self._Types do
			table.insert(names, name)
		end
		table.sort(names)
		return names
	end,

	----- Commands -----
	RegisterCommand = function(self, command, isDefault)
		if not IsCommand(command) then
			Fail(Messages.Errors.INVALID_ARGUMENT(Limits.FIRST_ARGUMENT, EXPECTED_COMMAND, typeof(command)))
		end

		const definition = command.Definition
		const key = string.lower(definition.Name)
		const existing = self._Commands[key]

		if existing == definition then
			return true
		end

		for _, slot in definition.Arguments do
			if typeof(slot) ~= "function" then
				self:__EnsureType(slot.Type)
			end
		end

		if existing then
			const existingIsDefault = self._Defaults[existing] == true

			if isDefault and not existingIsDefault then
				warn(`{Names.LOG_PREFIX} {Messages.Warnings.DEFAULT_IGNORED(definition.Name)}`)
				return false
			elseif not isDefault and existingIsDefault then
				warn(`{Names.LOG_PREFIX} {Messages.Warnings.DEFAULT_REPLACED(definition.Name)}`)
			elseif not isDefault then
				warn(`{Names.LOG_PREFIX} {Messages.Warnings.CUSTOM_OVERWRITTEN(definition.Name)}`)
			else
				warn(`{Names.LOG_PREFIX} {Messages.Warnings.DEFAULT_OVERWRITTEN(definition.Name)}`)
			end

			self:__RemoveCommandKeys(existing)
			self._Defaults[existing] = nil
			self._Hidden[existing] = nil

			const index = table.find(self._CommandList, existing)
			if index then
				self._CommandList[index] = definition
			else
				table.insert(self._CommandList, definition)
			end
		else
			table.insert(self._CommandList, definition)
		end

		self._Commands[key] = definition
		for _, alias in definition.Aliases do
			self._Commands[string.lower(alias)] = definition
		end

		if isDefault then
			self._Defaults[definition] = true
		end

		if IS_CLIENT then
			const runtime = self:__GetRuntime()
			self:SetCommandHidden(definition, not runtime.Dispatcher:IsCommandVisible(definition))

			if #definition.AutoExec > 0 then
				self:__QueueAutoExec(definition.AutoExec)
			end
		end

		return true
	end,

	RegisterCommandModule = function(self, module, filter)
		const result = RequireModule(module)
		const command = ExtractCommand(result)
		if command == nil then
			return Fail(Messages.Errors.INVALID_MODULE_RETURN(module.Name, EXPECTED_COMMAND, typeof(result)))
		end

		if filter and not filter(command.Definition) then
			return false
		end

		const registered = self:RegisterCommand(command, false)
		if registered and IS_SERVER then
			Manifest.PublishModule(Names.Instances.MANIFEST_COMMANDS, module)
		end
		return registered
	end,

	RegisterCommandsIn = function(self, container, filter)
		ForEachModule(container, function(module)
			self:RegisterCommandModule(module, filter)
		end)
	end,

	RegisterServerHandlersIn = function(self, container)
		AssertServer("Registry:RegisterServerHandlersIn")

		-- Server handler modules attach themselves with `Command.OnServer` when required.
		ForEachModule(container, function(module)
			const result = RequireModule(module)
			if ExtractCommand(result) == nil then
				Fail(Messages.Errors.INVALID_MODULE_RETURN(module.Name, EXPECTED_COMMAND, typeof(result)))
			end
		end)
	end,

	RegisterDefaultCommands = function(self, groupsOrFilter)
		AssertServer("Registry:RegisterDefaultCommands")

		-- Required lazily: the handlers call `Command.OnServer`, which only works on the server.
		require("../ServerHandlers")
		const DefaultCommands = require("../Commands")
		const filter = ToFilter(groupsOrFilter)

		for _, command in DefaultCommands.List do
			const definition = command.Definition
			if filter and not filter(definition) then
				continue
			end

			if self:RegisterCommand(command, true) then
				Manifest.PublishDefaultCommand(definition.Name)
			end
		end
	end,

	GetCommand = function(self, name)
		return self._Commands[string.lower(name)]
	end,

	GetCommands = function(self)
		return table.clone(self._CommandList)
	end,

	GetCommandNames = function(self, includeAliases)
		const names: { string } = {}
		for _, definition in self._CommandList do
			if self._Hidden[definition] then
				continue
			end

			if includeAliases then
				for _, alias in definition.Aliases do
					table.insert(names, alias)
				end
			end
			table.insert(names, definition.Name)
		end
		return names
	end,

	IsCommandHidden = function(self, definition)
		return self._Hidden[definition] == true
	end,

	IsDefaultCommand = function(self, definition)
		return self._Defaults[definition] == true
	end,

	SetCommandHidden = function(self, definition, hidden)
		self._Hidden[definition] = if hidden then true else nil
	end,

	----- Hooks -----
	RegisterHook = function(self, hookType, callback, priority)
		if not Enums.HookType:IsEnumItem(hookType) then
			Fail(Messages.Errors.INVALID_ARGUMENT(Limits.FIRST_ARGUMENT, EXPECTED_HOOK_TYPE, typeof(hookType)))
		end

		const hooks = self._Hooks[hookType]
		table.insert(hooks, {
			Callback = callback,
			Priority = priority or Limits.DEFAULT_HOOK_PRIORITY,
		})
		table.sort(hooks, SortByPriority)
	end,

	RegisterVisibilityHook = function(self, callback, priority)
		table.insert(self._VisibilityHooks, {
			Callback = callback,
			Priority = priority or Limits.DEFAULT_HOOK_PRIORITY,
		})
		table.sort(self._VisibilityHooks, SortByPriority)
	end,

	RegisterHookModule = function(self, module)
		const installer = RequireModule(module)
		if typeof(installer) ~= "function" then
			Fail(Messages.Errors.INVALID_MODULE_RETURN(module.Name, EXPECTED_HOOK, typeof(installer)))
		end

		installer(self)

		if IS_SERVER then
			Manifest.PublishModule(Names.Instances.MANIFEST_HOOKS, module)
		end
	end,

	RegisterHooksIn = function(self, container)
		ForEachModule(container, function(module)
			self:RegisterHookModule(module)
		end)
	end,

	GetHooks = function(self, hookType)
		return self._Hooks[hookType]
	end,

	GetVisibilityHooks = function(self)
		return self._VisibilityHooks
	end,

	----- State -----
	GetStore = function(self, name)
		local store = self._Stores[name]
		if store == nil then
			store = {}
			self._Stores[name] = store
		end
		return store
	end,
}

const RegistryClass: RegistryClass = {
	new = function()
		const hooks: { [HookType]: { HookEntry<RunHook> } } = {}
		for _, hookType in Enums.HookType:GetEnumItems() do
			hooks[hookType] = {}
		end

		const self: RegistryInternal = {
			_Runtime = nil,
			_Types = {},
			_TypeAliases = {},
			_Commands = {},
			_CommandList = {},
			_Hidden = {},
			_Defaults = {},
			_Hooks = hooks,
			_VisibilityHooks = {},
			_Stores = {},
			_AutoExecBuffer = {},
			_AutoExecScheduled = false,

			RegisterType = PublicMethods.RegisterType,
			RegisterTypes = PublicMethods.RegisterTypes,
			RegisterTypeAlias = PublicMethods.RegisterTypeAlias,
			AddTypePrefix = PublicMethods.AddTypePrefix,
			RegisterTypeModule = PublicMethods.RegisterTypeModule,
			RegisterTypesIn = PublicMethods.RegisterTypesIn,
			GetType = PublicMethods.GetType,
			ResolveTypeExpression = PublicMethods.ResolveTypeExpression,
			GetTypeNames = PublicMethods.GetTypeNames,

			RegisterCommand = PublicMethods.RegisterCommand,
			RegisterCommandModule = PublicMethods.RegisterCommandModule,
			RegisterCommandsIn = PublicMethods.RegisterCommandsIn,
			RegisterServerHandlersIn = PublicMethods.RegisterServerHandlersIn,
			RegisterDefaultCommands = PublicMethods.RegisterDefaultCommands,
			GetCommand = PublicMethods.GetCommand,
			GetCommands = PublicMethods.GetCommands,
			GetCommandNames = PublicMethods.GetCommandNames,
			IsCommandHidden = PublicMethods.IsCommandHidden,
			IsDefaultCommand = PublicMethods.IsDefaultCommand,
			SetCommandHidden = PublicMethods.SetCommandHidden,

			RegisterHook = PublicMethods.RegisterHook,
			RegisterVisibilityHook = PublicMethods.RegisterVisibilityHook,
			RegisterHookModule = PublicMethods.RegisterHookModule,
			RegisterHooksIn = PublicMethods.RegisterHooksIn,
			GetHooks = PublicMethods.GetHooks,
			GetVisibilityHooks = PublicMethods.GetVisibilityHooks,

			GetStore = PublicMethods.GetStore,

			__AttachRuntime = PrivateMethods.__AttachRuntime,
			__GetRuntime = PrivateMethods.__GetRuntime,
			__EnsureType = PrivateMethods.__EnsureType,
			__QueueAutoExec = PrivateMethods.__QueueAutoExec,
			__FlushAutoExec = PrivateMethods.__FlushAutoExec,
			__RemoveCommandKeys = PrivateMethods.__RemoveCommandKeys,
		}

		return self
	end,
}

----- Return -----
return RegistryClass
