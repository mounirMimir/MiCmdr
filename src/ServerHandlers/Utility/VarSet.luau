--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const VarSet = require("../../Commands/Utility/VarSet")
const StoredKey = require("../../Commands/Shared/StoredKey")
const DataStore = require("../../Core/Util/DataStore")
const Messages = require("../../Constants/Messages")

----- Handler -----
return Command.OnServer(VarSet.Command, function(context)
	const rawKey = context:Get(VarSet.Key)
	const value = context:Get(VarSet.Value)
	const parsed = StoredKey.Parse(rawKey, context.Executor)

	if not parsed.Saved then
		context:GetStore(parsed.Namespace)[parsed.Key] = value
		return value
	end

	const dataStore = DataStore.Get()
	if dataStore == nil then
		return Messages.Guards.DATA_STORE_UNAVAILABLE
	end

	dataStore:SetAsync(StoredKey.DataStoreKey(parsed), value)
	return value
end)
