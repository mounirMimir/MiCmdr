--!strict
-- Turns text into command contexts and runs them. Also routes events, guards, hooks
-- and the client-side history.

----- Services -----
const Players = game:GetService("Players")
const RunService = game:GetService("RunService")
const TeleportService = game:GetService("TeleportService")

----- Typedef -----
const Core = require("../Typedef/Core")

type Dispatcher = Core.Dispatcher
type Runtime = Core.Runtime
type CommandContext = Core.CommandContext
type CommandDefinition = Core.CommandDefinition

type PrivateAttributes = {
	_Runtime: Runtime?,
	_HasWarnedAboutHooks: boolean,
}

type PrivateMethods<self> = {
	read __AttachRuntime: (self: self, runtime: Runtime) -> (),
	read __GetRuntime: (self: self) -> Runtime,
	read __PushHistory: (self: self, text: string) -> (),
	read __CreateContext: (
		self: self,
		definition: CommandDefinition,
		alias: string,
		executor: Player,
		text: string,
		arguments: { string },
		data: any?
	) -> CommandContext,
}

export type DispatcherInternal = Dispatcher & PrivateAttributes & PrivateMethods<any>

type DispatcherClass = {
	read new: () -> DispatcherInternal,
}

----- Dependencies -----
const Enums = require("../Enums")
const Limits = require("../Constants/Limits")
const Groups = require("../Constants/Groups")
const Messages = require("../Constants/Messages")
const Names = require("../Constants/Names")
const Syntax = require("../Constants/Syntax")
const Theme = require("../Constants/Theme")
const CommandContextClass = require("./CommandContext")
const Text = require("./Util/Text")
const Tokenizer = require("./Util/Tokenizer")

----- Constants -----
const IS_SERVER = RunService:IsServer()
const IS_CLIENT = RunService:IsClient()
const IS_STUDIO = RunService:IsStudio()
const ERROR_LEVEL = Limits.CALLER_ERROR_LEVEL
const COMMAND_NAME_INDEX = 1
const TRACEBACK_LEVEL = 2

----- Functions -----
const function Fail(message: string): never
	error(`{Names.LOG_PREFIX} {message}`, ERROR_LEVEL)
end

const function Traceback(err: any): string
	return debug.traceback(tostring(err), TRACEBACK_LEVEL)
end

const function GetLocalPlayer(): Player
	const player = Players.LocalPlayer
	if player == nil then
		Fail(Messages.Errors.CLIENT_ONLY("Players.LocalPlayer"))
	end
	return player :: Player
end

