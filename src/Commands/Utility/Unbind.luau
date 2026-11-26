--!strict
----- Services -----
const ContextActionService = game:GetService("ContextActionService")

----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Names = require("../../Constants/Names")
const Responses = require("../../Constants/Responses")

----- Arguments -----
const Input = Argument.new(Types.UserInputOrPlayer, {
	Name = "Input/Key",
	Description = "The key or input type you'd like to unbind.",
})

----- Command -----
return table.freeze({
	Input = Input,
	Command = Command.new({
		Name = "unbind",
		Description = "Unbinds an input previously bound with bind.",
		Group = Groups.DEFAULT_UTIL,
		Arguments = { Input },
		Client = function(context)
			const input = context:Get(Input)
			const binds = context:GetStore(Names.Stores.BINDS)
			const existing = binds[input]
			if existing == nil then
				return Responses.Utility.NOT_BOUND
			end

			if typeof(existing) == "string" then
				ContextActionService:UnbindAction(existing)
			end
			binds[input] = nil

			return Responses.Utility.UNBOUND
		end,
	}),
})
