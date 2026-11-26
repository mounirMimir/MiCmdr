--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")

----- Constants -----
const DEFAULT_LOWER_BOUND = 1

----- State -----
const generator = Random.new()

----- Arguments -----
const First = Argument.new(Types.Integer, {
	Name = "First number",
	Description = "If second number is nil, random number is between 1 and this value. If second number is provided, number is between this number and the second number.",
})

const Second = Argument.Optional(Types.Integer, {
	Name = "Second number",
	Description = "The upper bound.",
})

----- Command -----
return table.freeze({
	First = First,
	Second = Second,
	Command = Command.new({
		Name = "rand",
		Description = "Returns a random number between min and max.",
		Group = Groups.DEFAULT_UTIL,
		Arguments = { First, Second },
		Client = function(context)
			const first = context:Get(First)
			const other = context:Get(Second) or DEFAULT_LOWER_BOUND
			return tostring(generator:NextInteger(math.min(first, other), math.max(first, other)))
		end,
	}),
})
