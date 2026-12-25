--!strict
const require = require
const modules = script:QueryDescendants "ModuleScript"

table.sort(modules, function(a: ModuleScript, b: ModuleScript)
	return a:GetFullName() < b:GetFullName()
end)

for _, moduleScript in modules do
	require(moduleScript)
end

--[[
    Server halves of the built-in commands. Requiring a module attaches its `Command.OnServer`
    handler, so this is only ever required on the server (by Registry:RegisterDefaultCommands).
]]
return nil
