--!strict
-- The objects behind the default transport. See `ServerTransport` and `ClientTransport` in Core for
-- what every transport must provide.

----- Packages -----
const MiRemoteFn = require("../../roblox_packages/MiRemoteFn")

----- Shared -----
const Core = require("./Core")

----- Types -----
export type RemoteServer = {
	--> private
	_Folder: Folder,
	_Event: RemoteEvent,
	_RemoteFn: MiRemoteFn.ServerRemoteFn,
	_Handler: Core.ServerInvokeHandler?,

	--> methods
	read SetInvokeHandler: (self: RemoteServer, handler: Core.ServerInvokeHandler) -> (),
	read FireClient: (self: RemoteServer, player: Player, event: string, ...any) -> (),
	read FireAllClients: (self: RemoteServer, event: string, ...any) -> (),
	read Destroy: (self: RemoteServer) -> (),
}

export type RemoteClient = {
	--> private
	_Event: RemoteEvent,
	_RemoteFn: MiRemoteFn.ClientRemoteFn,
	_Handler: Core.ClientEventHandler?,
	_Connection: RBXScriptConnection?,

	--> methods
	read InvokeServer: (self: RemoteClient, request: Core.InvokeRequest) -> (boolean, string),
	read SetEventHandler: (self: RemoteClient, handler: Core.ClientEventHandler) -> (),
	read Destroy: (self: RemoteClient) -> (),
}

return {}
