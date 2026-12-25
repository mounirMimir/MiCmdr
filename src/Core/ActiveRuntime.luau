--!strict
-- The runtime of the current realm. There is exactly one per realm, set by Server/Client
-- `Start`, and read by built-in types that need the live registry (`command`, `type`, ...).

----- Shared -----
const Limits = require("../Constants/Limits")
const Messages = require("../Constants/Messages")
const Names = require("../Constants/Names")
const Log = require("./Util/Log")

----- Types -----
const Core = require("../Typedef/Core")
type Runtime = Core.Runtime

----- variables -----
local current: Runtime? = nil

----- ActiveRuntime -----
const ActiveRuntime = {}

function ActiveRuntime.Set(runtime: Runtime)
	current = runtime
end

function ActiveRuntime.Get(): Runtime
	const runtime = current
	if runtime == nil then
		return Log.Fail(Messages.Errors.NOT_STARTED(Names.PACKAGE), Limits.FUNCTION_ERROR_LEVEL)
	end
	return runtime
end

----- Return -----
return table.freeze(ActiveRuntime)
