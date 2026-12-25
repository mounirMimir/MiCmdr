--!strict
-- Keeps track of every type, command and hook MiCmdr knows about on this realm.

----- Services -----
const Players = game:GetService "Players"
const RunService = game:GetService "RunService"

----- Shared -----
const Enums = require("../Enums")
const Limits = require("../Constants/Limits")
const Messages = require("../Constants/Messages")
const Names = require("../Constants/Names")
const Patterns = require("../Constants/Patterns")
const Manifest = require("./Manifest")
const Type = require("./Type")
const Text = require("./Util/Text")
const Log = require("./Util/Log")

----- Types -----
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

----- CONFIG -----
const IS_SERVER = RunService:IsServer()
const IS_CLIENT = RunService:IsClient()
const EXPECTED_COMMAND = "Command or { Command = Command }"
const EXPECTED_TYPE = "TypeDefinition or array of TypeDefinitions"
const EXPECTED_HOOK = "function(registry)"
const EXPECTED_TYPE_DEFINITION = "TypeDefinition"
const EXPECTED_HOOK_TYPE = "HookType"
const ALIAS_COMMAND = "alias"
const TYPE_EXPRESSION_BASE = 1
const TYPE_EXPRESSION_STEP = 2

----- Fn Refs -----
const Fail = Log.Fail

----- Helpers -----
const require = require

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
		if child:IsA "ModuleScript" then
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

--[[
	Runs one `AutoExec` line. The built-in `alias` skips the BeforeRun hooks here: creating an alias
	runs nothing, and the hooks still check the alias and its commands every time it is used. Asking
	for permission would leave players who become admins after joining without the built-in aliases.
]]
const function RunAutoExec(registry: Registry, runtime: Runtime, line: string)
	const dispatcher = runtime.Dispatcher
	const context = dispatcher:Evaluate(line, Players.LocalPlayer)

	if context and context.Name == ALIAS_COMMAND and registry:IsDefaultCommand(context.Definition) then
		const createAlias = context.Definition.ClientRun
		if createAlias and context:Validate(true) then
			createAlias(context)
			return
		end
	end

	dispatcher:EvaluateAndRun(line)
end

----- Private methods -----
const function GetRuntime(self: Registry): Runtime
	const runtime = self._Runtime
	if runtime == nil then
		return Fail(Messages.Errors.NOT_STARTED(Names.PACKAGE))
	end
	return runtime
end

-- Registers a type (and the types behind its prefixes) the first time a command uses it.
const function EnsureType(self: Registry, typeDefinition: AnyType)
	if self._Types[typeDefinition.Name] == nil then
		self._Types[typeDefinition.Name] = typeDefinition
	end

	for _, entry in typeDefinition.Prefixes do
		if self._Types[entry.Type.Name] == nil then
			EnsureType(self, entry.Type)
		end
	end
end

const function FlushAutoExec(self: Registry)
	const buffer = self._AutoExecBuffer
	self._AutoExecBuffer = {}
	self._AutoExecScheduled = false

	const runtime = GetRuntime(self)
	for _, lines in buffer do
		for _, line in lines do
			const ok, err = pcall(RunAutoExec, self, runtime, line)
			if not ok then
				Log.Warn(`AutoExec failed for {string.format("%q", line)}: {err}`)
			end
		end
	end
end

const function QueueAutoExec(self: Registry, lines: { string })
	table.insert(self._AutoExecBuffer, lines)
	if self._AutoExecScheduled then
		return
	end

	-- Wait a frame so every command registered this frame exists before auto-exec runs.
	self._AutoExecScheduled = true
	RunService.Heartbeat:Once(function()
		FlushAutoExec(self)
	end)
end

const function RemoveCommandKeys(self: Registry, definition: CommandDefinition)
	if self._Commands[string.lower(definition.Name)] == definition then
		self._Commands[string.lower(definition.Name)] = nil
	end
	for _, alias in definition.Aliases do
		if self._Commands[string.lower(alias)] == definition then
			self._Commands[string.lower(alias)] = nil
		end
	end
end

----- Methods -----
--> Types
const function RegisterType(self: Registry, typeDefinition: AnyType)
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
end

