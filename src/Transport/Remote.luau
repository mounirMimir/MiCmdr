--!strict
-- The default transport: MiRemoteFn for command invocation and one RemoteEvent for events.

----- Services -----
const ReplicatedStorage = game:GetService("ReplicatedStorage")

----- Dependencies -----
const MiRemoteFn = require("../../roblox_packages/MiRemoteFn")
const Limits = require("../Constants/Limits")
const Messages = require("../Constants/Messages")
const Names = require("../Constants/Names")

----- Typedef -----
const Core = require("../Typedef/Core")

type Transport = Core.Transport
type ServerTransport = Core.ServerTransport
type ClientTransport = Core.ClientTransport
type ServerInvokeHandler = Core.ServerInvokeHandler
type ClientEventHandler = Core.ClientEventHandler

type ServerTransportInternal = ServerTransport & {
	_Folder: Folder,
	_Event: RemoteEvent,
	_RemoteFn: MiRemoteFn.ServerRemoteFn,
	_Handler: ServerInvokeHandler?,
}

type ClientTransportInternal = ClientTransport & {
	_Event: RemoteEvent,
	_RemoteFn: MiRemoteFn.ClientRemoteFn,
	_Handler: ClientEventHandler?,
	_Connection: RBXScriptConnection?,
}

----- Constants -----
const Instances = Names.Instances

----- Server -----
const ServerMethods: {
	read SetInvokeHandler: (self: ServerTransportInternal, handler: ServerInvokeHandler) -> (),
	read FireClient: (self: ServerTransportInternal, player: Player, event: string, ...any) -> (),
	read FireAllClients: (self: ServerTransportInternal, event: string, ...any) -> (),
	read Destroy: (self: ServerTransportInternal) -> (),
} =
	{
		SetInvokeHandler = function(self, handler)
			self._Handler = handler
		end,

		FireClient = function(self, player, event, ...)
			self._Event:FireClient(player, event, ...)
		end,

		FireAllClients = function(self, event, ...)
			self._Event:FireAllClients(event, ...)
		end,

		Destroy = function(self)
			self._RemoteFn:Destroy()
			self._Folder:Destroy()
		end,
	}

const function CreateServer(): ServerTransport
	const folder = Instance.new("Folder")
	folder.Name = Instances.REMOTES

	const event = Instance.new("RemoteEvent")
	event.Name = Instances.EVENT_REMOTE
	event.Parent = folder

	folder.Parent = ReplicatedStorage

	const self: ServerTransportInternal = {
		_Folder = folder,
		_Event = event,
		_RemoteFn = MiRemoteFn.Server.new(Instances.INVOKE_REMOTE),
		_Handler = nil,

		SetInvokeHandler = ServerMethods.SetInvokeHandler,
		FireClient = ServerMethods.FireClient,
		FireAllClients = ServerMethods.FireAllClients,
		Destroy = ServerMethods.Destroy,
	}

	-- Everything arriving here comes from a client, so validate it before use.
	self._RemoteFn.Event = function(player: Player, text: any, data: any): string
		const handler = self._Handler
		if handler == nil or typeof(text) ~= "string" then
			return Messages.Feedback.EMPTY_COMMAND
		end
		return handler(player, {
			Text = text,
			Data = data,
		})
	end

	return self
end

----- Client -----
const ClientMethods: {
	read InvokeServer: (self: ClientTransportInternal, request: Core.InvokeRequest) -> (boolean, string),
	read SetEventHandler: (self: ClientTransportInternal, handler: ClientEventHandler) -> (),
	read Destroy: (self: ClientTransportInternal) -> (),
} =
	{
		InvokeServer = function(self, request)
			const success, response = self._RemoteFn:Invoke(Limits.INVOKE_TIMEOUT_SECONDS, request.Text, request.Data)
			return success, tostring(response)
		end,

		SetEventHandler = function(self, handler)
			self._Handler = handler
			if self._Connection then
				return
			end

			self._Connection = self._Event.OnClientEvent:Connect(function(event: any, ...: any)
				const current = self._Handler
				if current and typeof(event) == "string" then
					current(event, ...)
				end
			end)
		end,

		Destroy = function(self)
			if self._Connection then
				self._Connection:Disconnect()
				self._Connection = nil
			end
			self._RemoteFn:Destroy()
		end,
	}

const function CreateClient(): ClientTransport
	const folder = ReplicatedStorage:WaitForChild(Instances.REMOTES)

	const self: ClientTransportInternal = {
		_Event = folder:WaitForChild(Instances.EVENT_REMOTE) :: RemoteEvent,
		_RemoteFn = MiRemoteFn.Client.new(Instances.INVOKE_REMOTE),
		_Handler = nil,
		_Connection = nil,

		InvokeServer = ClientMethods.InvokeServer,
		SetEventHandler = ClientMethods.SetEventHandler,
		Destroy = ClientMethods.Destroy,
	}

	return self
end

----- Return -----
const RemoteTransport: Transport = table.freeze({
	CreateServer = CreateServer,
	CreateClient = CreateClient,
})

return RemoteTransport
