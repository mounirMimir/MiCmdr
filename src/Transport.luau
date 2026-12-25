--!strict
-- The default transport: MiRemoteFn for command invocation and one RemoteEvent for events.

----- Services -----
const ReplicatedStorage = game:GetService "ReplicatedStorage"

----- Packages -----
const MiRemoteFn = require("../roblox_packages/MiRemoteFn")

----- Shared -----
const Limits = require("./Constants/Limits")
const Messages = require("./Constants/Messages")
const Names = require("./Constants/Names")
const Log = require("./Core/Util/Log")

----- Types -----
const Core = require("./Typedef/Core")
const TransportTypes = require("./Typedef/Transport")

type Transport = Core.Transport
type InvokeRequest = Core.InvokeRequest
type ServerInvokeHandler = Core.ServerInvokeHandler
type ClientEventHandler = Core.ClientEventHandler
type RemoteServer = TransportTypes.RemoteServer
type RemoteClient = TransportTypes.RemoteClient

----- CONFIG -----
const Instances = Names.Instances

----- Server methods -----
const function ServerSetInvokeHandler(self: RemoteServer, handler: ServerInvokeHandler)
	self._Handler = handler
end

const function ServerFireClient(self: RemoteServer, player: Player, event: string, ...: any)
	self._Event:FireClient(player, event, ...)
end

const function ServerFireAllClients(self: RemoteServer, event: string, ...: any)
	self._Event:FireAllClients(event, ...)
end

const function ServerDestroy(self: RemoteServer)
	self._RemoteFn:Destroy()
	self._Folder:Destroy()
end

----- Server class -----
const function NewRemoteServer(): RemoteServer
	const folder = Instance.new "Folder"
	folder.Name = Instances.REMOTES

	const event = Instance.new "RemoteEvent"
	event.Name = Instances.EVENT_REMOTE
	event.Parent = folder

	folder.Parent = ReplicatedStorage

	const self: RemoteServer = {
		_Folder = folder,
		_Event = event,
		_RemoteFn = MiRemoteFn.Server.new(Instances.INVOKE_REMOTE),
		_Handler = nil,

		SetInvokeHandler = ServerSetInvokeHandler,
		FireClient = ServerFireClient,
		FireAllClients = ServerFireAllClients,
		Destroy = ServerDestroy,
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

----- Client methods -----
const function ClientInvokeServer(self: RemoteClient, request: InvokeRequest): (boolean, string)
	const success, response = self._RemoteFn:Invoke(Limits.INVOKE_TIMEOUT_SECONDS, request.Text, request.Data)
	return success, tostring(response)
end

const function ClientSetEventHandler(self: RemoteClient, handler: ClientEventHandler)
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
end

const function ClientDestroy(self: RemoteClient)
	if self._Connection then
		self._Connection:Disconnect()
		self._Connection = nil
	end
	self._RemoteFn:Destroy()
end

----- Client class -----
const function NewRemoteClient(): RemoteClient
	const folder = ReplicatedStorage:WaitForChild(Instances.REMOTES)
	const event = folder:WaitForChild(Instances.EVENT_REMOTE)

	assert(event:IsA "RemoteEvent", Log.Expected("RemoteEvent", event))

	return {
		_Event = event,
		_RemoteFn = MiRemoteFn.Client.new(Instances.INVOKE_REMOTE),
		_Handler = nil,
		_Connection = nil,

		InvokeServer = ClientInvokeServer,
		SetEventHandler = ClientSetEventHandler,
		Destroy = ClientDestroy,
	}
end

----- Return -----
const RemoteTransport: Transport = table.freeze {
	CreateServer = NewRemoteServer,
	CreateClient = NewRemoteClient,
}

return RemoteTransport
