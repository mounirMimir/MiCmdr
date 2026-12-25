--!strict
----- Admin -----
const Admin = table.freeze {
	NO_REASON = "No reason provided",
	KICKED = function(count: number): string
		return `Kicked {count} players.`
	end,
	KILLED = function(count: number): string
		return `Killed {count} players.`
	end,
	RESPAWNED = function(count: number): string
		return `Respawned {count} players.`
	end,
	BANNED = function(count: number): string
		return `Banned {count} players.`
	end,
	UNBANNED = function(count: number): string
		return `Unbanned {count} players.`
	end,
	BAN_FAILED = function(reason: string): string
		return `BanAsync failed: {reason}`
	end,
	UNBAN_FAILED = function(reason: string): string
		return `UnbanAsync failed: {reason}`
	end,
	FILTER_FAILED = function(reason: string): string
		return `Failed to filter text: {reason}`
	end,
	ANNOUNCED = "Created announcement.",
	ANNOUNCEMENT = function(color: string, text: string): string
		return `<font color="{color}">[Announcement] {text}</font>`
	end,
	TELEPORT_STARTING = "Commencing teleport...",
	TELEPORTED = "Teleported.",
	TELEPORT_FAILED = function(reason: string): string
		return `Teleport failed: {reason}`
	end,
	TELEPORTED_ALL = function(count: number): string
		return `Teleported {count} players.`
	end,
	TELEPORTED_SOME = function(count: number, total: number): string
		return `Teleported {count} of {total} players.`
	end,
}

----- Debug -----
const Debug = table.freeze {
	BLINKED = "Blinked!",
	THRU = "Thru the wall!",
	THRU_NO_WALL = "Blinked (No wall found)!",
	FETCH_FAILED = function(reason: string): string
		return `Failed to fetch URL: {reason}`
	end,
	UPTIME = function(days: number, hours: number, minutes: number, seconds: number): string
		return `{days}d {hours}h {minutes}m {seconds}s`
	end,
	VERSION = function(version: string): string
		return `MiCmdr Version {version}`
	end,
	NO_CHARACTER = "Target player has no character.",

	-- get-player-place-instance
	FORMAT_BOTH = "PlaceIdJobId",
	FORMAT_PLACE_ID = "PlaceId",
	FORMAT_JOB_ID = "JobId",
	EMPTY_PLACE_ID = "0",
	EMPTY_JOB_ID = "-",
}

----- Utility -----
const Utility = table.freeze {
	BOUND = "Bound command to input.",
	UNBOUND = "Unbound command from input.",
	NOT_BOUND = "That input wasn't bound.",
	CHAT_BIND_OUTPUT = function(playerName: string, command: string, result: string): string
		return `{playerName} $ {command} : {result}`
	end,
	EDIT_HINT = "Right-click on the text area to exit.",
	EDIT_PLACEHOLDER = "Right click to exit",
	DEFAULT_EDIT_DELIMITER = ",",
	EMPTY_LIST_LENGTH = "0",
	INIT_PRINT_OUTPUT_KEY = "INIT_PRINT_OUTPUT",
	VAR_COMMAND = "var",
	DATE_FORMAT = "%x",
	TIME_FORMAT = "%X",
	TIMESTAMP = function(date: string, time: string): string
		return `{date} {time}`
	end,
}

----- Help -----
const Help = table.freeze {
	COMMAND = function(name: string): string
		return `Command: {name}`
	end,
	ALIASES = function(aliases: string): string
		return `Aliases: {aliases}`
	end,
	DESCRIPTION = function(description: string): string
		return `Description: {description}`
	end,
	GROUP = function(group: string): string
		return `Group: {group}`
	end,
	ARGUMENT = function(
		index: number,
		name: string,
		optionalMarker: string,
		typeName: string,
		description: string
	): string
		return `#{index} {name}{optionalMarker}: {typeName} - {description}`
	end,
	DYNAMIC_ARGUMENT = function(index: number): string
		return `#{index} Unknown (dynamic argument)`
	end,
	GROUP_HEADER = function(group: string, underline: string): string
		return `\n{group}\n{underline}`
	end,
	LISTING = function(name: string, description: string): string
		return if description == "" then name else `{name} - {description}`
	end,
	OPTIONAL_MARKER = "?",
	UNDERLINE = "-",
	LIST_SEPARATOR = ", ",
	ARGUMENT_SHORTHANDS = [[
Argument Shorthands
.   Me/Self
*   All/Everyone
**  Others
?   Random
?N  List of N random values
]],
	TIPS = [[
Tips
• Use the Tab key to autocomplete commands and suggestions
• Easily select and copy command output
]],
}

--- Output and fixed values of the built-in commands.
return table.freeze {
	Admin = Admin,
	Debug = Debug,
	Utility = Utility,
	Help = Help,
}