const function RegisterTypes(self: Registry, typeDefinitions: { AnyType })
	for _, typeDefinition in typeDefinitions do
		self:RegisterType(typeDefinition)
	end
end

const function RegisterTypeAlias(self: Registry, name: string, typeDefinition: AnyType)
	if self._TypeAliases[name] ~= nil or self._Types[name] ~= nil then
		Fail(Messages.Errors.TYPE_ALIAS_EXISTS(name))
	end
	self._TypeAliases[name] = typeDefinition
end

const function AddTypePrefix(self: Registry, typeDefinition: AnyType, prefix: string, prefixedType: AnyType)
	table.insert(typeDefinition.Prefixes, {
		Prefix = prefix,
		Type = prefixedType,
	})
	EnsureType(self, prefixedType)
end

const function RegisterTypeModule(self: Registry, module: ModuleScript)
	const result = require(module)

	if IsTypeDefinition(result) then
		self:RegisterType(result)
	elseif typeof(result) == "table" then
		for _, entry in result do
			if not IsTypeDefinition(entry) then
				Fail(Messages.Errors.INVALID_MODULE_RETURN(module.Name, EXPECTED_TYPE, typeof(entry)))
			end
			self:RegisterType(entry)
		end
	else
		Fail(Messages.Errors.INVALID_MODULE_RETURN(module.Name, EXPECTED_TYPE, typeof(result)))
	end

	if IS_SERVER then
		Manifest.PublishModule(Names.Instances.MANIFEST_TYPES, module)
	end
end

const function RegisterTypesIn(self: Registry, container: Instance)
	ForEachModule(container, function(module)
		self:RegisterTypeModule(module)
	end)
end

const function GetType(self: Registry, name: string): AnyType?
	return self._Types[name] or self._TypeAliases[name]
end

const function ResolveTypeExpression(self: Registry, expression: string): AnyType?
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
end

const function GetTypeNames(self: Registry): { string }
	const names: { string } = {}
	for name in self._Types do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

--> Commands
const function RegisterCommand(self: Registry, command: AnyCommand, isDefault: boolean?): boolean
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
			EnsureType(self, slot.Type)
		end
	end

	if existing then
		const existingIsDefault = self._Defaults[existing] == true

		if isDefault and not existingIsDefault then
			Log.Warn(Messages.Warnings.DEFAULT_IGNORED(definition.Name))
			return false
		elseif not isDefault and existingIsDefault then
			Log.Warn(Messages.Warnings.DEFAULT_REPLACED(definition.Name))
		elseif not isDefault then
			Log.Warn(Messages.Warnings.CUSTOM_OVERWRITTEN(definition.Name))
		else
			Log.Warn(Messages.Warnings.DEFAULT_OVERWRITTEN(definition.Name))
		end

		RemoveCommandKeys(self, existing)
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
		const runtime = GetRuntime(self)
		self:SetCommandHidden(definition, not runtime.Dispatcher:IsCommandVisible(definition))

		if #definition.AutoExec > 0 then
			QueueAutoExec(self, definition.AutoExec)
		end
	end

	return true
end

const function RegisterCommandModule(self: Registry, module: ModuleScript, filter: CommandFilter?): boolean
	const result = require(module)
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
end

const function RegisterCommandsIn(self: Registry, container: Instance, filter: CommandFilter?)
	ForEachModule(container, function(module)
		self:RegisterCommandModule(module, filter)
	end)
end

const function RegisterServerHandlersIn(self: Registry, container: Instance)
	AssertServer "Registry:RegisterServerHandlersIn"

	-- Server handler modules attach themselves with `Command.OnServer` when required.
	ForEachModule(container, function(module)
		const result = require(module)
		if ExtractCommand(result) == nil then
			Fail(Messages.Errors.INVALID_MODULE_RETURN(module.Name, EXPECTED_COMMAND, typeof(result)))
		end
	end)
end

const function RegisterDefaultCommands(self: Registry, groupsOrFilter: ({ string } | CommandFilter)?)
	AssertServer "Registry:RegisterDefaultCommands"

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
end

const function GetCommand(self: Registry, name: string): CommandDefinition?
	return self._Commands[string.lower(name)]
end

const function GetCommands(self: Registry): { CommandDefinition }
	return table.clone(self._CommandList)
end

