--!strict
-- The console window: output lines, the prompt and the entry box, plus the input layers
-- (backdrop for click-outside and the modal button that unlocks the mouse).

----- Packages -----
const Vide = require("../../../../roblox_packages/Vide")

----- Shared -----
const Names = require("../../../Constants/Names")
const Theme = require("../../../Constants/Theme")
const TrackLayout = require("../TrackLayout")

----- Types -----
const ClientTypes = require("../../../Typedef/Client")

type ConsoleState = ClientTypes.ConsoleState
type WindowCallbacks = ClientTypes.WindowCallbacks
type WindowInstances = ClientTypes.WindowInstances
type Line = ClientTypes.Line

----- CONFIG -----
const Colors = Theme.Colors
const Layout = Theme.Layout
const Transparency = Theme.Transparency
const PADDING = UDim.new(0, Layout.WINDOW_PADDING)
const FULL = 1
const NONE = 0
const BACKDROP_Z_INDEX = 0
-- Padding is applied above and below the content.
const VERTICAL_PADDING_SIDES = 2

----- Fn Refs -----
const Create = Vide.create

----- Components -----
const function OutputLine(line: Line): TextBox
	return Create "TextBox" {
		Name = Names.Instances.LINE,
		LayoutOrder = line.Id,
		BackgroundTransparency = Transparency.INVISIBLE,
		Size = UDim2.new(FULL, 0, 0, Layout.LINE_HEIGHT),
		AutomaticSize = Enum.AutomaticSize.Y,
		FontFace = Theme.Fonts.CODE,
		TextSize = Theme.TextSizes.CODE,
		TextColor3 = line.Color,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		TextEditable = false,
		ClearTextOnFocus = false,
		RichText = line.RichText,
		Text = line.Text,
	}
end

const function Entry(state: ConsoleState, callbacks: WindowCallbacks): (Frame, TextBox)
	const entryBox = Create "TextBox" {
		Name = Names.Instances.ENTRY,
		LayoutOrder = Layout.ENTRY_LAYOUT_ORDER,
		BackgroundTransparency = Transparency.INVISIBLE,
		Size = UDim2.new(FULL, 0, 0, Layout.LINE_HEIGHT),
		FontFace = Theme.Fonts.CODE,
		TextSize = Theme.TextSizes.CODE,
		TextColor3 = state.EntryColor,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		Selectable = false,
		Text = "",

		FocusLost = callbacks.OnFocusLost,
		TrackLayout("AbsolutePosition", state.EntryPosition),
	}

	-- Read the Text property directly so typing never round-trips through state.
	entryBox:GetPropertyChangedSignal("Text"):Connect(function()
		callbacks.OnTextChanged(entryBox.Text)
	end)

	const row = Create "Frame" {
		LayoutOrder = Layout.ENTRY_LAYOUT_ORDER,
		BackgroundTransparency = Transparency.INVISIBLE,
		Size = UDim2.new(FULL, 0, 0, Layout.LINE_HEIGHT),

		{
			Create "UIListLayout" {
				FillDirection = Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, Layout.ENTRY_GAP),
			},
			Create "TextLabel" {
				BackgroundTransparency = Transparency.INVISIBLE,
				Size = UDim2.fromOffset(0, Layout.LINE_HEIGHT),
				AutomaticSize = Enum.AutomaticSize.X,
				FontFace = Theme.Fonts.CODE,
				TextSize = Theme.TextSizes.CODE,
				TextColor3 = Colors.TEXT_PROMPT,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = state.Prompt,
			},
			entryBox,
		},
	}

	return row, entryBox
end

----- Window -----
return function(state: ConsoleState, callbacks: WindowCallbacks, children: { Instance }): WindowInstances
	const contentSize = Vide.source(Vector2.zero)
	const entryRow, entryBox = Entry(state, callbacks)

	const frame = Create "ScrollingFrame" {
		Name = Names.Instances.WINDOW,
		Visible = state.Visible,
		Position = Layout.WINDOW_POSITION,
		Size = function(): UDim2
			const height = contentSize().Y + Layout.WINDOW_PADDING * VERTICAL_PADDING_SIDES
			return UDim2.new(Layout.WINDOW_WIDTH_SCALE, 0, 0, math.min(height, Layout.WINDOW_MAX_HEIGHT))
		end,
		-- Keep the newest output in view whenever content grows.
		CanvasPosition = function(): Vector2
			return Vector2.new(0, contentSize().Y)
		end,
		BackgroundColor3 = Colors.WINDOW_BACKGROUND,
		BackgroundTransparency = Transparency.WINDOW,
		BorderSizePixel = NONE,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = Layout.SCROLL_BAR_THICKNESS,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Selectable = false,

		{
			Create "UIListLayout" {
				SortOrder = Enum.SortOrder.LayoutOrder,
				TrackLayout("AbsoluteContentSize", contentSize),
			},
			Create("UIPadding", {
				PaddingTop = PADDING,
				PaddingBottom = PADDING,
				PaddingLeft = PADDING,
				PaddingRight = PADDING,
			}),
			Vide.values(state.Lines, OutputLine),
			entryRow,
		},
	}

	const gui = Create "ScreenGui" {
		Name = Names.Instances.SCREEN_GUI,
		DisplayOrder = Layout.DISPLAY_ORDER,
		ResetOnSpawn = false,
		AutoLocalize = false,
		TrackLayout("AbsoluteSize", state.ScreenSize),

		{
			Create "Frame" {
				Active = false,
				BackgroundTransparency = Transparency.INVISIBLE,
				Size = UDim2.fromScale(FULL, FULL),
				ZIndex = BACKDROP_Z_INDEX,
				Visible = state.Visible,
				InputBegan = callbacks.OnBackdropInput,
			},
			Create "TextButton" {
				Active = false,
				BackgroundTransparency = Transparency.INVISIBLE,
				Modal = true,
				Selectable = false,
				Size = UDim2.fromOffset(0, 0),
				Text = "",
				Visible = state.MouseUnlocked,
			},
			frame,
			children,
		},
	}
	-- Vide only unparents on cleanup, so destroy the tree explicitly.
	Vide.cleanup(gui)

	return {
		Gui = gui,
		Frame = frame,
		EntryBox = entryBox,
	}
end
