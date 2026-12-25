--!strict
----- Services -----
const ContextActionService = game:GetService "ContextActionService"
const Players = game:GetService "Players"
const TextChatService = game:GetService "TextChatService"

----- Shared -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Names = require("../../Constants/Names")
const Responses = require("../../Constants/Responses")
const Syntax = require("../../Constants/Syntax")
const Theme = require("../../Constants/Theme")
const CommandString = require("../../Core/Util/CommandString")

----- Types -----
const Core = require("../../Typedef/Core")
type Registry = Core.Registry
type CommandContext = Core.CommandContext

type ChatBind = (message: TextChatMessage) -> ()
type BindStore = { [EnumItem | Player]: string | ChatBind }

----- variables -----
local chatHelperInstalled = false

----- Helpers -----
const function GetBinds(registry: Registry): BindStore
	-- Stores are `{ [any]: any }`, so the bind store's shape is up to this module.
	return registry:GetStore(Names.Stores.BINDS)
end

const function InstallChatHelper(registry: Registry)
	chatHelperInstalled = true

	Players.PlayerRemoving:Connect(function(player: Player)
		GetBinds(registry)[player] = nil
	end)

	TextChatService.MessageReceived:Connect(function(message: TextChatMessage)
		const source = message.TextSource
		const player = if source then Players:GetPlayerByUserId(source.UserId) else nil
		const bind = if player then GetBinds(registry)[player] else nil
		if typeof(bind) == "function" then
			bind(message)
		end
	end)
end

const function BindInput(context: CommandContext, input: Enum.KeyCode | Enum.UserInputType, commandString: string): string
	const dispatcher = context.Cmdr.Dispatcher
	const actionName = `{Names.Actions.BIND_PREFIX}{input}`

	const function RunBoundCommand()
		context:Reply(dispatcher:EvaluateAndRun(CommandString.RunEmbedded(dispatcher, commandString)))
	end

	ContextActionService:BindActionAtPriority(
		actionName,
		function(_actionName: string, state: Enum.UserInputState): Enum.ContextActionResult
			if state == Enum.UserInputState.Begin then
				task.spawn(RunBoundCommand)
			end
			return Enum.ContextActionResult.Pass
		end,
		false,
		Enum.ContextActionPriority.High.Value,
		input
	)

	return actionName
end

const function BindChat(context: CommandContext, player: Player, commandString: string): ChatBind
	const dispatcher = context.Cmdr.Dispatcher

	return function(message: TextChatMessage)
		-- The message comes from another player, so it must only ever be inserted as an argument.
		const chatCommand = CommandString.RunEmbedded(dispatcher, commandString, { message.Text })
		const result = dispatcher:EvaluateAndRun(chatCommand)
		context:Reply(Responses.Utility.CHAT_BIND_OUTPUT(player.Name, chatCommand, result), Theme.Colors.BIND_OUTPUT)
	end
end

----- Arguments -----
const Input = Argument.new(Types.UserInputOrPlayer, {
	Name = "Input",
	Description = "The key or input type you'd like to bind the command to.",
})

const BoundCommand = Argument.new(Types.Command, {
	Name = "Command",
	Description = "The command you want to run on this input.",
})

const Arguments = Argument.Default(Types.String, "", {
	Name = "Arguments",
	Description = "The arguments for the command.",
})

----- Command -----
return table.freeze {
	Input = Input,
	BoundCommand = BoundCommand,
	Arguments = Arguments,
	Command = Command.new {
		Name = "bind",
		Description = "Binds a command string to a key or mouse input, or to a player's chat messages with @player.",
		Group = Groups.DEFAULT_UTIL,
		Arguments = { Input, BoundCommand, Arguments },
		Client = function(context)
			const registry = context.Cmdr.Registry
			if not chatHelperInstalled then
				InstallChatHelper(registry)
			end

			const input = context:Get(Input)
			const binds = GetBinds(registry)
			const existing = binds[input]
			if typeof(existing) == "string" then
				ContextActionService:UnbindAction(existing)
			end

			const commandString = `{context:Get(BoundCommand)}{Syntax.Separators.WORD}{context:Get(Arguments)}`
			if typeof(input) == "EnumItem" then
				binds[input] = BindInput(context, input, commandString)
			else
				binds[input] = BindChat(context, input, commandString)
			end

			return Responses.Utility.BOUND
		end,
	},
}