const function GetCommandNames(self: Registry, includeAliases: boolean?): { string }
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
end

const function IsCommandHidden(self: Registry, definition: CommandDefinition): boolean
	return self._Hidden[definition] == true
end

const function IsDefaultCommand(self: Registry, definition: CommandDefinition): boolean
	return self._Defaults[definition] == true
end

const function SetCommandHidden(self: Registry, definition: CommandDefinition, hidden: boolean)
	self._Hidden[definition] = if hidden then true else nil
end

--> Hooks
const function RegisterHook(self: Registry, hookType: HookType, callback: RunHook, priority: number?)
	if not Enums.HookType:IsEnumItem(hookType) then
		Fail(Messages.Errors.INVALID_ARGUMENT(Limits.FIRST_ARGUMENT, EXPECTED_HOOK_TYPE, typeof(hookType)))
	end

	const hooks = self._Hooks[hookType]
	table.insert(hooks, {
		Callback = callback,
		Priority = priority or Limits.DEFAULT_HOOK_PRIORITY,
	})
	table.sort(hooks, SortByPriority)
end

const function RegisterVisibilityHook(self: Registry, callback: VisibilityHook, priority: number?)
	table.insert(self._VisibilityHooks, {
		Callback = callback,
		Priority = priority or Limits.DEFAULT_HOOK_PRIORITY,
	})
	table.sort(self._VisibilityHooks, SortByPriority)
end

const function RegisterHookModule(self: Registry, module: ModuleScript)
	const installer = require(module)
	if typeof(installer) ~= "function" then
		Fail(Messages.Errors.INVALID_MODULE_RETURN(module.Name, EXPECTED_HOOK, typeof(installer)))
	end

	installer(self)

	if IS_SERVER then
		Manifest.PublishModule(Names.Instances.MANIFEST_HOOKS, module)
	end
end

const function RegisterHooksIn(self: Registry, container: Instance)
	ForEachModule(container, function(module)
		self:RegisterHookModule(module)
	end)
end

const function GetHooks(self: Registry, hookType: HookType): { HookEntry<RunHook> }
	return self._Hooks[hookType]
end

const function GetVisibilityHooks(self: Registry): { HookEntry<VisibilityHook> }
	return self._VisibilityHooks
end

--> State
const function GetStore(self: Registry, name: string): Store
	local store = self._Stores[name]
	if store == nil then
		store = {}
		self._Stores[name] = store
	end
	return store
end

----- Class -----
const function NewRegistry(): Registry
	const hooks: { [HookType]: { HookEntry<RunHook> } } = {}
	for _, hookType in Enums.HookType:GetEnumItems() do
		hooks[hookType] = {}
	end

	const self: Registry = {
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

		--> Types
		RegisterType = RegisterType,
		RegisterTypes = RegisterTypes,
		RegisterTypeAlias = RegisterTypeAlias,
		AddTypePrefix = AddTypePrefix,
		RegisterTypeModule = RegisterTypeModule,
		RegisterTypesIn = RegisterTypesIn,
		GetType = GetType,
		ResolveTypeExpression = ResolveTypeExpression,
		GetTypeNames = GetTypeNames,

		--> Commands
		RegisterCommand = RegisterCommand,
		RegisterCommandModule = RegisterCommandModule,
		RegisterCommandsIn = RegisterCommandsIn,
		RegisterServerHandlersIn = RegisterServerHandlersIn,
		RegisterDefaultCommands = RegisterDefaultCommands,
		GetCommand = GetCommand,
		GetCommands = GetCommands,
		GetCommandNames = GetCommandNames,
		IsCommandHidden = IsCommandHidden,
		IsDefaultCommand = IsDefaultCommand,
		SetCommandHidden = SetCommandHidden,

		--> Hooks
		RegisterHook = RegisterHook,
		RegisterVisibilityHook = RegisterVisibilityHook,
		RegisterHookModule = RegisterHookModule,
		RegisterHooksIn = RegisterHooksIn,
		GetHooks = GetHooks,
		GetVisibilityHooks = GetVisibilityHooks,

		--> State
		GetStore = GetStore,
	}

	return self
end

const RegistryClass: Core.RegistryClass = {
	new = NewRegistry,
}

----- Return -----
return RegistryClass
