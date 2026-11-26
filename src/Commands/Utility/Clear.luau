--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Groups = require("../../Constants/Groups")

----- Command -----
return table.freeze({
	Command = Command.new({
		Name = "clear",
		Description = "Clear all lines above the entry line of the console.",
		Group = Groups.DEFAULT_UTIL,
		Client = function(context)
			const interface = context.Cmdr:GetInterface()
			if interface then
				interface:ClearLines()
			end
			return ""
		end,
	}),
})
