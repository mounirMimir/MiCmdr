--!strict
-- Wires a registry and a dispatcher together for one realm. Commands reach it as `context.Cmdr`.

----- Services -----
const RunService = game:GetService("RunService")

----- Typedef -----
const Core = require("../Typedef/Core")
const RegistryModule = require("./Registry")
const DispatcherModule = require("./Dispatcher")

type Runtime = Core.Runtime
type InterfaceController = Core.InterfaceController
type EventHandler = Core.EventHandler
type ServerTransport = Core.ServerTransport
type ClientTransport = Core.ClientTransport
type RegistryInternal = RegistryModule.RegistryInternal
type DispatcherInternal = DispatcherModule.DispatcherInternal

type PrivateAttributes = {
	_RegistryInternal: RegistryInternal,
	_DispatcherInternal: DispatcherInternal,
	_Interface: InterfaceController?,
	_EventHandlers: { [string]: EventHandler },
	_ServerTransport: ServerTransport?,
	_ClientTransport: ClientTransport?,
}

type PrivateMethods<self> = {
	read __SetInterface: (self: self, interface: InterfaceController) -> (),
	read __SetEventHandler: (self: self, event: string, handler: EventHandler) -> (),
	read __SetServerTransport: (self: self, transport: ServerTransport) -> (),
	read __SetClientTransport: (self: self, transport: ClientTransport) -> (),
}

export type RuntimeInternal = Runtime & PrivateAttributes & PrivateMethods<any>

type RuntimeClass = {
	read new: () -> RuntimeInternal,
}

----- Dependencies -----
const Enums = require("../Enums")

----- Constants -----
const IS_SERVER = RunService:IsServer()

----- Class -----
const PublicMethods: Core.RuntimePublicMethods<RuntimeInternal> = {
	GetInterface = function(self)
		return self._Interface
	end,

	GetEventHandler = function(self, event)
		return self._EventHandlers[event]
	end,

	GetServerTransport = function(self)
		return self._ServerTransport
	end,

	GetClientTransport = function(self)
		return self._ClientTransport
	end,
}

const PrivateMethods: PrivateMethods<RuntimeInternal> = {
	__SetInterface = function(self, interface)
		self._Interface = interface
	end,

	__SetEventHandler = function(self, event, handler)
		self._EventHandlers[event] = handler
	end,

	__SetServerTransport = function(self, transport)
		self._ServerTransport = transport
	end,

	__SetClientTransport = function(self, transport)
		self._ClientTransport = transport
	end,
}

const RuntimeClass: RuntimeClass = {
	new = function()
		const registry = RegistryModule.new()
		const dispatcher = DispatcherModule.new()

		const self: RuntimeInternal = {
			Realm = if IS_SERVER then Enums.Realm.Server else Enums.Realm.Client,
			IsServer = IS_SERVER,
			IsClient = not IS_SERVER,
			Registry = registry,
			Dispatcher = dispatcher,

			_RegistryInternal = registry,
			_DispatcherInternal = dispatcher,
			_Interface = nil,
			_EventHandlers = {},
			_ServerTransport = nil,
			_ClientTransport = nil,

			GetInterface = PublicMethods.GetInterface,
			GetEventHandler = PublicMethods.GetEventHandler,
			GetServerTransport = PublicMethods.GetServerTransport,
			GetClientTransport = PublicMethods.GetClientTransport,

			__SetInterface = PrivateMethods.__SetInterface,
			__SetEventHandler = PrivateMethods.__SetEventHandler,
			__SetServerTransport = PrivateMethods.__SetServerTransport,
			__SetClientTransport = PrivateMethods.__SetClientTransport,
		}

		registry:__AttachRuntime(self)
		dispatcher:__AttachRuntime(self)

		return self
	end,
}

----- Return -----
return RuntimeClass
