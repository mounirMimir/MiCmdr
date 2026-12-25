--!strict
-- One evaluation of a command: parsing, validation and the run pipeline
-- (BeforeRun hooks -> final validation -> guards -> data -> client handler -> server handler -> AfterRun hooks).

----- Services -----
const RunService = game:GetService "RunService"

----- Shared -----
const Enums = require("../Enums")
const Limits = require("../Constants/Limits")
const Messages = require("../Constants/Messages")
const Names = require("../Constants/Names")
const ArgumentContextClass = require("./ArgumentContext")
const Log = require("./Util/Log")

----- Types -----
const Core = require("../Typedef/Core")

type CommandContext = Core.CommandContext
type CommandContextOptions = Core.CommandContextOptions
type ArgumentContext = Core.ArgumentContext
type ArgumentDefinition = Core.ArgumentDefinition
type ArgumentSlot = Core.ArgumentSlot
type LineOptions = Core.LineOptions
type Store = Core.Store
type Argument<T> = Core.Argument<T>

----- CONFIG -----
const IS_SERVER = RunService:IsServer()
const IS_CLIENT = RunService:IsClient()
const ERROR_SEPARATOR = Messages.Feedback.ARGUMENT_ERROR_SEPARATOR
const GET_ERROR_LEVEL = Limits.CALLER_ERROR_LEVEL
const TRACEBACK_LEVEL = 2

----- Helpers -----
const function ResolveSlot(context: CommandContext, slot: ArgumentSlot): ArgumentDefinition?
	if typeof(slot) ~= "function" then
		return slot
	end

	const spec = slot(context)
	if spec == nil then
		return nil
	end

	return {
		Kind = if spec.Optional then Enums.ArgumentKind.Optional else Enums.ArgumentKind.Required,
		Type = spec.Type,
		Name = spec.Name,
		Description = spec.Description or "",
		Default = nil,
		Guards = {},
	}
end

-- The reasons the arguments parsed so far are invalid, or "" when they are valid.
const function GetErrors(context: CommandContext, isFinal: boolean?): string
	const errors: { string } = {}
	for index, argument in context.Arguments do
		const valid, reason = argument:Validate(isFinal)
		if not valid then
			table.insert(
				errors,
				Messages.Feedback.ARGUMENT_ERROR(
					index,
					argument.Name,
					reason or Messages.Feedback.DEFAULT_VALIDATION_ERROR
				)
			)
		end
	end
	return table.concat(errors, ERROR_SEPARATOR)
end

-- Code that reads an argument before the final validation errors when the argument is invalid.
-- Returns why it is, or raises `err` again when the arguments are not the problem.
const function ExplainError(context: CommandContext, err: any): string
	const errors = GetErrors(context, true)
	if errors == "" then
		error(err, 0)
	end
	return errors
end

const function Traceback(err: any): string
	return debug.traceback(tostring(err), TRACEBACK_LEVEL)
end

const function ToLineOptions(options: (LineOptions | Color3)?): LineOptions?
	if typeof(options) == "Color3" then
		return { Color = options }
	end
	return options
end

-- Any non-nil hook or guard result stops the command, even when untyped code returns `false`.
const function ToDenial(result: unknown): string
	return if typeof(result) == "string" then result else Messages.Feedback.BLOCKED
end

----- Methods -----
const function Parse(self: CommandContext, allowIncompleteArguments: boolean?): (boolean, string?)
	local hadOptional = false

	for index, slot in self.Definition.Arguments do
		const resolved, definition = xpcall(ResolveSlot, Traceback, self, slot)
		if not resolved then
			const reason = ExplainError(self, definition)
			if allowIncompleteArguments then
				break
			end
			return false, reason
		end
		if definition == nil then
			break
		end

		const required = definition.Kind == Enums.ArgumentKind.Required
		if required and hadOptional then
			Log.Fail(Messages.Errors.REQUIRED_AFTER_OPTIONAL(self.Name), 1)
		end
		if not required then
			hadOptional = true
		end

		const rawArgument = self.RawArguments[index]
		if rawArgument == nil and required and not allowIncompleteArguments then
			return false, Messages.Feedback.MISSING_ARGUMENT(index, definition.Name)
		end

		if rawArgument ~= nil or allowIncompleteArguments then
			self.Arguments[index] = ArgumentContextClass.new(self, definition, rawArgument or "")
		end
	end

	return true, nil
end

const function Validate(self: CommandContext, isFinal: boolean?): (boolean, string)
	self._Validated = true
	self._FinalValidated = self._FinalValidated or isFinal == true

	const errors = GetErrors(self, isFinal)
	return errors == "", errors
end

