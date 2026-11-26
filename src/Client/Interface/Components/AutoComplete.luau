--!strict
-- The autocomplete menu: a header with the argument name, type and description, followed by
-- the suggestions. Typed characters are drawn over the suggestion in a highlight color.

----- Typedef -----
const ClientTypes = require("../../../Typedef/Client")

type ConsoleState = ClientTypes.ConsoleState
type Suggestion = ClientTypes.Suggestion

----- Dependencies -----
const Fusion = require("../../../../roblox_packages/Fusion")
const Names = require("../../../Constants/Names")
const Syntax = require("../../../Constants/Syntax")
const Theme = require("../../../Constants/Theme")
const Text = require("../../../Core/Util/Text")

type Scope = Fusion.Scope<typeof(Fusion)>
type Use = Fusion.Use

----- Constants -----
const Children = Fusion.Children
const Out = Fusion.Out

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

----- Functions -----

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
const function Item(scope: Scope, state: ConsoleState, index: number, suggestion: Suggestion): Instance
	const typedLabel, suggestLabel = SplitSuggestion(suggestion)

	const function Label(text: string, color: Color3): Instance
		return scope:New("TextLabel")({
			BackgroundTransparency = Transparency.INVISIBLE,
			Size = UDim2.fromScale(FULL, FULL),
			FontFace = Theme.Fonts.CODE,
			TextSize = Theme.TextSizes.CODE,
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = text,
		})
	end

	return scope:New("Frame")({
		LayoutOrder = index,
		Size = UDim2.new(FULL, 0, 0, Layout.AUTOCOMPLETE_ITEM_HEIGHT),
		BackgroundColor3 = Colors.AUTOCOMPLETE_BACKGROUND,
		BorderSizePixel = NONE,
		BackgroundTransparency = scope:Computed(function(use: Use): number
			return if use(state.Autocomplete.Selected) == index
				then Transparency.ITEM_SELECTED
				else Transparency.ITEM_IDLE
		end),

		[Children] = {
			scope:New("UIPadding")({ PaddingLeft = ITEM_PADDING }),
			Label(typedLabel, Colors.TEXT_TYPED),
			Label(suggestLabel, Colors.TEXT),
		},
	})
end

const function Header(scope: Scope, state: ConsoleState, headerWidth: Fusion.Value<Vector2>): Instance
	const autocomplete = state.Autocomplete

	return scope:New("Frame")({
		LayoutOrder = Layout.AUTOCOMPLETE_TITLE_ORDER,
		Size = UDim2.new(FULL, 0, 0, Layout.AUTOCOMPLETE_TITLE_HEIGHT),
		BackgroundColor3 = Colors.AUTOCOMPLETE_BACKGROUND,
		BackgroundTransparency = Transparency.AUTOCOMPLETE_HEADER,
		BorderSizePixel = NONE,
		Visible = scope:Computed(function(use: Use): boolean
			return use(autocomplete.Title) ~= nil
		end),

		[Children] = {
			scope:New("UIPadding")({ PaddingLeft = ITEM_PADDING }),
			scope:New("Frame")({
				BackgroundTransparency = Transparency.INVISIBLE,
				Size = UDim2.fromScale(0, FULL),
				AutomaticSize = Enum.AutomaticSize.X,
				[Out("AbsoluteSize")] = headerWidth,

				[Children] = {
					scope:New("UIListLayout")({
						FillDirection = Enum.FillDirection.Horizontal,
						SortOrder = Enum.SortOrder.LayoutOrder,
						VerticalAlignment = Enum.VerticalAlignment.Center,
					}),
					scope:New("TextLabel")({
						LayoutOrder = TITLE_ORDER,
						BackgroundTransparency = Transparency.INVISIBLE,
						Size = UDim2.fromScale(0, FULL),
						AutomaticSize = Enum.AutomaticSize.X,
						FontFace = Theme.Fonts.TITLE,
						TextSize = Theme.TextSizes.TITLE,
						TextColor3 = Colors.TEXT,
						Text = scope:Computed(function(use: Use): string
							return use(autocomplete.Title) or ""
						end),
					}),
					scope:New("TextLabel")({
						LayoutOrder = TYPE_ORDER,
						BackgroundTransparency = Transparency.INVISIBLE,
						Size = UDim2.fromScale(0, FULL),
						AutomaticSize = Enum.AutomaticSize.X,
						FontFace = Theme.Fonts.TYPE,
						TextSize = Theme.TextSizes.TYPE,
						TextColor3 = Colors.TEXT,
						Text = scope:Computed(function(use: Use): string
							const typeName = use(autocomplete.TypeName)
							return if typeName then `{TYPE_SEPARATOR}{Text.Capitalize(typeName)}` else ""
						end),
					}),
				},
			}),
		},
	})
