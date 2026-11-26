--!strict
-- One evaluation of a command: parsing, validation and the run pipeline
-- (BeforeRun hooks -> guards -> data -> client handler -> server handler -> AfterRun hooks).

----- Services -----
const RunService = game:GetService("RunService")

----- Typedef -----
const Core = require("../Typedef/Core")

type CommandContext = Core.CommandContext
type CommandContextOptions = Core.CommandContextOptions
type ArgumentContext = Core.ArgumentContext
type ArgumentDefinition = Core.ArgumentDefinition
type ArgumentSlot = Core.ArgumentSlot
type LineOptions = Core.LineOptions

type PrivateAttributes = {
	_Data: any,
	_Values: { any }?,
	_Response: string?,
	_Validated: boolean,
}

type CommandContextInternal = CommandContext & PrivateAttributes

type CommandContextClass = {
	read new: (options: CommandContextOptions) -> CommandContext,
}

----- Dependencies -----
const Enums = require("../Enums")
const Limits = require("../Constants/Limits")
const Messages = require("../Constants/Messages")
const Names = require("../Constants/Names")
const ArgumentContextClass = require("./ArgumentContext")

----- Constants -----
const IS_SERVER = RunService:IsServer()
const IS_CLIENT = RunService:IsClient()
const ERROR_SEPARATOR = Messages.Feedback.ARGUMENT_ERROR_SEPARATOR
const GET_ERROR_LEVEL = Limits.CALLER_ERROR_LEVEL

----- Functions -----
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

const function ToLineOptions(options: (LineOptions | Color3)?): LineOptions?
	if typeof(options) == "Color3" then
		return { Color = options }
	end
	return options
end

----- Class -----
const PublicMethods: Core.CommandContextPublicMethods<CommandContextInternal> = {
	Parse = function(self, allowIncompleteArguments)
		local hadOptional = false

		for index, slot in self.Definition.Arguments do
			const definition = ResolveSlot(self, slot)
			if definition == nil then
				break
			end

			const required = definition.Kind == Enums.ArgumentKind.Required
			if required and hadOptional then
				error(`{Names.LOG_PREFIX} {Messages.Errors.REQUIRED_AFTER_OPTIONAL(self.Name)}`)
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
	end,

	Validate = function(self, isFinal)
		self._Validated = true

		const errors: { string } = {}
		for index, argument in self.Arguments do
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

		return #errors == 0, table.concat(errors, ERROR_SEPARATOR)
	end,

	Run = function(self)
		if not self._Validated then
			error(`{Names.LOG_PREFIX} {Messages.Errors.MUST_VALIDATE_BEFORE_RUN}`)
		end

		const dispatcher = self.Cmdr.Dispatcher

		const beforeRunResult = dispatcher:RunHooks(Enums.HookType.BeforeRun, self)
		if beforeRunResult then
			return beforeRunResult
		end

		const guardResult = dispatcher:RunGuards(self)
		if guardResult then
			return guardResult
		end

		const definition = self.Definition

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
					warn(
						`{Names.LOG_PREFIX} {if definition.ClientRun
							then Messages.Warnings.FELL_BACK_WITHOUT_SERVER(self.Name)
							else Messages.Warnings.NO_IMPLEMENTATION(self.Name)}`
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
	end,

	GetArgument = function(self, index)
		return self.Arguments[index]
	end,

	GetLastArgument = function(self)
		for index = #self.Arguments, 1, -1 do
			const argument = self.Arguments[index]
			if argument then
				return argument
			end
		end
		return nil
	end,

	Get = function<T>(self: CommandContextInternal, argument: Core.Argument<T>): T
		local values = self._Values
		if values == nil then
			values = (self:GatherArgumentValues())
			self._Values = values
		end

		const index = table.find(self.Definition.ArgumentKeys, argument.Key)
		if index == nil then
			error(`{Names.LOG_PREFIX} {Messages.Errors.UNKNOWN_ARGUMENT(argument.Name, self.Name)}`, GET_ERROR_LEVEL)
		end
		return (values :: { any })[index]
	end,

	GatherArgumentValues = function(self)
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
	end,

	GetData = function(self)
		if self._Data ~= nil then
			return self._Data
		end

		const collectData = self.Definition.Data
		if collectData and IS_CLIENT then
			self._Data = collectData(self)
		end

		return self._Data
	end,

	GetResponse = function(self)
		return self._Response
	end,

	GetStore = function(self, name)
		return self.Cmdr.Registry:GetStore(name)
	end,

	SendEvent = function(self, player, event, ...)
		self.Cmdr.Dispatcher:SendEvent(player, event, ...)
	end,

	BroadcastEvent = function(self, event, ...)
		self.Cmdr.Dispatcher:BroadcastEvent(event, ...)
	end,

	Reply = function(self, text, options)
		self.Cmdr.Dispatcher:SendEvent(self.Executor, Names.Events.ADD_LINE, text, ToLineOptions(options))
	end,

	HasImplementation = function(self)
		const definition = self.Definition
		return (IS_CLIENT and definition.ClientRun ~= nil) or definition.ServerRun ~= nil
	end,
}

const CommandContextClass: CommandContextClass = {
	new = function(options)
		const definition = options.Definition

		const self: CommandContextInternal = {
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

			Parse = PublicMethods.Parse,
			Validate = PublicMethods.Validate,
			Run = PublicMethods.Run,
			GetArgument = PublicMethods.GetArgument,
			GetLastArgument = PublicMethods.GetLastArgument,
			Get = PublicMethods.Get,
			GatherArgumentValues = PublicMethods.GatherArgumentValues,
			GetData = PublicMethods.GetData,
			GetResponse = PublicMethods.GetResponse,
			GetStore = PublicMethods.GetStore,
			SendEvent = PublicMethods.SendEvent,
			BroadcastEvent = PublicMethods.BroadcastEvent,
			Reply = PublicMethods.Reply,
			HasImplementation = PublicMethods.HasImplementation,
		}

		return self
	end,
}

----- Return -----
return CommandContextClass
