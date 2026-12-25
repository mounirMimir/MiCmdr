--!strict
----- Names -----
const DEFAULT_ADMIN = "DefaultAdmin"
const DEFAULT_DEBUG = "DefaultDebug"
const DEFAULT_UTIL = "DefaultUtil"
const HELP = "Help"
const USER_ALIAS = "UserAlias"
const NONE = "No Group"

--[[
    Built-in command group names. Groups are open strings, so your own commands can use any name.

    ### Fields
    - `HOOK_EXEMPT`: Groups allowed to run on the client without a BeforeRun hook outside Studio.
      Server handlers always need a hook.
    - `DEFAULT_DEBUG`: .
	- `DEFAULT_UTIL`: .
	- `HELP`: .
	- `USER_ALIAS`: .
	- `NONE`: .
]]
return table.freeze {
	DEFAULT_ADMIN = DEFAULT_ADMIN,
	DEFAULT_DEBUG = DEFAULT_DEBUG,
	DEFAULT_UTIL = DEFAULT_UTIL,
	HELP = HELP,
	USER_ALIAS = USER_ALIAS,
	NONE = NONE,

	HOOK_EXEMPT = table.freeze { DEFAULT_UTIL, USER_ALIAS },
}
