--!strict
----- Typedef -----
const Core = require("./Typedef/Core")
type AnyCommand = Core.AnyCommand

const require = require -- dont even ask me bro

----- List -----
-- Every ModuleScript under this module (Help, Admin/*, Debug/*, Utility/*, ...)
-- that exports a `Command` gets registered automatically.
const modules = script:QueryDescendants "ModuleScript"

-- QueryDescendants order isn't guaranteed, so sort for a stable, predictable list
table.sort(modules, function(a: ModuleScript, b: ModuleScript)
	return a:GetFullName() < b:GetFullName()
end)

const List: { AnyCommand } = {}
for _, moduleScript in modules do
	const exports = require(moduleScript)
	if typeof(exports) == "table" and exports.Command ~= nil then
		table.insert(List, exports.Command)
	end
end
table.freeze(List)

const ByName: { [string]: AnyCommand } = {}
for _, command in List do
	ByName[command.Definition.Name] = command
end
table.freeze(ByName)

--- Every built-in command definition. Registered through Registry:RegisterDefaultCommands.
return table.freeze {
	List = List,
	ByName = ByName,
}
