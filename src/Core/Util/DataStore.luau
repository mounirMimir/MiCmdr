--!strict
-- Access to the data store behind the `var` commands. The data store is opened lazily, the first
-- time `Get` is called, so games that never use saved variables never touch it. `Get` yields
-- until the probe finished and returns nil when data stores are unavailable (unpublished place,
-- API access off).

----- Services -----
const DataStoreService = game:GetService "DataStoreService"
const RunService = game:GetService "RunService"

----- Shared -----
const Limits = require("../../Constants/Limits")
const Messages = require("../../Constants/Messages")
const Names = require("../../Constants/Names")
const Log = require("./Log")

----- Types -----
const Core = require("../../Typedef/Core")
type DataStoreOptions = Core.DataStoreOptions

export type Settings = {
	read Name: string,
	read KeyPrefix: string,
	read GlobalNamespace: string,
}

----- CONFIG -----
-- `Configure` is reached through `Server.Start`, so the developer's call is one frame above `Fail`'s default.
const ERROR_LEVEL = Limits.CALLER_ERROR_LEVEL

----- variables -----
local settings: Settings = table.freeze {
	Name = Names.Persistence.DATA_STORE,
	KeyPrefix = Names.Persistence.VAR_NAMESPACE_PREFIX,
	GlobalNamespace = Names.Persistence.VAR_GLOBAL_NAMESPACE,
}

local probeStarted = false
local probed = false
local dataStore: GlobalDataStore? = nil
const waiting: { thread } = {}

----- Fn Refs -----
const Fail = Log.Fail

----- Helpers -----
const function Probe(name: string)
	const store = DataStoreService:GetDataStore(name)
	const ok = pcall(store.GetAsync, store, Names.Persistence.DATA_STORE_PROBE_KEY, nil)

	dataStore = if ok then store else nil
	probed = true

	for _, thread in waiting do
		task.spawn(thread)
	end
	table.clear(waiting)
end

----- DataStore -----
const DataStore = {}

--[[
	Applies the developer's `ServerOptions.DataStore`. Unset fields keep their defaults from
	`Names.Persistence`. Called once by `Server.Start`, before the data store is first used.
	Errors if a given field is not a non-empty string, or if the data store was already opened.
]]
function DataStore.Configure(options: DataStoreOptions?)
	if probeStarted then
		Fail(Messages.Errors.DATA_STORE_CONFIGURED_TOO_LATE, ERROR_LEVEL)
	end

	const given: DataStoreOptions = options or {}

	-- `unknown`, not `string`: these come from the developer and are only checked below.
	const provided: { [string]: unknown } = {
		Name = given.Name,
		KeyPrefix = given.KeyPrefix,
		GlobalNamespace = given.GlobalNamespace,
	}

	for field, value in provided do
		if typeof(value) ~= "string" or value == "" then
			Fail(
				Messages.Errors.INVALID_DATA_STORE_OPTION(
					field,
					if typeof(value) == "string" then "empty string" else typeof(value)
				),
				ERROR_LEVEL
			)
		end
	end

	settings = table.freeze {
		Name = if given.Name ~= nil then given.Name else Names.Persistence.DATA_STORE,
		KeyPrefix = if given.KeyPrefix ~= nil then given.KeyPrefix else Names.Persistence.VAR_NAMESPACE_PREFIX,
		GlobalNamespace = if given.GlobalNamespace ~= nil
			then given.GlobalNamespace
			else Names.Persistence.VAR_GLOBAL_NAMESPACE,
	}
end

--[[
	The data store name and key settings currently in effect (the defaults until `Configure` runs).
]]
function DataStore.GetSettings(): Settings
	return settings
end

--[[
	Returns the data store, or nil when it is unavailable (always nil on the client). The first
	call opens the data store and yields until that finished; later calls return immediately.
]]
function DataStore.Get(): GlobalDataStore?
	if RunService:IsClient() then
		return nil
	end

	if not probeStarted then
		probeStarted = true
		task.spawn(Probe, settings.Name)
	end

	if not probed then
		table.insert(waiting, coroutine.running())
		coroutine.yield()
	end

	return dataStore
end

return table.freeze(DataStore)
