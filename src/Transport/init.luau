--!strict
-- Transports carry command requests to the server and events back to clients.
-- Pass your own `Transport` to `Server.Start` and `Client.Start` to use ByteNet, Zap, etc.

----- Return -----
return table.freeze({
	Remote = require("@self/Remote"),
})
