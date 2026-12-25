--!strict
-- Commands are plain definitions. Exposed publicly as `MiCmdr.Command`.
--   Command.new({ Name = "kick", Arguments = { Players, Reason }, Client = ... })
--   Command.OnServer(command, function(context) ... end) -- in a server-only module

----- Services -----
const RunService = game:GetService "RunService"

----- Shared -----
const Enums = require("../Enums")
const Argument = require("./Argument")
const Groups = require("../Constants/Groups")
const Limits = require("../Constants/Limits")
const Messages = require("../Constants/Messages")
const Log = require("./Util/Log")

----- Types -----
const Core = require("../Typedef/Core")

type Command = Core.Command
type CommandSpec = Core.CommandSpec
type CommandHandler = Core.CommandHandler
type CommandDefinitionInternal = Core.CommandDefinitionInternal
type ArgumentSlot = Core.ArgumentSlot
type ArgumentKey = Core.ArgumentKey

type CommandClass = {
	read new: (spec: CommandSpec) -> Command,
	read OnServer: (command: Command, handler: CommandHandler) -> Command,
}

----- CONFIG -----
const SERVER_HANDLER = "server"
const EXPECTED_COMMAND = "command from Command.new"

----- variables -----
-- Only Command.new may write to a definition; OnServer finds the writable view here.
const writable: { [Command]: CommandDefinitionInternal } = {}
setmetatable(writable, { __mode = "k" })

----- Fn Refs -----
const Fail = Log.Fail

----- Helpers -----
const function IsOptionalSlot(slot: ArgumentSlot): boolean
	-- A dynamic argument can resolve to optional, so it counts as one.
	return typeof(slot) == "function" or slot.Kind ~= Enums.ArgumentKind.Required
end

----- Command -----
const CommandClass: CommandClass = {
	new = function(spec)
		if typeof(spec.Name) ~= "string" or spec.Name == "" then
			Fail(Messages.Errors.EMPTY_COMMAND_NAME)
		end

		const slots: { ArgumentSlot } = {}
		const keys: { ArgumentKey } = {}
		local hadOptional = false

		for index, argument in spec.Arguments or {} do
			const slot = Argument._SlotOf(argument)
			if slot == nil then
				return Fail(Messages.Errors.INVALID_ARGUMENT_HANDLE(spec.Name, index))
			end

			const optional = IsOptionalSlot(slot)

			if not optional and hadOptional then
				Fail(Messages.Errors.REQUIRED_AFTER_OPTIONAL(spec.Name))
			end
			hadOptional = hadOptional or optional

			table.insert(slots, slot)
			table.insert(keys, argument.Key)
		end

		const definition: CommandDefinitionInternal = {
			Name = spec.Name,
			Aliases = table.clone(spec.Aliases or {}),
			Description = spec.Description or "",
			Group = spec.Group or Groups.NONE,
			AutoExec = table.clone(spec.AutoExec or {}),
			Arguments = slots,
			ArgumentKeys = keys,
			Guards = table.clone(spec.Guards or {}),
			ClientRun = spec.Client,
			ServerRun = nil,
			Data = spec.Data,
		}

		const command: Command = table.freeze { Definition = definition }
		writable[command] = definition
		return command
	end,

	-- Attaches the server half. Call it from a server-only module so it never replicates.
	OnServer = function(command, handler)
		if RunService:IsClient() then
			Fail(Messages.Errors.SERVER_ONLY(`{command.Definition.Name} OnServer`))
		end

		const definition = writable[command]
		if definition == nil then
			return Fail(Messages.Errors.INVALID_ARGUMENT(Limits.FIRST_ARGUMENT, EXPECTED_COMMAND, typeof(command)))
		end
		if definition.ServerRun then
			Fail(Messages.Errors.HANDLER_ALREADY_SET(definition.Name, SERVER_HANDLER))
		end

		definition.ServerRun = handler
		return command
	end,
}

----- Return -----
return CommandClass
