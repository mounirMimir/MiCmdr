--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")

----- Arguments -----
const Operation = Argument.new(Types.MathOperator, {
	Name = "Operation",
	Description = "A math operation.",
})

const Left = Argument.new(Types.Number, {
	Name = "Value",
	Description = "A number value.",
})

const Right = Argument.new(Types.Number, {
	Name = "Value",
	Description = "A number value.",
})

----- Command -----
return table.freeze({
	Operation = Operation,
	Left = Left,
	Right = Right,
	Command = Command.new({
		Name = "math",
		Description = "Perform a math operation on 2 values.",
		Group = Groups.DEFAULT_UTIL,
		AutoExec = {
			'alias "+|Perform an addition." math + $1{number|Number} $2{number|Number}',
			'alias "-|Perform a subtraction." math - $1{number|Number} $2{number|Number}',
			'alias "*|Perform a multiplication." math * $1{number|Number} $2{number|Number}',
			'alias "/|Perform a division." math / $1{number|Number} $2{number|Number}',
			'alias "**|Perform an exponentiation." math ** $1{number|Number} $2{number|Number}',
			'alias "%|Perform a modulus." math % $1{number|Number} $2{number|Number}',
		},
		Arguments = { Operation, Left, Right },
		Client = function(context)
			return tostring(context:Get(Operation).Perform(context:Get(Left), context:Get(Right)))
		end,
	}),
})
