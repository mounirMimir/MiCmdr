--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Groups = require("../../Constants/Groups")

----- Command -----
return table.freeze({
	Command = Command.new({
		Name = "exit",
		Aliases = { "escape" },
		Description = "Exits the console.",
		Group = Groups.DEFAULT_UTIL,
		Client = function(context)
			const interface = context.Cmdr:GetInterface()
			if interface then
				interface:Hide()
			end
			return ""
		end,
	}),
})
