--!strict
-- Every error and warning MiCmdr raises goes through here, so they all start with the realm's
-- prefix: `[Server:MiCmdr]` or `[Client:MiCmdr]`.

----- Services -----
const RunService = game:GetService "RunService"

----- Shared -----
const Messages = require("../../Constants/Messages")
const Names = require("../../Constants/Names")

----- CONFIG -----
const PREFIX = if RunService:IsServer() then Names.LOG_PREFIX_SERVER else Names.LOG_PREFIX_CLIENT
-- Blames the code that called the function calling `Fail`, the usual case for API checks.
const DEFAULT_LEVEL = 2

----- Log -----
const Log = {}

--[[
	Throws `message` with the realm prefix. `level` counts like `error`'s, from the line that
	calls `Fail`, and defaults to the caller of the function that failed.
]]
function Log.Fail(message: string, level: number?): never
	const target = level or DEFAULT_LEVEL
	-- One frame more than asked, so the count skips `Fail` itself.
	error(`{PREFIX} {message}`, if target == 0 then 0 else target + 1)
end

-- Warns with the realm prefix.
function Log.Warn(message: string)
	warn(`{PREFIX} {message}`)
end

--[[
	`message` with the realm prefix, for `assert`. Use `assert` rather than `Fail` when the
	check has to narrow a type: Luau only narrows after the built-in `assert`.
]]
function Log.Format(message: string): string
	return `{PREFIX} {message}`
end

--[[
	The `assert` message for a value of the wrong class or type, e.g.
	`assert(box:IsA("TextBox"), Log.Expected("TextBox", box))`. Built on every call, so keep it
	out of hot paths and use a precomputed `Log.Format` message there.
]]
function Log.Expected(expected: string, value: unknown): string
	const got = if typeof(value) == "Instance" then value.ClassName else typeof(value)
	return Log.Format(Messages.Errors.EXPECTED_TYPE(expected, got))
end

----- Return -----
return table.freeze(Log)
