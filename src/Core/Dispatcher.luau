--!strict
-- Turns text into command contexts and runs them. Also routes events, guards, hooks
-- and the client-side history.

----- Services -----
const Players = game:GetService "Players"
const RunService = game:GetService "RunService"
const TeleportService = game:GetService "TeleportService"

----- Shared -----
const Enums = require("../Enums")
const Groups = require("../Constants/Groups")
const Limits = require("../Constants/Limits")
const Messages = require("../Constants/Messages")
const Names = require("../Constants/Names")
const Syntax = require("../Constants/Syntax")
const Theme = require("../Constants/Theme")
const CommandContextClass = require("./CommandContext")
const Text = require("./Util/Text")
const Tokenizer = require("./Util/Tokenizer")
const Log = require("./Util/Log")

----- Types -----
const Core = require("../Typedef/Core")

type Dispatcher = Core.Dispatcher
type Runtime = Core.Runtime
type CommandContext = Core.CommandContext
type CommandDefinition = Core.CommandDefinition
type HookType = Core.HookType
type RunOptions = Core.RunOptions

----- CONFIG -----
const IS_SERVER = RunService:IsServer()
const IS_CLIENT = RunService:IsClient()
const IS_STUDIO = RunService:IsStudio()
const COMMAND_NAME_INDEX = 1
const TRACEBACK_LEVEL = 2

----- Fn Refs -----
const Fail = Log.Fail

----- Helpers -----
const function Traceback(err: any): string
	return debug.traceback(tostring(err), TRACEBACK_LEVEL)
end

const function GetLocalPlayer(): Player
	const player = Players.LocalPlayer
	if player == nil then
		return Fail(Messages.Errors.CLIENT_ONLY "Players.LocalPlayer")
	end
	return player
end

----- Private methods -----
const function GetRuntime(self: Dispatcher): Runtime
	const runtime = self._Runtime
	if runtime == nil then
		return Fail(Messages.Errors.NOT_STARTED(Names.PACKAGE))
	end
	return runtime
end

