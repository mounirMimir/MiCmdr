--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Syntax = require("../../Constants/Syntax")

----- Arguments -----
const Json = Argument.new(Types.Json, {
	Name = "JSON",
	Description = "The JSON array.",
})

----- Command -----
return table.freeze({
	Json = Json,
	Command = Command.new({
		Name = "json-array-decode",
		Description = "Decodes a JSON Array into a comma-separated list.",
		Group = Groups.DEFAULT_UTIL,
		Arguments = { Json },
		Client = function(context)
			const value = context:Get(Json)
			if typeof(value) ~= "table" then
				return tostring(value)
			end

			const items: { string } = {}
			for index, item in value :: { any } do
				items[index] = tostring(item)
			end
			return table.concat(items, Syntax.Separators.LIST)
		end,
	}),
})
