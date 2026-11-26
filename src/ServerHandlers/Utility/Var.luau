--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Var = require("../../Commands/Utility/Var")
const StoredKey = require("../../Commands/Shared/StoredKey")
const DataStore = require("../../Core/Util/DataStore")
const Messages = require("../../Constants/Messages")
const Syntax = require("../../Constants/Syntax")

----- Functions -----
const function Stringify(value: unknown): string
	if value == nil then
		return ""
	end
	if typeof(value) == "table" then
		const parts: { string } = {}
		for _, entry in value :: { unknown } do
			table.insert(parts, tostring(entry))
		end
		return table.concat(parts, Syntax.Separators.LIST)
	end
	return tostring(value)
end

----- Handler -----
return Command.OnServer(Var.Command, function(context)
	const rawKey = context:Get(Var.Key)
	const parsed = StoredKey.Parse(rawKey, context.Executor)

	if not parsed.Saved then
		return Stringify(context:GetStore(parsed.Namespace)[parsed.Key])
	end

	const dataStore = DataStore.Get()
	if dataStore == nil then
		return Messages.Guards.DATA_STORE_UNAVAILABLE
	end

	return Stringify((dataStore:GetAsync(StoredKey.DataStoreKey(parsed))))
end)