const function Run(self: CommandContext): string
	if not self._Validated then
		Log.Fail(Messages.Errors.MUST_VALIDATE_BEFORE_RUN, 1)
	end

	const dispatcher = self.Cmdr.Dispatcher

	const hooksRan, beforeRunResult =
		xpcall(dispatcher.RunHooks, Traceback, dispatcher, Enums.HookType.BeforeRun, self)
	if not hooksRan then
		return ExplainError(self, beforeRunResult)
	end
	if beforeRunResult ~= nil then
		return ToDenial(beforeRunResult)
	end

	const definition = self.Definition

	-- Final validation can make web requests, and so can the guards, which read the arguments. They
	-- wait until the hooks allowed the command and are skipped on the server when there is no
	-- handler to run.
	if IS_CLIENT or definition.ServerRun ~= nil then
		if not self._FinalValidated then
			const valid, reason = self:Validate(true)
			if not valid then
				return reason
			end
		end

		const guardResult = dispatcher:RunGuards(self)
		if guardResult ~= nil then
			return ToDenial(guardResult)
		end
	end

	if IS_CLIENT then
		const collectData = definition.Data
		if collectData and self._Data == nil then
			self._Data = collectData(self)
		end

		const clientRun = definition.ClientRun
		if clientRun then
			self._Response = clientRun(self)
		end
	end

	if self._Response == nil then
		if IS_SERVER then
			const serverRun = definition.ServerRun
			if serverRun then
				self._Response = serverRun(self)
			else
				Log.Warn(
					if definition.ClientRun
						then Messages.Warnings.FELL_BACK_WITHOUT_SERVER(self.Name)
						else Messages.Warnings.NO_IMPLEMENTATION(self.Name)
				)
				self._Response = Messages.Feedback.NO_IMPLEMENTATION
			end
		else
			self._Response = dispatcher:Send(self.RawText, self._Data)
		end
	end

	const afterRunResult = dispatcher:RunHooks(Enums.HookType.AfterRun, self)
	if afterRunResult then
		return afterRunResult
	end

	return self._Response or Messages.Feedback.COMMAND_EXECUTED
end

const function GetArgument(self: CommandContext, index: number): ArgumentContext?
	return self.Arguments[index]
end

const function GetLastArgument(self: CommandContext): ArgumentContext?
	for index = #self.Arguments, 1, -1 do
		const argument = self.Arguments[index]
		if argument then
			return argument
		end
	end
	return nil
end

const function Get<T>(self: CommandContext, argument: Argument<T>): T
	const values = self._Values or (self:GatherArgumentValues())
	self._Values = values

	const index = table.find(self.Definition.ArgumentKeys, argument.Key)
	if index == nil then
		return Log.Fail(Messages.Errors.UNKNOWN_ARGUMENT(argument.Name, self.Name), GET_ERROR_LEVEL)
	end
	return values[index]
end

const function GatherArgumentValues(self: CommandContext): ({ any }, number)
	const slots = self.Definition.Arguments
	const values: { any } = table.create(#slots)

	for index, slot in slots do
		const argument = self.Arguments[index]
		if argument then
			values[index] = argument:GetValue()
		elseif typeof(slot) ~= "function" then
			values[index] = slot.Default
		end
	end

	return values, #slots
end

const function GetData(self: CommandContext): any
	if self._Data ~= nil then
		return self._Data
	end

	const collectData = self.Definition.Data
	if collectData and IS_CLIENT then
		self._Data = collectData(self)
	end

	return self._Data
end

const function GetResponse(self: CommandContext): string?
	return self._Response
end

const function GetStore(self: CommandContext, name: string): Store
	return self.Cmdr.Registry:GetStore(name)
end

const function SendEvent(self: CommandContext, player: Player, event: string, ...: any)
	self.Cmdr.Dispatcher:SendEvent(player, event, ...)
end

const function BroadcastEvent(self: CommandContext, event: string, ...: any)
	self.Cmdr.Dispatcher:BroadcastEvent(event, ...)
end

const function Reply(self: CommandContext, text: string, options: (LineOptions | Color3)?)
	self.Cmdr.Dispatcher:SendEvent(self.Executor, Names.Events.ADD_LINE, text, ToLineOptions(options))
end

const function HasImplementation(self: CommandContext): boolean
	const definition = self.Definition
	return (IS_CLIENT and definition.ClientRun ~= nil) or definition.ServerRun ~= nil
end

----- Class -----
const function NewCommandContext(options: CommandContextOptions): CommandContext
	const definition = options.Definition

	const self: CommandContext = {
		Cmdr = options.Cmdr,
		Definition = definition,
		Name = definition.Name,
		Alias = options.Alias,
		Group = definition.Group,
		Executor = options.Executor,
		RawText = options.RawText,
		RawArguments = options.RawArguments,
		Arguments = {},
		State = {},

		_Data = options.Data,
		_Values = nil,
		_Response = nil,
		_Validated = false,
		_FinalValidated = false,

		Parse = Parse,
		Validate = Validate,
		Run = Run,
		GetArgument = GetArgument,
		GetLastArgument = GetLastArgument,
		Get = Get,
		GatherArgumentValues = GatherArgumentValues,
		GetData = GetData,
		GetResponse = GetResponse,
		GetStore = GetStore,
		SendEvent = SendEvent,
		BroadcastEvent = BroadcastEvent,
		Reply = Reply,
		HasImplementation = HasImplementation,
	}

	return self
end

const CommandContextClass: Core.CommandContextClass = {
	new = NewCommandContext,
}

----- Return -----
return CommandContextClass
