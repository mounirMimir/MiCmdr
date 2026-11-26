--!strict
-- Lazily probes the MiCmdr data store on the server. `Get` yields until the probe finished
-- and returns nil when data stores are unavailable (unpublished place, API access off).

--- Services ---
const DataStoreService = game:GetService("DataStoreService")
const RunService = game:GetService("RunService")

--- Dependencies ---
const Names = require("../../Constants/Names")

--- State ---
local probed = false
local dataStore: GlobalDataStore? = nil
const waiting: { thread } = {}

--- Functions ---
const function Probe()
	const success, result = pcall(function(): GlobalDataStore
		const store = DataStoreService:GetDataStore(Names.Persistence.DATA_STORE)
		store:GetAsync(Names.Persistence.DATA_STORE_PROBE_KEY)
		return store
	end)

	dataStore = if success then result else nil
	probed = true

	for _, thread in waiting do
		task.spawn(thread)
	end
	table.clear(waiting)
end

if RunService:IsServer() then
	task.spawn(Probe)
end

----- DataStore -----
const DataStore = {}

function DataStore.Get(): GlobalDataStore?
	if RunService:IsClient() then
		return nil
	end

	if not probed then
		table.insert(waiting, coroutine.running())
		coroutine.yield()
	end

	return dataStore
end

----- Return -----
return table.freeze(DataStore)
