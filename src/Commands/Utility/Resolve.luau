--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Syntax = require("../../Constants/Syntax")

----- Constants -----
const TYPE_ARGUMENT = 1
const OPERATOR_ARGUMENT = 2

----- Arguments -----
const TypeArgument = Argument.new(Types.TypeName, {
	Name = "Type",
	Description = "The type for which to resolve.",
})

const Operator = Argument.Dynamic("Argument Value Operator", function(context)
	const typeArgument = context:GetArgument(TYPE_ARGUMENT)
	if typeArgument == nil or not typeArgument:Validate() then
		return nil
	end

	const resolvedType = context.Cmdr.Registry:GetType(typeArgument:GetValue())
	if resolvedType == nil then
		return nil
	end

	return {
		Type = resolvedType,
		Name = "Argument Value Operator",
		Description = "The value operator to resolve. One of: * ** . ? ?N",
		Optional = true,
	}
end)

----- Command -----
return table.freeze({
	Type = TypeArgument,
	Operator = Operator,
	Command = Command.new({
		Name = "resolve",
		Description = "Resolves Argument Value Operators into lists. E.g., resolve players * gives you a list of all players.",
		Group = Groups.DEFAULT_UTIL,
		AutoExec = {
			'alias "me|Displays your username." resolve players .',
		},
		Arguments = { TypeArgument, Operator },
		Client = function(context)
			const argument = context:GetArgument(OPERATOR_ARGUMENT)
			return if argument then table.concat(argument.RawSegments, Syntax.Separators.LIST) else ""
		end,
	}),
})
