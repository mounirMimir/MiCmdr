--!strict
--[[
    Configuration values for `limits`.

    ### Errors
    - `CALLER_ERROR_LEVEL`: Error level 3, pointing to the code that called the API.
    - `FUNCTION_ERROR_LEVEL`: Error level 2, pointing to the API function.

    ### Input
    - `MAX_INPUT_LENGTH`: Maximum allowed length of user input (10000).
    - `FIRST_ARGUMENT`: Index of the first function argument (1).

    ### Network
    - `INVOKE_TIMEOUT_SECONDS`: Maximum time a command invocation can take before timing out (60 seconds).
    - `REQUEST_BURST`: Number of commands one player can send the server at once.
    - `REQUESTS_PER_SECOND`: How fast a player's request allowance refills.
    - `REQUEST_RETRY_SECONDS`: How long the client waits before resending a command the server refused as too many.
    - `MAX_REQUEST_RETRIES`: How often the client resends such a command before giving up.

    ### Hooks
    - `DEFAULT_HOOK_PRIORITY`: Default priority assigned to hooks when none is specified.

    ### Activation
    - `MASH_PRESS_COUNT`: Number of consecutive activation key presses required to enable the console when `MashToEnable` is true.
    - `MASH_PRESS_WINDOW_SECONDS`: Maximum time allowed between consecutive activation key presses when `MashToEnable` is true.

    ### Text
    - `TAB_WIDTH`: Number of spaces represented by a tab.
    - `HEX_RADIX`: Radix used for hexadecimal conversions.
    - `UNICODE_ESCAPE_FORMAT`: Format string used to represent Unicode escape sequences.
    - `QUOTED_FORMAT`: Format string used to produce quoted strings.

    ### Built-in command limits
    - `MAX_LIST_SEGMENTS`: Maximum number of values typed in a list argument.
    - `MAX_DURATION_LENGTH`: Maximum length of a duration's text. Matching its pattern gets much slower with length.
    - `MAX_BAN_TARGETS`: Maximum number of targets that can be banned in a single operation.
    - `MAX_BAN_PUBLIC_REASON_LENGTH`: Maximum allowed length of a public ban reason.
    - `MAX_BAN_PRIVATE_REASON_LENGTH`: Maximum allowed length of a private ban reason.
    - `PERMANENT_BAN_DURATION`: Duration value representing a permanent ban.
    - `MIN_BAN_DURATION`: Minimum allowed duration for a temporary ban.
    - `SEAT_RELEASE_TIMEOUT_SECONDS`: Time allowed before a seat is automatically released.
    - `RAYCAST_DISTANCE`: Maximum distance used for raycasting.
    - `BYTE_MIN`: Minimum representable byte value.
    - `BYTE_MAX`: Maximum representable byte value.
    - `DIGIT_MIN`: Minimum decimal digit value.
    - `DIGIT_MAX`: Maximum decimal digit value.
    - `COLOR_COMPONENTS`: Number of components in a color value.
    - `VECTOR2_COMPONENTS`: Number of components in a Vector2 value.
    - `VECTOR3_COMPONENTS`: Number of components in a Vector3 value.

    ### Time
    - `SECONDS_PER_MINUTE`: Number of seconds in a minute.
    - `SECONDS_PER_HOUR`: Number of seconds in an hour.
    - `SECONDS_PER_DAY`: Number of seconds in a day.
    - `SECONDS_PER_WEEK`: Number of seconds in a week.
    - `SECONDS_PER_MONTH`: Average number of seconds in a month.
    - `SECONDS_PER_YEAR`: Average number of seconds in a year.
    - `MINUTES_PER_HOUR`: Number of minutes in an hour.
    - `HOURS_PER_DAY`: Number of hours in a day.
]]
return table.freeze {
	-- Errors
	CALLER_ERROR_LEVEL = 3,
	FUNCTION_ERROR_LEVEL = 2,

	-- Input
	MAX_INPUT_LENGTH = 10000,
	FIRST_ARGUMENT = 1,

	-- Network
	INVOKE_TIMEOUT_SECONDS = 60,
	REQUEST_BURST = 30,
	REQUESTS_PER_SECOND = 10,
	REQUEST_RETRY_SECONDS = 0.25,
	MAX_REQUEST_RETRIES = 20,

	-- Hooks
	DEFAULT_HOOK_PRIORITY = 0,

	-- Activation
	MASH_PRESS_COUNT = 5,
	MASH_PRESS_WINDOW_SECONDS = 1,

	-- Text
	TAB_WIDTH = 8,
	HEX_RADIX = 16,
	UNICODE_ESCAPE_FORMAT = "\\u%04x",
	QUOTED_FORMAT = "%q",

	-- Built-in command limits
	MAX_LIST_SEGMENTS = 100,
	MAX_DURATION_LENGTH = 100,
	MAX_BAN_TARGETS = 50,
	MAX_BAN_PUBLIC_REASON_LENGTH = 400,
	MAX_BAN_PRIVATE_REASON_LENGTH = 1000,
	PERMANENT_BAN_DURATION = -1,
	MIN_BAN_DURATION = 1,
	SEAT_RELEASE_TIMEOUT_SECONDS = 1,
	RAYCAST_DISTANCE = 1000,
	BYTE_MIN = 0,
	BYTE_MAX = 255,
	DIGIT_MIN = 0,
	DIGIT_MAX = 9,
	COLOR_COMPONENTS = 3,
	VECTOR2_COMPONENTS = 2,
	VECTOR3_COMPONENTS = 3,

	-- Time
	SECONDS_PER_MINUTE = 60,
	SECONDS_PER_HOUR = 3600,
	SECONDS_PER_DAY = 86400,
	SECONDS_PER_WEEK = 604800,
	SECONDS_PER_MONTH = 2629744,
	SECONDS_PER_YEAR = 31556926,
	MINUTES_PER_HOUR = 60,
	HOURS_PER_DAY = 24,
}
