--!strict
----- Shared -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Type = require("../../Core/Type")
const CommandString = require("../../Core/Util/CommandString")

----- Types -----
-- Returns the text to run when the condition holds, or nil.
type Condition = (text: string, argument: string) -> string?

----- Helpers -----
-- A numeric condition. When either side is not a number the condition fails rather than erroring.
const function NumberCondition(compare: (argument: number, text: number) -> boolean): Condition
	return function(text: string, argument: string): string?
		const left, right = tonumber(argument), tonumber(text)
		if left == nil or right == nil then
			return nil
		end
		return if compare(left, right) then text else nil
	end
end

----- CONFIG -----
const CONDITIONS: { [string]: Condition } = {
	startsWith = function(text: string, argument: string): string?
		return if string.sub(text, 1, #argument) == argument then string.sub(text, #argument + 1) else nil
	end,
	contains = function(text: string, argument: string): string?
		return if string.find(text, argument, 1, true) then text else nil
	end,
	endsWith = function(text: string, argument: string): string?
		return if string.sub(text, -#argument) == argument then string.sub(text, 1, -#argument - 1) else nil
	end,
	pattern = function(text: string, argument: string): string?
		return if string.match(text, argument) then text else nil
	end,
	equals = function(text: string, argument: string): string?
		return if text == argument then text else nil
	end,
	notEquals = function(text: string, argument: string): string?
		return if text ~= argument then text else nil
	end,
	greaterThan = NumberCondition(function(argument: number, text: number): boolean
		return argument > text
	end),
	lessThan = NumberCondition(function(argument: number, text: number): boolean
		return argument < text
	end),
	greaterThanOrEqual = NumberCondition(function(argument: number, text: number): boolean
		return argument >= text
	end),
	lessThanOrEqual = NumberCondition(function(argument: number, text: number): boolean
		return argument <= text
	end),
	length = function(text: string, argument: string): string?
		return if #text == tonumber(argument) then text else nil
	end,
}
-- Frozen after the annotation, since `table.freeze` on the literal would type it read-only.
table.freeze(CONDITIONS)

const CONDITION_NAMES: { string } = {}
for name in CONDITIONS do
	table.insert(CONDITION_NAMES, name)
end
table.sort(CONDITION_NAMES)

const COMMAND_ARGUMENT = 4

----- Type Definitions -----
const ConditionType = Type.Enum("conditionFunction", CONDITION_NAMES)

----- Arguments -----
const Condition = Argument.new(ConditionType, {
	Name = "Condition",
	Description = "The condition function.",
})

const ConditionArgument = Argument.new(Types.String, {
	Name = "Argument",
	Description = "The argument to the condition function.",
})

const TestAgainst = Argument.new(Types.String, {
	Name = "Test against",
	Description = "The text to test against.",
})

const CommandToRun = Argument.Optional(Types.String, {
	Name = "Command",
	Description = "The command string to run if requirements are met. If omitted, return value from condition function is used.",
})

----- Command -----
return table.freeze {
	Condition = Condition,
	Argument = ConditionArgument,
	TestAgainst = TestAgainst,
	CommandToRun = CommandToRun,
	Command = Command.new {
		Name = "runif",
		Description = "Runs a given command string if a certain condition is met.",
		Group = Groups.DEFAULT_UTIL,
		Arguments = { Condition, ConditionArgument, TestAgainst, CommandToRun },
		Client = function(context)
			const condition = CONDITIONS[context:Get(Condition)]
			const success, text = pcall(condition, context:Get(TestAgainst), context:Get(ConditionArgument))
			if not success or text == nil then
				return ""
			end

			-- An empty command, such as an unset variable, was still given. Falling back to the tested
			-- text would run that text as a command.
			const isOmitted = context:GetArgument(COMMAND_ARGUMENT) == nil
			const commandText = context:Get(CommandToRun) or (if isOmitted then text else "")

			const dispatcher = context.Cmdr.Dispatcher
			return dispatcher:EvaluateAndRun(CommandString.RunEmbedded(dispatcher, commandText))
		end,
	},
}
