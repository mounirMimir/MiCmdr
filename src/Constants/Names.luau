--!strict
----- Instances -----
const Instances = table.freeze {
	MANIFEST = "MiCmdrManifest" :: "MiCmdrManifest",
	MANIFEST_DEFAULT_COMMANDS = "DefaultCommands" :: "DefaultCommands",
	MANIFEST_COMMANDS = "Commands" :: "Commands",
	MANIFEST_TYPES = "Types" :: "Types",
	MANIFEST_HOOKS = "Hooks" :: "Hooks",

	REMOTES = "MiCmdrRemotes" :: "MiCmdrRemotes",
	EVENT_REMOTE = "Event" :: "Event",
	INVOKE_REMOTE = "MiCmdrInvoke" :: "MiCmdrInvoke",

	SCREEN_GUI = "MiCmdr" :: "MiCmdr",
	WINDOW = "Window" :: "Window",
	LINE = "Line" :: "Line",
	ENTRY = "Entry" :: "Entry",
	AUTOCOMPLETE = "Autocomplete" :: "Autocomplete",
	EDIT_GUI = "MiCmdrEditBox" :: "MiCmdrEditBox",
	PLAYER_GUI = "PlayerGui" :: "PlayerGui",
	TEXT_CHANNELS = "TextChannels" :: "TextChannels",
	SYSTEM_CHANNEL = "RBXSystem" :: "RBXSystem",
	HUMANOID_ROOT_PART = "HumanoidRootPart" :: "HumanoidRootPart",
}

----- Network Events -----
const Events = table.freeze {
	ADD_LINE = "AddLine" :: "AddLine",
	MESSAGE = "Message" :: "Message",
	RUN_BEFORE_COMMAND_REGISTER_HOOKS = "RunBeforeCommandRegisterHooks" :: "RunBeforeCommandRegisterHooks",
}

----- Stores -----
const Stores = table.freeze {
	BINDS = "MiCmdr_Binds" :: "MiCmdr_Binds",
	VARS_USED = "MiCmdr_VarsUsed" :: "MiCmdr_VarsUsed",
}

----- Context Actions -----
const Actions = table.freeze {
	ACTIVATION = "MiCmdrActivation" :: "MiCmdrActivation",
	REFOCUS = "MiCmdrRefocus" :: "MiCmdrRefocus",
	CLICK_OUTSIDE = "MiCmdrClickOutside" :: "MiCmdrClickOutside",
	BIND_PREFIX = "MiCmdr/bind_" :: "MiCmdr/bind_",
}

----- Persistence -----
-- Defaults for the `var` data store. Each one can be overridden with `ServerOptions.DataStore`.
-- To read values saved by Cmdr, pass the data store name "_package/eryn.io/Cmdr".
const Persistence = table.freeze {
	HISTORY_SETTING = "CMDR_COMMAND_HISTORY" :: "CMDR_COMMAND_HISTORY",
	DATA_STORE = "MiCmdr" :: "MiCmdr",
	DATA_STORE_PROBE_KEY = "test_key" :: "test_key",
	VAR_NAMESPACE_PREFIX = "var_" :: "var_",
	VAR_GLOBAL_NAMESPACE = "global" :: "global",
}

--[[
	Every identifier string MiCmdr hands to Roblox (instance names, action names,
	store keys, network event names, data store keys) lives here.
]]
return table.freeze {
	PACKAGE = "MiCmdr" :: "MiCmdr",
	LOG_PREFIX_SERVER = "[Server:MiCmdr]" :: "[Server:MiCmdr]",
	LOG_PREFIX_CLIENT = "[Client:MiCmdr]" :: "[Client:MiCmdr]",
	ENUM_SCOPE = "MiCmdr" :: "MiCmdr",
	-- Keep in step with `pesde.toml`, which the game can't read.
	VERSION = "0.1.0-alpha.1",

	Instances = Instances,
	Events = Events,
	Stores = Stores,
	Actions = Actions,
	Persistence = Persistence,
}
