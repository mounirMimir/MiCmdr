--!strict
-- The server entry point.
--   local Server = MiCmdr.Server.Start()
--   Server.Registry:RegisterDefaultCommands()
--   Server.Registry:RegisterCommandsIn(ReplicatedStorage.Commands)
--   Server.Registry:RegisterServerHandlersIn(ServerScriptService.CommandHandlers)

----- Services -----
const RunService = game:GetService "RunService"

----- Shared -----
const RuntimeClass = require("./Core/Runtime")
const ActiveRuntime = require("./Core/ActiveRuntime")
const Manifest = require("./Core/Manifest")
const DataStore = require("./Core/Util/DataStore")
const RateLimiter = require("./Core/Util/RateLimiter")
const Log = require("./Core/Util/Log")
const RemoteTransport = require("./Transport")
const BuiltInTypes = require("./Types")
const Limits = require("./Constants/Limits")
const Messages = require("./Constants/Messages")

----- Types -----
const Core = require("./Typedef/Core")
const ClientTypes = require("./Typedef/Client")

type InvokeRequest = Core.InvokeRequest
type CmdrServer = ClientTypes.CmdrServer
type ServerOptions = ClientTypes.ServerOptions

----- CONFIG -----
const REALM = "MiCmdr.Server"

----- variables -----
local started: CmdrServer? = nil

----- Fn Refs -----
const Fail = Log.Fail

----- Server -----
const Server = {}

--[[
	Starts MiCmdr on the server. Call once, before any client starts.
]]
function Server.Start(options: ServerOptions?): CmdrServer
	if not RunService:IsServer() then
		Fail(Messages.Errors.SERVER_ONLY(`{REALM}.Start`))
	end
	if started then
		Fail(Messages.Errors.ALREADY_STARTED(REALM))
	end

	-- Before anything can touch the data store, and before any side effects if the options are invalid.
	DataStore.Configure(if options then options.DataStore else nil)

	const runtime = RuntimeClass.new()
	ActiveRuntime.Set(runtime)

	const transport = (if options and options.Transport then options.Transport else RemoteTransport).CreateServer()
	runtime._ServerTransport = transport

	Manifest.Create()
	runtime.Registry:RegisterTypes(BuiltInTypes.All)

	const tryConsume = RateLimiter(Limits.REQUEST_BURST, Limits.REQUESTS_PER_SECOND)
	transport:SetInvokeHandler(function(player: Player, request: InvokeRequest): string
		if not tryConsume(player) then
			return Messages.Feedback.TOO_MANY_REQUESTS
		end
		if #request.Text > Limits.MAX_INPUT_LENGTH then
			return Messages.Feedback.INPUT_TOO_LONG
		end
		return runtime.Dispatcher:EvaluateAndRun(request.Text, player, {
			Data = request.Data,
		})
	end)

	const server: CmdrServer = table.freeze {
		Runtime = runtime,
		Registry = runtime.Registry,
		Dispatcher = runtime.Dispatcher,
	}
	started = server

	return server
end

--[[
	Returns the started server. Errors if `Start` has not been called.
]]
function Server.Get(): CmdrServer
	const server = started
	if server == nil then
		return Fail(Messages.Errors.NOT_STARTED(REALM))
	end
	return server
end

----- Return -----
return table.freeze(Server)
