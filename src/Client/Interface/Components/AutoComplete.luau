--!strict
-- The autocomplete menu: a header with the argument name, type and description, followed by
-- the suggestions. Typed characters are drawn over the suggestion in a highlight color.

----- Packages -----
const Vide = require("../../../../roblox_packages/Vide")

----- Shared -----
const Names = require("../../../Constants/Names")
const Syntax = require("../../../Constants/Syntax")
const Theme = require("../../../Constants/Theme")
const Text = require("../../../Core/Util/Text")
const TrackLayout = require("../TrackLayout")

----- Types -----
const ClientTypes = require("../../../Typedef/Client")

type ConsoleState = ClientTypes.ConsoleState
type Suggestion = ClientTypes.Suggestion

----- CONFIG -----
const Colors = Theme.Colors
const Layout = Theme.Layout
const Transparency = Theme.Transparency
const SPACE = Syntax.Separators.WORD
const TYPE_SEPARATOR = ": "
const FULL = 1
const NONE = 0
const FIRST_CHARACTER = 1
const PLAIN_FIND = true
const ITEM_PADDING = UDim.new(0, Layout.WINDOW_PADDING)
const TITLE_ORDER = 1
const TYPE_ORDER = 2

----- Fn Refs -----
const Create = Vide.create
const Derive = Vide.derive

----- Helpers -----
-- Calling a source of an optional value directly is ambiguous to the type checker, because
-- `nil` also fits the overload that sets it.
const function Read(source: () -> string?): string?
	return source()
end

