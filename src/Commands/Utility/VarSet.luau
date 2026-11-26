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
	Description = "The key to set, saved in your user data store. Keys prefixed with . are not saved. Keys prefixed with $ are game-wide. Keys prefixed with $. are game-wide and non-saved.",
	Guards = { Guards.IsDataStoreAvailable },
})

const Value = Argument.Default(Types.String, "", {
	Name = "Value",
	Description = "Value or values to set.",
})

----- Command -----
-- Records the key for autocomplete on the client, then writes it on the server.
return table.freeze({
	Key = Key,
	Value = Value,
	Command = Command.new({
		Name = "var=",
		Description = "Sets a stored value.",
		Group = Groups.DEFAULT_UTIL,
		Arguments = { Key, Value },
		Client = function(context)
			context:GetStore(Names.Stores.VARS_USED)[context:Get(Key)] = true
			return nil
		end,
	}),
})
