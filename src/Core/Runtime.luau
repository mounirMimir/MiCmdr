--!strict
-- Wires a registry and a dispatcher together for one realm. Commands reach it as `context.Cmdr`.

----- Services -----
const RunService = game:GetService "RunService"

----- Shared -----
const Enums = require("../Enums")
const RegistryClass = require("./Registry")
const DispatcherClass = require("./Dispatcher")

----- Types -----
const Core = require("../Typedef/Core")

type Runtime = Core.Runtime
type InterfaceController = Core.InterfaceController
type EventHandler = Core.EventHandler
type ServerTransport = Core.ServerTransport
type ClientTransport = Core.ClientTransport

----- CONFIG -----
const IS_SERVER = RunService:IsServer()

----- Methods -----
const function GetInterface(self: Runtime): InterfaceController?
	return self._Interface
end

const function GetEventHandler(self: Runtime, event: string): EventHandler?
	return self._EventHandlers[event]
end

const function GetServerTransport(self: Runtime): ServerTransport?
	return self._ServerTransport
end

const function GetClientTransport(self: Runtime): ClientTransport?
	return self._ClientTransport
end

----- Class -----
const function NewRuntime(): Runtime
	const registry = RegistryClass.new()
	const dispatcher = DispatcherClass.new()

	const self: Runtime = {
		Realm = if IS_SERVER then Enums.Realm.Server else Enums.Realm.Client,
		IsServer = IS_SERVER,
		IsClient = not IS_SERVER,
		Registry = registry,
		Dispatcher = dispatcher,

		_Interface = nil,
		_EventHandlers = {},
		_ServerTransport = nil,
		_ClientTransport = nil,

		GetInterface = GetInterface,
		GetEventHandler = GetEventHandler,
		GetServerTransport = GetServerTransport,
		GetClientTransport = GetClientTransport,
	}

	registry._Runtime = self
	dispatcher._Runtime = self

	return self
end

const RuntimeClass: Core.RuntimeClass = {
	new = NewRuntime,
}

----- Return -----
return RuntimeClass
