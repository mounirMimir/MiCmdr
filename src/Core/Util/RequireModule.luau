--!strict
-- Requires a ModuleScript only known at runtime (registered folders). The result is
-- external data, so callers must validate its shape before using it.

const requireModule: (module: ModuleScript) -> any = require

return function(module: ModuleScript): any
	return requireModule(module)
end
