--!strict
-- Server halves of the built-in commands. Requiring a module attaches its `Command.OnServer`
-- handler, so this is only ever required on the server (by Registry:RegisterDefaultCommands).

----- Admin -----
require("@self/Admin/Announce")
require("@self/Admin/Ban")
require("@self/Admin/GotoPlace")
require("@self/Admin/Kick")
require("@self/Admin/Kill")
require("@self/Admin/Respawn")
require("@self/Admin/Teleport")
require("@self/Admin/Unban")

----- Debug -----
require("@self/Debug/Fetch")
require("@self/Debug/GetPlayerPlaceInstance")
require("@self/Debug/Position")
require("@self/Debug/Uptime")

----- Utility -----
require("@self/Utility/Var")
require("@self/Utility/VarSet")

return nil
