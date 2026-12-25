--!strict
----- Colors -----
const Colors = table.freeze {
	TEXT = Color3.fromRGB(255, 255, 255),
	TEXT_INVALID = Color3.fromRGB(255, 73, 73),
	TEXT_PROCESSING = Color3.fromRGB(255, 223, 93),
	TEXT_ERROR = Color3.fromRGB(255, 153, 153),
	TEXT_WARNING = Color3.fromRGB(255, 228, 26),
	TEXT_MUTED = Color3.fromRGB(158, 158, 158),
	TEXT_TYPED = Color3.fromRGB(131, 222, 255),
	TEXT_PROMPT = Color3.fromRGB(255, 223, 93),
	TEXT_EDITOR = Color3.fromRGB(241, 241, 241),

	WINDOW_BACKGROUND = Color3.fromRGB(17, 17, 17),
	AUTOCOMPLETE_BACKGROUND = Color3.fromRGB(59, 59, 59),

	HELP_COMMAND = Color3.fromRGB(230, 126, 34),
	HELP_TEXT = Color3.fromRGB(230, 230, 230),
	BIND_OUTPUT = Color3.fromRGB(244, 92, 66),
	ANNOUNCEMENT_RICH_TEXT = "rgb(249, 217, 56)",
}

----- Transparency -----
const Transparency = table.freeze {
	INVISIBLE = 1,
	WINDOW = 0.4,
	AUTOCOMPLETE = 0.5,
	AUTOCOMPLETE_HEADER = 0.2,
	ITEM_SELECTED = 0.5,
	ITEM_IDLE = 1,
	EDITOR = 0.05,
}

----- Fonts -----
const Fonts = table.freeze {
	CODE = Font.fromEnum(Enum.Font.Code),
	TITLE = Font.fromEnum(Enum.Font.SourceSansBold),
	TYPE = Font.fromEnum(Enum.Font.SourceSans),
	DESCRIPTION = Font.fromEnum(Enum.Font.SourceSansLight),
}

----- Text Sizes -----
const TextSizes = table.freeze {
	CODE = 14,
	TITLE = 20,
	TYPE = 15,
	DESCRIPTION = 16,
	EDITOR = 18,
}

----- Layout -----
const Layout = table.freeze {
	DISPLAY_ORDER = 1000,
	WINDOW_POSITION = UDim2.new(0.025, 0, 0, 25),
	WINDOW_WIDTH_SCALE = 0.95,
	WINDOW_MAX_HEIGHT = 300,
	WINDOW_PADDING = 10,
	SCROLL_BAR_THICKNESS = 6,

	LINE_HEIGHT = 20,
	ENTRY_GAP = 7,
	ENTRY_LAYOUT_ORDER = 999999999,

	AUTOCOMPLETE_MIN_WIDTH = 200,
	AUTOCOMPLETE_ITEM_HEIGHT = 30,
	AUTOCOMPLETE_TITLE_HEIGHT = 40,
	AUTOCOMPLETE_DESCRIPTION_MAX_HEIGHT = 500,
	AUTOCOMPLETE_ITEM_PADDING = 20,
	AUTOCOMPLETE_VERTICAL_OFFSET = 30,
	AUTOCOMPLETE_HORIZONTAL_OFFSET = -10,
	AUTOCOMPLETE_BOTTOM_MARGIN = 10,
	AUTOCOMPLETE_TITLE_ORDER = -2,
	AUTOCOMPLETE_DESCRIPTION_ORDER = -1,
	-- Monospace glyph width used to place the menu under the word being typed.
	CHARACTER_WIDTH = 7,

	EDITOR_POSITION = UDim2.fromScale(0.5, 0.5),
	EDITOR_SIZE = UDim2.fromScale(0.5, 0.4),
	EDITOR_ANCHOR = Vector2.new(0.5, 0.5),
	EDITOR_BORDER = 20,
}

--- Visual constants for the console and for colored command output.
return table.freeze {
	Colors = Colors,
	Transparency = Transparency,
	Fonts = Fonts,
	TextSizes = TextSizes,
	Layout = Layout,
}
