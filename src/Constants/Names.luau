--!strict
--- Instances ---
const Instances = table.freeze({
	MANIFEST = "MiCmdrManifest",
	MANIFEST_DEFAULT_COMMANDS = "DefaultCommands",
	MANIFEST_COMMANDS = "Commands",
	MANIFEST_TYPES = "Types",
	MANIFEST_HOOKS = "Hooks",

	REMOTES = "MiCmdrRemotes",
	EVENT_REMOTE = "Event",
	INVOKE_REMOTE = "MiCmdrInvoke",

	SCREEN_GUI = "MiCmdr",
	WINDOW = "Window",
	LINE = "Line",
	ENTRY = "Entry",
	AUTOCOMPLETE = "Autocomplete",
	EDIT_GUI = "MiCmdrEditBox",
	PLAYER_GUI = "PlayerGui",
	TEXT_CHANNELS = "TextChannels",
	SYSTEM_CHANNEL = "RBXSystem",
	HUMANOID_ROOT_PART = "HumanoidRootPart",
})

--- Network Events ---
const Events = table.freeze({
	ADD_LINE = "AddLine",
	MESSAGE = "Message",
	RUN_BEFORE_COMMAND_REGISTER_HOOKS = "RunBeforeCommandRegisterHooks",
})

--- Stores ---
const Stores = table.freeze({
	BINDS = "MiCmdr_Binds",
	VARS_USED = "MiCmdr_VarsUsed",
})

--- Context Actions ---
const Actions = table.freeze({
	ACTIVATION = "MiCmdrActivation",
	REFOCUS = "MiCmdrRefocus",
	CLICK_OUTSIDE = "MiCmdrClickOutside",
	BIND_PREFIX = "MiCmdr/bind_",
})

--- Persistence ---
-- Defaults for the `var` data store. Each one can be overridden with `ServerOptions.DataStore`.
-- To read values saved by Cmdr, pass the data store name "_package/eryn.io/Cmdr".
const Persistence = table.freeze({
	HISTORY_SETTING = "CMDR_COMMAND_HISTORY",
	DATA_STORE = "MiCmdr",
	DATA_STORE_PROBE_KEY = "test_key",
	VAR_NAMESPACE_PREFIX = "var_",
	VAR_GLOBAL_NAMESPACE = "global",
})

--[[
	Every identifier string MiCmdr hands to Roblox (instance names, action names,
	store keys, network event names, data store keys) lives here.
]]
return table.freeze({
	PACKAGE = "MiCmdr",
	LOG_PREFIX = "[MiCmdr]",
	ENUM_SCOPE = "MiCmdr",
	VERSION = "1.0.0",

	Instances = Instances,
	Events = Events,
	Stores = Stores,
	Actions = Actions,
	Persistence = Persistence,
})
