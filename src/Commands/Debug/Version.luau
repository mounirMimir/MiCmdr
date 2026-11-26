--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Groups = require("../../Constants/Groups")
const Names = require("../../Constants/Names")
const Responses = require("../../Constants/Responses")

----- Command -----
return table.freeze({
	Command = Command.new({
		Name = "version",
		Description = "Shows the current version of MiCmdr.",
		Group = Groups.DEFAULT_DEBUG,
		Client = function()
			return Responses.Debug.VERSION(Names.VERSION)
		end,
	}),
})