end

const function Description(scope: Scope, state: ConsoleState): Instance
	const autocomplete = state.Autocomplete

	return scope:New("Frame")({
		LayoutOrder = Layout.AUTOCOMPLETE_DESCRIPTION_ORDER,
		Size = UDim2.fromScale(FULL, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Colors.AUTOCOMPLETE_BACKGROUND,
		BackgroundTransparency = Transparency.AUTOCOMPLETE_HEADER,
		BorderSizePixel = NONE,
		Visible = scope:Computed(function(use: Use): boolean
			const description = use(autocomplete.Description)
			return description ~= nil and description ~= ""
		end),

		[Children] = {
			scope:New("UIPadding")({
				PaddingLeft = ITEM_PADDING,
				PaddingRight = ITEM_PADDING,
				PaddingBottom = ITEM_PADDING,
			}),
			scope:New("UISizeConstraint")({
				MaxSize = Vector2.new(math.huge, Layout.AUTOCOMPLETE_DESCRIPTION_MAX_HEIGHT),
			}),
			scope:New("TextLabel")({
				BackgroundTransparency = Transparency.INVISIBLE,
				Size = UDim2.fromScale(FULL, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				FontFace = Theme.Fonts.DESCRIPTION,
				TextSize = Theme.TextSizes.DESCRIPTION,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				TextColor3 = scope:Computed(function(use: Use): Color3
					return if use(autocomplete.Invalid) then Colors.TEXT_INVALID else Colors.TEXT
				end),
				Text = scope:Computed(function(use: Use): string
					return use(autocomplete.Description) or ""
				end),
			}),
		},
	})
end

----- AutoComplete -----
return function(scope: Scope, state: ConsoleState): Instance
	const autocomplete = state.Autocomplete
	const contentSize = scope:Value(Vector2.zero)
	const headerWidth = scope:Value(Vector2.zero)

	const position = scope:Computed(function(use: Use): UDim2
		const entry = use(state.EntryPosition)
		const x = entry.X + use(autocomplete.Column) * Layout.CHARACTER_WIDTH + Layout.AUTOCOMPLETE_HORIZONTAL_OFFSET
		return UDim2.fromOffset(x, entry.Y + Layout.AUTOCOMPLETE_VERTICAL_OFFSET)
	end)

	const width = scope:Computed(function(use: Use): number
		local widest = math.max(Layout.AUTOCOMPLETE_MIN_WIDTH, use(headerWidth).X)
		for _, suggestion in use(autocomplete.Items) do
			widest = math.max(widest, SuggestionWidth(suggestion))
		end
		return widest
	end)

	const height = scope:Computed(function(use: Use): number
		const top = use(position).Y.Offset
		const available = use(state.ScreenSize).Y - top - Layout.AUTOCOMPLETE_BOTTOM_MARGIN
		return math.max(0, math.min(use(contentSize).Y, available))
	end)

	return scope:New("ScrollingFrame")({
		Name = Names.Instances.AUTOCOMPLETE,
		Visible = autocomplete.Visible,
		Position = position,
		Size = scope:Computed(function(use: Use): UDim2
			return UDim2.fromOffset(use(width), use(height))
		end),
		BackgroundColor3 = Colors.AUTOCOMPLETE_BACKGROUND,
		BackgroundTransparency = Transparency.AUTOCOMPLETE,
		BorderSizePixel = NONE,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = Layout.SCROLL_BAR_THICKNESS,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Selectable = false,
		-- Keep the selected suggestion in view: the header sits above the items.
		CanvasPosition = scope:Computed(function(use: Use): Vector2
			const itemHeight = Layout.AUTOCOMPLETE_ITEM_HEIGHT
			const headerHeight = use(contentSize).Y - #use(autocomplete.Items) * itemHeight
			const selectedBottom = headerHeight + use(autocomplete.Selected) * itemHeight
			return Vector2.new(0, math.max(0, selectedBottom - use(height)))
		end),

		[Children] = {
			scope:New("UIListLayout")({
				SortOrder = Enum.SortOrder.LayoutOrder,
				[Out("AbsoluteContentSize")] = contentSize,
			}),
			Header(scope, state, headerWidth),
			Description(scope, state),
			scope:ForPairs(
				autocomplete.Items,
				function(_use: Use, itemScope: Scope, index: number, suggestion: Suggestion): (number, Instance)
					return index, Item(itemScope, state, index, suggestion)
				end
			),
		},
	})
end