const function PushHistory(self: Dispatcher, text: string)
	const history = self:GetHistory()
	if Text.IsBlank(text) or text == history[#history] then
		return
	end

	table.insert(history, text)
	pcall(TeleportService.SetTeleportSetting, TeleportService, Names.Persistence.HISTORY_SETTING, history)
end

const function CreateContext(
	self: Dispatcher,
	definition: CommandDefinition,
	alias: string,
	executor: Player,
	text: string,
	arguments: { string },
	data: any?
): CommandContext
	return CommandContextClass.new {
		Cmdr = GetRuntime(self),
		Definition = definition,
		Alias = alias,
		Executor = executor,
		RawText = text,
		RawArguments = arguments,
		Data = data,
	}
end

----- Methods -----
const function Evaluate(
	self: Dispatcher,
	text: string,
	executor: Player,
	allowIncompleteArguments: boolean?,
	data: any?
): (CommandContext?, string?)
	if IS_CLIENT and executor ~= Players.LocalPlayer then
		Fail(Messages.Errors.LOCAL_PLAYER_ONLY)
	end

	if typeof(text) ~= "string" or Text.IsBlank(text) then
		return nil, Messages.Feedback.EMPTY_COMMAND
	end

	const arguments = Tokenizer.Split(text)
	const commandName = table.remove(arguments, COMMAND_NAME_INDEX) or ""
	const definition = GetRuntime(self).Registry:GetCommand(commandName)
	if definition == nil then
		return nil, Messages.Feedback.INVALID_COMMAND(commandName)
	end

	const context = CreateContext(self, 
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
end

const function EvaluateAndRun(self: Dispatcher, text: string, executor: Player?, options: RunOptions?): string
	const resolvedExecutor = executor or GetLocalPlayer()
	const runOptions: Core.RunOptions = options or {}

	if IS_CLIENT and runOptions.IsHuman then
		PushHistory(self, text)
	end

	const context, reason = self:Evaluate(text, resolvedExecutor, false, runOptions.Data)
	if context == nil then
		return reason or Messages.Feedback.EMPTY_COMMAND
	end

	const success, result = xpcall(function(): string
		-- `Run` does the final validation, once the BeforeRun hooks have allowed the command.
		const valid, validationError = context:Validate()
		if not valid then
			return validationError
		end
		return context:Run()
	end, Traceback)

	if not success then
		Log.Warn(Messages.Warnings.EVALUATION_ERROR(text, result))
		return Messages.Feedback.RUN_ERROR
	end

	return result
end

const function Run(self: Dispatcher, ...: string): string
	if not IS_CLIENT then
		Fail(Messages.Errors.CLIENT_ONLY "Dispatcher:Run")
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
end

const function Send(self: Dispatcher, text: string, data: any?): string
	const transport = GetRuntime(self):GetClientTransport()
	if transport == nil then
		return Fail(Messages.Errors.CLIENT_ONLY "Dispatcher:Send")
	end

	const request: Core.InvokeRequest = {
		Text = text,
		Data = data,
	}
	local success, response = transport:InvokeServer(request)

	-- The server refuses these before running them, so sending them again is safe. Without this,
	-- a long script would lose lines.
	for _ = 1, Limits.MAX_REQUEST_RETRIES do
		if not success or response ~= Messages.Feedback.TOO_MANY_REQUESTS then
			break
		end
		task.wait(Limits.REQUEST_RETRY_SECONDS)
		success, response = transport:InvokeServer(request)
	end

	return if success then response else Messages.Feedback.NETWORK_ERROR(response)
end

const function SendEvent(self: Dispatcher, player: Player, event: string, ...: any)
	const runtime = GetRuntime(self)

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
end

const function BroadcastEvent(self: Dispatcher, event: string, ...: any)
	if not IS_SERVER then
		Fail(Messages.Errors.BROADCAST_SERVER_ONLY)
	end

	const transport = GetRuntime(self):GetServerTransport()
	if transport then
		transport:FireAllClients(event, ...)
	end
end

const function RunGuards(self: Dispatcher, context: CommandContext): string?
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
end

const function RunHooks(self: Dispatcher, hookType: HookType, context: CommandContext): string?
	const hooks = GetRuntime(self).Registry:GetHooks(hookType)

	const exempt = IS_CLIENT and table.find(Groups.HOOK_EXEMPT, context.Group) ~= nil
	const unguarded = hookType == Enums.HookType.BeforeRun
		and #hooks == 0
		and not exempt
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
end

const function IsCommandVisible(self: Dispatcher, definition: CommandDefinition): boolean
	if not IS_CLIENT then
		return true
	end

	const hooks = GetRuntime(self).Registry:GetVisibilityHooks()
	if #hooks == 0 then
		return true
	end

	const context =
		CreateContext(self, definition, string.lower(definition.Name), GetLocalPlayer(), definition.Name, {}, nil)

	for _, hook in hooks do
		if hook.Callback(context) == false then
			return false
		end
	end

	return true
end

const function RunBeforeCommandRegisterHooks(self: Dispatcher, player: Player?)
	if IS_SERVER then
		if player == nil then
			Fail(Messages.Errors.HOOK_PLAYER_ON_SERVER)
			return
		end
		self:SendEvent(player, Names.Events.RUN_BEFORE_COMMAND_REGISTER_HOOKS)
		return
	end

	if player ~= nil then
		Fail(Messages.Errors.HOOK_PLAYER_ON_CLIENT)
	end

	const registry = GetRuntime(self).Registry
	for _, definition in registry:GetCommands() do
		registry:SetCommandHidden(definition, not self:IsCommandVisible(definition))
	end
end

const function GetHistory(self: Dispatcher): { string }
	if not IS_CLIENT then
		return Fail(Messages.Errors.CLIENT_ONLY "Dispatcher:GetHistory")
	end

	const history = TeleportService:GetTeleportSetting(Names.Persistence.HISTORY_SETTING)
	if typeof(history) ~= "table" then
		return {}
	end

	const result: { string } = {}
	for _, entry in history do
		if typeof(entry) == "string" then
			table.insert(result, entry)
		end
	end
	return result
end

----- Class -----
const DISPATCHER_TEMPLATE: Dispatcher = {
	_Runtime = nil,
	_HasWarnedAboutHooks = false,

	Evaluate = Evaluate,
	EvaluateAndRun = EvaluateAndRun,
	Run = Run,
	Send = Send,
	SendEvent = SendEvent,
	BroadcastEvent = BroadcastEvent,
	RunGuards = RunGuards,
	RunHooks = RunHooks,
	IsCommandVisible = IsCommandVisible,
	RunBeforeCommandRegisterHooks = RunBeforeCommandRegisterHooks,
	GetHistory = GetHistory,
}

const function NewDispatcher(): Dispatcher
	return table.clone(DISPATCHER_TEMPLATE)
end

const DispatcherClass: Core.DispatcherClass = {
	new = NewDispatcher,
}

----- Return -----
return DispatcherClass
