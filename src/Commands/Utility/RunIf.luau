--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Type = require("../../Core/Type")
const CommandString = require("../../Core/Util/CommandString")

----- Types -----
-- Returns the text to run when the condition holds, or nil.
type Condition = (text: string, argument: string) -> string?

----- Constants -----
const CONDITIONS: { [string]: Condition } = table.freeze({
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
	greaterThan = function(text: string, argument: string): string?
		return if (tonumber(argument) :: number) > (tonumber(text) :: number) then text else nil
	end,
	lessThan = function(text: string, argument: string): string?
		return if (tonumber(argument) :: number) < (tonumber(text) :: number) then text else nil
	end,
	greaterThanOrEqual = function(text: string, argument: string): string?
		return if (tonumber(argument) :: number) >= (tonumber(text) :: number) then text else nil
	end,
	lessThanOrEqual = function(text: string, argument: string): string?
		return if (tonumber(argument) :: number) <= (tonumber(text) :: number) then text else nil
	end,
	length = function(text: string, argument: string): string?
		return if #text == tonumber(argument) then text else nil
	end,
})

const CONDITION_NAMES: { string } = {}
for name in CONDITIONS do
	table.insert(CONDITION_NAMES, name)
end
table.sort(CONDITION_NAMES)

----- Types -----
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
return table.freeze({
	Condition = Condition,
	Argument = ConditionArgument,
	TestAgainst = TestAgainst,
	CommandToRun = CommandToRun,
	Command = Command.new({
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

			const dispatcher = context.Cmdr.Dispatcher
			return dispatcher:EvaluateAndRun(CommandString.RunEmbedded(dispatcher, context:Get(CommandToRun) or text))
		end,
	}),
})
