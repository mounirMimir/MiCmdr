--!strict
-- Every built-in command definition. Registered through Registry:RegisterDefaultCommands.

----- Typedef -----
const Core = require("./Typedef/Core")
type AnyCommand = Core.AnyCommand

----- List -----
const List: { AnyCommand } = table.freeze({
	(require("@self/Help").Command),
	-- Admin
	(require("@self/Admin/Announce").Command),
	(require("@self/Admin/Ban").Command),
	(require("@self/Admin/GotoPlace").Command),
	(require("@self/Admin/Kick").Command),
	(require("@self/Admin/Kill").Command),
	(require("@self/Admin/Respawn").Command),
	(require("@self/Admin/Teleport").Command),
	(require("@self/Admin/Unban").Command),
	-- Debug
	(require("@self/Debug/Blink").Command),
	(require("@self/Debug/Fetch").Command),
	(require("@self/Debug/GetPlayerPlaceInstance").Command),
	(require("@self/Debug/Position").Command),
	(require("@self/Debug/Thru").Command),
	(require("@self/Debug/Uptime").Command),
	(require("@self/Debug/Version").Command),
	-- Utility
	(require("@self/Utility/Alias").Command),
	(require("@self/Utility/Bind").Command),
	(require("@self/Utility/Clear").Command),
	(require("@self/Utility/ConvertTimestamp").Command),
	(require("@self/Utility/Echo").Command),
	(require("@self/Utility/Edit").Command),
	(require("@self/Utility/Exit").Command),
	(require("@self/Utility/History").Command),
	(require("@self/Utility/Hover").Command),
	(require("@self/Utility/JsonArrayDecode").Command),
	(require("@self/Utility/JsonArrayEncode").Command),
	(require("@self/Utility/Len").Command),
	(require("@self/Utility/Math").Command),
	(require("@self/Utility/Pick").Command),
	(require("@self/Utility/Rand").Command),
	(require("@self/Utility/Replace").Command),
	(require("@self/Utility/Resolve").Command),
	(require("@self/Utility/Run").Command),
	(require("@self/Utility/RunIf").Command),
	(require("@self/Utility/RunLines").Command),
	(require("@self/Utility/Unbind").Command),
	(require("@self/Utility/Var").Command),
	(require("@self/Utility/VarSet").Command),
})

----- Lookup -----
-- Used by clients to resolve the default command names the server published.
const ByName: { [string]: AnyCommand } = {}
for _, command in List do
	ByName[command.Definition.Name] = command
end
table.freeze(ByName)

----- Return -----
return table.freeze({
	List = List,
	ByName = ByName,
})