----- Class -----
const PrivateMethods: PrivateMethods<DispatcherInternal> = {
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

	__PushHistory = function(self, text)
		const history = self:GetHistory()
		if Text.IsBlank(text) or text == history[#history] then
			return
		end

		table.insert(history, text)
		TeleportService:SetTeleportSetting(Names.Persistence.HISTORY_SETTING, history)
	end,

	__CreateContext = function(self, definition, alias, executor, text, arguments, data)
		return CommandContextClass.new({
			Cmdr = self:__GetRuntime(),
			Definition = definition,
			Alias = alias,
			Executor = executor,
			RawText = text,
			RawArguments = arguments,
			Data = data,
		})
	end,
}

const PublicMethods: Core.DispatcherPublicMethods<DispatcherInternal> = {
	Evaluate = function(self, text, executor, allowIncompleteArguments, data)
		if IS_CLIENT and executor ~= Players.LocalPlayer then
			Fail(Messages.Errors.LOCAL_PLAYER_ONLY)
		end

		if typeof(text) ~= "string" or Text.IsBlank(text) then
			return nil, Messages.Feedback.EMPTY_COMMAND
		end

		const arguments = Tokenizer.Split(text)
		const commandName = table.remove(arguments, COMMAND_NAME_INDEX) or ""
		const definition = self:__GetRuntime().Registry:GetCommand(commandName)
		if definition == nil then
			return nil, Messages.Feedback.INVALID_COMMAND(commandName)
		end

		const context = self:__CreateContext(
			definition,
			commandName,
			executor,
			text,
			Tokenizer.MashExcessArguments(arguments, #definition.Arguments),
			data
		)

		const success, reason = context:Parse(allowIncompleteArguments)
		if not success then
			return nil, reason
		end

		return context, nil
	end,

	EvaluateAndRun = function(self, text, executor, options)
		const resolvedExecutor = executor or GetLocalPlayer()
		const runOptions = options or {}

		if IS_CLIENT and runOptions.IsHuman then
			self:__PushHistory(text)
		end

		const context, reason = self:Evaluate(text, resolvedExecutor, false, runOptions.Data)
		if context == nil then
			return reason or Messages.Feedback.EMPTY_COMMAND
		end

		const success, result = xpcall(function(): string
			const valid, validationError = context:Validate(true)
			if not valid then
				return validationError
			end
			return context:Run()
		end, Traceback)

		if not success then
			warn(`{Names.LOG_PREFIX} {Messages.Warnings.EVALUATION_ERROR(text, result)}`)
			return Messages.Feedback.RUN_ERROR
		end

		return result
	end,

	Run = function(self, ...)
		if not IS_CLIENT then
			Fail(Messages.Errors.CLIENT_ONLY("Dispatcher:Run"))
		end

		const text = table.concat({ ... }, Syntax.Separators.WORD)
		const context, reason = self:Evaluate(text, GetLocalPlayer())
		if context == nil then
			return Fail(reason or Messages.Feedback.EMPTY_COMMAND)
		end

		const valid, validationError = context:Validate(true)
		if not valid then
			return Fail(validationError)
		end

		return context:Run()
	end,

	Send = function(self, text, data)
		const transport = self:__GetRuntime():GetClientTransport()
		if transport == nil then
			return Fail(Messages.Errors.CLIENT_ONLY("Dispatcher:Send"))
		end

		const success, response = transport:InvokeServer({
			Text = text,
			Data = data,
		})
		return if success then response else Messages.Feedback.NETWORK_ERROR(response)
	end,

	SendEvent = function(self, player, event, ...)
		const runtime = self:__GetRuntime()

		if IS_SERVER then
			const transport = runtime:GetServerTransport()
			if transport then
				transport:FireClient(player, event, ...)
			end
			return
		end

		if player ~= Players.LocalPlayer then
			Fail(Messages.Errors.LOCAL_EVENTS_ONLY)
		end

		const handler = runtime:GetEventHandler(event)
		if handler then
			handler(...)
		end
	end,

	BroadcastEvent = function(self, event, ...)
		if not IS_SERVER then
			Fail(Messages.Errors.BROADCAST_SERVER_ONLY)
		end

		const transport = self:__GetRuntime():GetServerTransport()
		if transport then
			transport:FireAllClients(event, ...)
		end
	end,

	RunGuards = function(self, context)
		for _, guard in context.Definition.Guards do
			const result = guard(context)
			if result ~= nil then
				return result
			end
		end

		for _, argument in context.Arguments do
			const guards = argument.Definition.Guards
			if #guards == 0 then
				continue
			end

			const value = argument:GetValue()
			if value == nil then
				continue
			end

			for _, guard in guards do
				const result = guard(context, value, argument)
				if result ~= nil then
					return result
				end
			end
		end

		return nil
	end,

	RunHooks = function(self, hookType, context)
		const hooks = self:__GetRuntime().Registry:GetHooks(hookType)

		const unguarded = hookType == Enums.HookType.BeforeRun
			and #hooks == 0
			and table.find(Groups.HOOK_EXEMPT, context.Group) == nil
			and context:HasImplementation()

		if unguarded then
			if not IS_STUDIO then
				return Messages.Feedback.BLOCKED_WITHOUT_HOOK
			end

			if not self._HasWarnedAboutHooks then
				self._HasWarnedAboutHooks = true
				const realm = if IS_SERVER then Messages.Feedback.REALM_SERVER else Messages.Feedback.REALM_CLIENT
				context:Reply(Messages.Feedback.HOOK_WARNING(realm), Theme.Colors.TEXT_WARNING)
			end
		end

		for _, hook in hooks do
			const result = hook.Callback(context)
			if result ~= nil then
				return result
			end
		end

		return nil
	end,

	IsCommandVisible = function(self, definition)
		if not IS_CLIENT then
			return true
		end

		const hooks = self:__GetRuntime().Registry:GetVisibilityHooks()
		if #hooks == 0 then
			return true
		end

		const context =
			self:__CreateContext(definition, string.lower(definition.Name), GetLocalPlayer(), definition.Name, {}, nil)

		for _, hook in hooks do
			if hook.Callback(context) == false then
				return false
			end
		end

		return true
	end,

	RunBeforeCommandRegisterHooks = function(self, player)
		if IS_SERVER then
			if player == nil then
				Fail(Messages.Errors.HOOK_PLAYER_ON_SERVER)
			end
			self:SendEvent(player :: Player, Names.Events.RUN_BEFORE_COMMAND_REGISTER_HOOKS)
			return
		end

		if player ~= nil then
			Fail(Messages.Errors.HOOK_PLAYER_ON_CLIENT)
		end

		const registry = self:__GetRuntime().Registry
		for _, definition in registry:GetCommands() do
			registry:SetCommandHidden(definition, not self:IsCommandVisible(definition))
		end
	end,

	GetHistory = function(self)
		if not IS_CLIENT then
			return Fail(Messages.Errors.CLIENT_ONLY("Dispatcher:GetHistory"))
		end

		const history = TeleportService:GetTeleportSetting(Names.Persistence.HISTORY_SETTING)
		if typeof(history) ~= "table" then
			return {}
		end

		const result: { string } = {}
		for _, entry in history :: { any } do
			if typeof(entry) == "string" then
				table.insert(result, entry)
			end
		end
		return result
	end,
}

const DispatcherClass: DispatcherClass = {
	new = function()
		const self: DispatcherInternal = {
			_Runtime = nil,
			_HasWarnedAboutHooks = false,

			Evaluate = PublicMethods.Evaluate,
			EvaluateAndRun = PublicMethods.EvaluateAndRun,
			Run = PublicMethods.Run,
			Send = PublicMethods.Send,
			SendEvent = PublicMethods.SendEvent,
			BroadcastEvent = PublicMethods.BroadcastEvent,
			RunGuards = PublicMethods.RunGuards,
			RunHooks = PublicMethods.RunHooks,
			IsCommandVisible = PublicMethods.IsCommandVisible,
			RunBeforeCommandRegisterHooks = PublicMethods.RunBeforeCommandRegisterHooks,
			GetHistory = PublicMethods.GetHistory,

			__AttachRuntime = PrivateMethods.__AttachRuntime,
			__GetRuntime = PrivateMethods.__GetRuntime,
			__PushHistory = PrivateMethods.__PushHistory,
			__CreateContext = PrivateMethods.__CreateContext,
		}

		return self
	end,
}

----- Return -----
return DispatcherClass
