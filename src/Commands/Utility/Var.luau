--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Guards = require("../../Guards")
const Names = require("../../Constants/Names")

----- Arguments -----
const Key = Argument.new(Types.StoredKey, {
	Name = "Key",
	Description = "The key to get, retrieved from your user data store. Keys prefixed with . are not saved. Keys prefixed with $ are game-wide. Keys prefixed with $. are game-wide and non-saved.",
	Guards = { Guards.IsDataStoreAvailable },
})

----- Command -----
-- Records the key for autocomplete on the client, then reads it on the server.
return table.freeze({
	Key = Key,
	Command = Command.new({
		Name = "var",
		Description = "Gets a stored variable.",
		Group = Groups.DEFAULT_UTIL,
		AutoExec = {
			'alias "init-edit|Edit your initialization script." edit ${var init} \\\\\n && var= init ||',
			'alias "init-run|Re-runs the initialization script manually." run-lines ${var init}',
			"init-run",
		},
		Arguments = { Key },
		Client = function(context)
			context:GetStore(Names.Stores.VARS_USED)[context:Get(Key)] = true
			return nil
		end,
	}),
})