--[[
    Splits a suggestion into two overlapping labels so the user's typed text
    and the suggested completion can be displayed with different text colors.

    For example, if Typed = "hel" and Text = "Hello World":
        typedLabel   = "hel        "
        suggestLabel = "   lo World"

    @param suggestion Suggestion
    @return string `typedLabel` The user's typed text, padded with leading spaces.
    @return string `suggestLabel` The suggested text with the typed portion replaced by spaces.
]]
const function SplitSuggestion(suggestion: Suggestion): (string, string)
	const typed = suggestion.Typed
	const text = suggestion.Text

	local start = string.find(string.lower(text), string.lower(typed), FIRST_CHARACTER, PLAIN_FIND)

	if start == nil then
		return typed, string.rep(SPACE, #typed)
	end

	const stop = start + #typed - 1

	const typedLabel = `{string.rep(SPACE, start - 1)}{typed}`
	const suggestLabel = `{string.sub(text, 1, start - 1)}{string.rep(SPACE, #typed)}{string.sub(text, stop + 1)}`

	return typedLabel, suggestLabel
end

--[[
    Calculates the required width of a suggestion item based on the longest
    text and the configured character width and padding.

    @param suggestion Suggestion
    @return `number` the calculated width of the suggestion item in pixels.
]]
const function SuggestionWidth(suggestion: Suggestion): number
	return math.max(#suggestion.Typed, #suggestion.Text) * Layout.CHARACTER_WIDTH + Layout.AUTOCOMPLETE_ITEM_PADDING
end

----- Components -----
const function Item(state: ConsoleState, index: number, suggestion: () -> Suggestion): Frame
	const function Label(color: Color3, text: () -> string): TextLabel
		return Create "TextLabel" {
			BackgroundTransparency = Transparency.INVISIBLE,
			Size = UDim2.fromScale(FULL, FULL),
			FontFace = Theme.Fonts.CODE,
			TextSize = Theme.TextSizes.CODE,
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = text,
		}
	end

	return Create "Frame" {
		LayoutOrder = index,
		Size = UDim2.new(FULL, 0, 0, Layout.AUTOCOMPLETE_ITEM_HEIGHT),
		BackgroundColor3 = Colors.AUTOCOMPLETE_BACKGROUND,
		BorderSizePixel = NONE,
		BackgroundTransparency = function(): number
			return if state.Autocomplete.Selected() == index
				then Transparency.ITEM_SELECTED
				else Transparency.ITEM_IDLE
		end,

		{
			Create("UIPadding", { PaddingLeft = ITEM_PADDING }),
			Label(Colors.TEXT_TYPED, function(): string
				const typedLabel = SplitSuggestion(suggestion())
				return typedLabel
			end),
			Label(Colors.TEXT, function(): string
				const _, suggestLabel = SplitSuggestion(suggestion())
				return suggestLabel
			end),
		},
	}
end

const function Header(state: ConsoleState, headerWidth: Vide.Source<Vector2>): Frame
	const autocomplete = state.Autocomplete

	return Create "Frame" {
		LayoutOrder = Layout.AUTOCOMPLETE_TITLE_ORDER,
		Size = UDim2.new(FULL, 0, 0, Layout.AUTOCOMPLETE_TITLE_HEIGHT),
		BackgroundColor3 = Colors.AUTOCOMPLETE_BACKGROUND,
		BackgroundTransparency = Transparency.AUTOCOMPLETE_HEADER,
		BorderSizePixel = NONE,
		Visible = function(): boolean
			return Read(autocomplete.Title) ~= nil
		end,

		{
			Create("UIPadding", { PaddingLeft = ITEM_PADDING }),
			Create "Frame" {
				BackgroundTransparency = Transparency.INVISIBLE,
				Size = UDim2.fromScale(0, FULL),
				AutomaticSize = Enum.AutomaticSize.X,
				TrackLayout("AbsoluteSize", headerWidth),

				{
					Create "UIListLayout" {
						FillDirection = Enum.FillDirection.Horizontal,
						SortOrder = Enum.SortOrder.LayoutOrder,
						VerticalAlignment = Enum.VerticalAlignment.Center,
					},
					Create "TextLabel" {
						LayoutOrder = TITLE_ORDER,
						BackgroundTransparency = Transparency.INVISIBLE,
						Size = UDim2.fromScale(0, FULL),
						AutomaticSize = Enum.AutomaticSize.X,
						FontFace = Theme.Fonts.TITLE,
						TextSize = Theme.TextSizes.TITLE,
						TextColor3 = Colors.TEXT,
						Text = function(): string
							return Read(autocomplete.Title) or ""
						end,
					},
					Create "TextLabel" {
						LayoutOrder = TYPE_ORDER,
						BackgroundTransparency = Transparency.INVISIBLE,
						Size = UDim2.fromScale(0, FULL),
						AutomaticSize = Enum.AutomaticSize.X,
						FontFace = Theme.Fonts.TYPE,
						TextSize = Theme.TextSizes.TYPE,
						TextColor3 = Colors.TEXT,
						Text = function(): string
							const typeName = Read(autocomplete.TypeName)
							return if typeName then `{TYPE_SEPARATOR}{Text.Capitalize(typeName)}` else ""
						end,
					},
				},
			},
		},
	}
end

const function Description(state: ConsoleState): Frame
	const autocomplete = state.Autocomplete

	return Create "Frame" {
		LayoutOrder = Layout.AUTOCOMPLETE_DESCRIPTION_ORDER,
		Size = UDim2.fromScale(FULL, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Colors.AUTOCOMPLETE_BACKGROUND,
		BackgroundTransparency = Transparency.AUTOCOMPLETE_HEADER,
		BorderSizePixel = NONE,
		Visible = function(): boolean
			const description = Read(autocomplete.Description)
			return description ~= nil and description ~= ""
		end,

		{
			Create("UIPadding", {
				PaddingLeft = ITEM_PADDING,
				PaddingRight = ITEM_PADDING,
				PaddingBottom = ITEM_PADDING,
			}),
			Create("UISizeConstraint", {
				MaxSize = Vector2.new(math.huge, Layout.AUTOCOMPLETE_DESCRIPTION_MAX_HEIGHT),
			}),
			Create "TextLabel" {
				BackgroundTransparency = Transparency.INVISIBLE,
				Size = UDim2.fromScale(FULL, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				FontFace = Theme.Fonts.DESCRIPTION,
				TextSize = Theme.TextSizes.DESCRIPTION,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				TextColor3 = function(): Color3
					return if autocomplete.Invalid() then Colors.TEXT_INVALID else Colors.TEXT
				end,
				Text = function(): string
					return Read(autocomplete.Description) or ""
				end,
			},
		},
	}
end

----- AutoComplete -----
return function(state: ConsoleState): ScrollingFrame
	const autocomplete = state.Autocomplete
	const contentSize = Vide.source(Vector2.zero)
	const headerWidth = Vide.source(Vector2.zero)

	const position = Derive(function(): UDim2
		const entry = state.EntryPosition()
		const x = entry.X + autocomplete.Column() * Layout.CHARACTER_WIDTH + Layout.AUTOCOMPLETE_HORIZONTAL_OFFSET
		return UDim2.fromOffset(x, entry.Y + Layout.AUTOCOMPLETE_VERTICAL_OFFSET)
	end)

	const width = Derive(function(): number
		local widest = math.max(Layout.AUTOCOMPLETE_MIN_WIDTH, headerWidth().X)
		for _, suggestion in autocomplete.Items() do
			widest = math.max(widest, SuggestionWidth(suggestion))
		end
		return widest
	end)

	const height = Derive(function(): number
		const top = position().Y.Offset
		const available = state.ScreenSize().Y - top - Layout.AUTOCOMPLETE_BOTTOM_MARGIN
		return math.max(0, math.min(contentSize().Y, available))
	end)

	return Create "ScrollingFrame" {
		Name = Names.Instances.AUTOCOMPLETE,
		Visible = autocomplete.Visible,
		Position = position,
		Size = function(): UDim2
			return UDim2.fromOffset(width(), height())
		end,
		BackgroundColor3 = Colors.AUTOCOMPLETE_BACKGROUND,
		BackgroundTransparency = Transparency.AUTOCOMPLETE,
		BorderSizePixel = NONE,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = Layout.SCROLL_BAR_THICKNESS,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Selectable = false,
		-- Keep the selected suggestion in view: the header sits above the items.
		-- Derived so manual scrolling is only overridden when the target actually moves.
		CanvasPosition = Derive(function(): Vector2
			const itemHeight = Layout.AUTOCOMPLETE_ITEM_HEIGHT
			const headerHeight = contentSize().Y - #autocomplete.Items() * itemHeight
			const selectedBottom = headerHeight + autocomplete.Selected() * itemHeight
			return Vector2.new(0, math.max(0, selectedBottom - height()))
		end),

		{
			Create "UIListLayout" {
				SortOrder = Enum.SortOrder.LayoutOrder,
				TrackLayout("AbsoluteContentSize", contentSize),
			},
			Header(state, headerWidth),
			Description(state),
			Vide.indexes(autocomplete.Items, function(suggestion: () -> Suggestion, index: number): Frame
				return Item(state, index, suggestion)
			end),
		},
	}
end
