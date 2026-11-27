--!strict

const requireModule: (module: ModuleScript) -> any = require

--[[
	Requires a ModuleScript that is only known at runtime (the modules inside folders passed
	to `Registry:Register*In`). The result is typed `any` because it is the developer's data,
	so callers must check its shape (for example with `typeof` or `IsTypeDefinition`) before
	using it, and report failures with `Messages.Errors.INVALID_MODULE_RETURN`.

	Requiring runs the module's top-level code once and caches the result. Errors raised
	while the module loads are not caught here.

	@param module The ModuleScript to require.
	@return Whatever the module returned.
]]
return function(module: ModuleScript): any
	return requireModule(module)
end
