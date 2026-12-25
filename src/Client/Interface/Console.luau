--!strict
-- Drives the console: entry handling, autocomplete, Tab completion, history, activation
-- keys, focus and chat suppression. Rendering lives in Components; this only updates state.

----- Services -----
const ContextActionService = game:GetService "ContextActionService"
const GuiService = game:GetService "GuiService"
const Players = game:GetService "Players"
const TextChatService = game:GetService "TextChatService"
const UserInputService = game:GetService "UserInputService"

----- Packages -----
const MiCleaner = require("../../../roblox_packages/MiCleaner")
const Signal = require("../../../roblox_packages/Signal")
const Vide = require("../../../roblox_packages/Vide")

----- Shared -----
const Limits = require("../../Constants/Limits")
const Messages = require("../../Constants/Messages")
const Names = require("../../Constants/Names")
const Patterns = require("../../Constants/Patterns")
const Syntax = require("../../Constants/Syntax")
const Theme = require("../../Constants/Theme")
const Log = require("../../Core/Util/Log")
const Enums = require("../../Enums")
const Text = require("../../Core/Util/Text")
const Tokenizer = require("../../Core/Util/Tokenizer")
const CreateState = require("./State")
const Window = require("./Components/Window")
const AutoComplete = require("./Components/AutoComplete")

----- Types -----
const Core = require("../../Typedef/Core")
const ClientTypes = require("../../Typedef/Client")

type Runtime = Core.Runtime
type CommandContext = Core.CommandContext
type ArgumentContext = Core.ArgumentContext
type LineOptions = Core.LineOptions
type Console = ClientTypes.Console
type ConsoleState = ClientTypes.ConsoleState
type ClientSettings = ClientTypes.ClientSettings
type AutocompleteSession = ClientTypes.AutocompleteSession
type Suggestion = ClientTypes.Suggestion
type ShowOptions = ClientTypes.ShowOptions
type WindowCallbacks = ClientTypes.WindowCallbacks
type WindowInstances = ClientTypes.WindowInstances
type Line = ClientTypes.Line

----- CONFIG -----
const Colors = Theme.Colors
const ACTION_PRIORITY = Enum.ContextActionPriority.High.Value
const POINTER_INPUTS = table.freeze {
	Enum.UserInputType.MouseButton1,
	Enum.UserInputType.MouseButton2,
	Enum.UserInputType.Touch,
}
const SELECT_NEXT = 1
const SELECT_PREVIOUS = -1
const FIRST_ITEM = 1
const COMMAND_NAME_INDEX = 1
const NO_CREATE_TOUCH_BUTTON = false
const SPACE = Syntax.Separators.WORD
const TAB = Syntax.Separators.TAB
const LIST_SEPARATOR = Syntax.Separators.LIST
-- Placeholder word used to measure where the next argument starts.
const PLACEHOLDER_WORD = "_"

----- Helpers -----
const function IsOutside(position: Vector3, gui: GuiObject): boolean
	const topLeft = gui.AbsolutePosition
	const bottomRight = topLeft + gui.AbsoluteSize
	return position.X < topLeft.X or position.X > bottomRight.X or position.Y < topLeft.Y or position.Y > bottomRight.Y
end

const function OnKeyReleased(callback: () -> ()): (string, Enum.UserInputState, InputObject) -> Enum.ContextActionResult
	local pressed = false
	return function(_action: string, state: Enum.UserInputState, _input: InputObject): Enum.ContextActionResult
		if state == Enum.UserInputState.Begin then
			pressed = true
		elseif state == Enum.UserInputState.End and pressed then
			pressed = false
			callback()
		else
			pressed = false
		end
		return Enum.ContextActionResult.Pass
	end
end

-- Rebuilds the entry text with the last argument's in-progress segment replaced.
const function BuildCompletion(context: CommandContext, lastArgument: ArgumentContext?, replacement: string): string
	const parts = { context.Alias }

	for _, argument in context.Arguments do
		local segments = argument.RawSegments
		if argument == lastArgument then
			segments = table.clone(segments)
			segments[#segments] = replacement
		end

		const argumentText = `{argument.Prefix}{table.concat(segments, LIST_SEPARATOR)}`
		const needsQuotes = argumentText == "" or string.find(argumentText, SPACE, 1, true) ~= nil
		table.insert(parts, if needsQuotes then Text.Quote(argumentText) else argumentText)

		if argument == lastArgument then
			break
		end
	end

	return table.concat(parts, SPACE)
end

-- The column of the word being typed, which the autocomplete menu lines up with.
const function LastWordColumn(text: string): number
	const words = Tokenizer.Split(text)
	if string.match(text, Patterns.TRAILING_WHITESPACE) then
		table.insert(words, PLACEHOLDER_WORD)
	end
	table.remove(words)
	return #table.concat(words, SPACE) + 1
end

const function EmptySession(): AutocompleteSession
	return {
		Context = nil,
		Argument = nil,
		ArgumentCount = 0,
		IsLast = false,
		IsPartial = false,
	}
end

const function CaptureChatState<T>(
	restorers: { () -> () },
	configuration: T?,
	read: (T) -> boolean,
	write: (T, boolean) -> ()
)
	if configuration == nil then
		return
	end
	const wasEnabled = read(configuration)
	write(configuration, false)
	table.insert(restorers, function()
		write(configuration, wasEnabled)
	end)
end

----- Private methods -----
const function SetEntryText(self: Console, text: string)
	const entryBox = self._Instances.EntryBox
	entryBox.Text = text
	if self:IsVisible() then
		entryBox.CursorPosition = #text + 1
	end
end

const function GetEntryText(self: Console): string
	return (string.gsub(self._Instances.EntryBox.Text, TAB, ""))
end

const function SetValidity(self: Console, valid: boolean, errorText: string?)
	self._Valid = valid
	self._ErrorText = errorText
	self._State.EntryColor(if valid then Colors.TEXT else Colors.TEXT_INVALID)
end

const function HideInvalidState(self: Console)
	self._State.EntryColor(Colors.TEXT)
end

const function TraverseHistory(self: Console, delta: number)
	const history = self._Runtime.Dispatcher:GetHistory()
	local state = self._History
	if state == nil then
		state = {
			Position = #history + 1,
			InitialText = GetEntryText(self),
		}
		self._History = state
	end

	const current = assert(state)
	current.Position = math.clamp(current.Position + delta, 1, #history + 1)
	SetEntryText(self, if current.Position == #history + 1 then current.InitialText else history[current.Position])
end

const function SelectSuggestion(self: Console, delta: number)
	const autocomplete = self._State.Autocomplete
	const items = Vide.untrack(autocomplete.Items)
	if #items == 0 then
		return
	end

	local selected = Vide.untrack(autocomplete.Selected) + delta
	if selected > #items then
		selected = FIRST_ITEM
	elseif selected < FIRST_ITEM then
		selected = #items
	end
	autocomplete.Selected(selected)

	const item = items[selected]
	if item.Name then
		autocomplete.Title(item.Name)
		autocomplete.Description(item.Description)
	end
end

const function SelectVertical(self: Console, delta: number)
	if Vide.untrack(self._State.Autocomplete.Visible) and self._History == nil then
		SelectSuggestion(self, delta)
	else
		TraverseHistory(self, delta)
	end
end

const function ProcessEntry(self: Console, text: string)
	const trimmed = Text.Trim(text)
	if #trimmed == 0 then
		return
	end

	self:AddLine(`{Vide.untrack(self._State.Prompt)}{SPACE}{trimmed}`, { Color = Colors.TEXT_PROCESSING })
	self:AddLine(self._Runtime.Dispatcher:EvaluateAndRun(trimmed, Players.LocalPlayer, { IsHuman = true }))
end

const function OnFocusLost(self: Console, submitted: boolean, input: InputObject?)
	if self._HasLostFocus then
		return
	end

	const text = self._Instances.EntryBox.Text
	self._History = nil

	if input and input.KeyCode == Enum.KeyCode.Escape then
		self:Hide()
		return
	end

	if not submitted then
		return
	end

	self._HasLostFocus = true
	task.defer(function()
		if self:IsVisible() then
			self._Instances.EntryBox:CaptureFocus()
		end
	end)

	if self._Valid then
		SetEntryText(self, "")

		const ok, err = pcall(ProcessEntry, self, text)
		if not ok then
			Log.Warn(tostring(err))
			self:AddLine(Messages.Feedback.RUN_ERROR, { Color = Colors.TEXT_ERROR })
		end
	elseif self._ErrorText then
		self:AddLine(self._ErrorText, { Color = Colors.TEXT_ERROR })
	end

	self._HasLostFocus = false
end

const function OnActivationKey(self: Console)
	const settings = self._Settings
	if not settings.Enabled then
		return
	end

	if not settings.MashToEnable then
		self:Toggle()
		return
	end

	const now = os.clock()
	self._PressCount = if now - self._LastPressTime < Limits.MASH_PRESS_WINDOW_SECONDS
		then self._PressCount + 1
		else 1
	self._LastPressTime = now

	if self._PressCount >= Limits.MASH_PRESS_COUNT then
		self._PressCount = 0
		settings.MashToEnable = false
		self:Show()
	end
end

const function OnTabCompletion(self: Console)
	const autocomplete = self._State.Autocomplete
	const text = GetEntryText(self)
	const items = Vide.untrack(autocomplete.Items)
	const item = if Vide.untrack(autocomplete.Visible) then items[Vide.untrack(autocomplete.Selected)] else nil
	const session = self._Session

	if item == nil or (session.IsLast and string.match(text, Patterns.TRAILING_WHITESPACE)) then
		SetEntryText(self, text)
		return
	end

	const context = session.Context
	if context == nil then
		SetEntryText(self, `{item.Text}{SPACE}`)
		return
	end

	const completed = BuildCompletion(context, session.Argument, item.Text)
	const moveOn = session.ArgumentCount ~= #context.Definition.Arguments and not session.IsPartial
	SetEntryText(self, if moveOn then `{completed}{SPACE}` else completed)
end

const function OnPointerInput(self: Console, input: InputObject)
	const isPointer = table.find(POINTER_INPUTS, input.UserInputType) ~= nil
	if self._Settings.HideOnLostFocus and isPointer and IsOutside(input.Position, self._Instances.Frame) then
		self:Hide()
	end
end

const function OnVisibleInput(self: Console, input: InputObject, gameProcessed: boolean)
	const keyCode = input.KeyCode

	if table.find(self._Settings.ActivationKeys, keyCode) then
		if gameProcessed then
			self:Hide()
		end
	elseif keyCode == Enum.KeyCode.Backspace and input:IsModifierKeyDown(Enum.ModifierKey.Ctrl) then
		SetEntryText(self, "")
	elseif keyCode == Enum.KeyCode.Down then
		SelectVertical(self, SELECT_NEXT)
	elseif keyCode == Enum.KeyCode.Up then
		SelectVertical(self, SELECT_PREVIOUS)
	elseif input.UserInputType == Enum.UserInputType.Keyboard and keyCode ~= Enum.KeyCode.Tab then
		self._History = nil
	end
end

const function ShowAutocomplete(self: Console, items: { Suggestion }, options: ShowOptions)
	const autocomplete = self._State.Autocomplete

	self._Session = {
		Context = options.Context,
		Argument = options.Argument,
		ArgumentCount = options.ArgumentCount or 0,
		IsLast = options.IsLast == true,
		IsPartial = options.IsPartial == true,
	}

	autocomplete.Items(items)
	autocomplete.Selected(FIRST_ITEM)
	autocomplete.Column(options.Column or LastWordColumn(self._Instances.EntryBox.Text))
	autocomplete.Title(options.Title)
	autocomplete.TypeName(options.TypeName)
	autocomplete.Description(options.Description)
	autocomplete.Invalid(options.Invalid == true)
	autocomplete.Visible(#items > 0 or options.Title ~= nil)
end

const function HideAutocomplete(self: Console)
	self._Session = EmptySession()
	self._State.Autocomplete.Visible(false)
end

const function ShowArgumentAutocomplete(
	self: Console,
	context: CommandContext,
	arguments: { string },
	text: string,
	hasTrailingSpace: boolean,
	atEnd: boolean
)
	const valid, errorText = context:Validate()
	SetValidity(self, valid, Messages.Feedback.VALIDATION_ERRORS(errorText))

	const lastArgument = context:GetArgument(#arguments)
	if lastArgument == nil then
		HideAutocomplete(self)
		return
	end

	const typed = lastArgument.TextSegmentInProgress
	const items: { Suggestion } = {}
	local isPartial = false

	if lastArgument.RawSegmentsAreAutocomplete then
		for _, segment in lastArgument.RawSegments do
			table.insert(items, { Typed = segment, Text = segment })
		end
	else
		const strings, options = lastArgument:GetAutocomplete()
		isPartial = options.IsPartial == true
		for _, suggestion in strings do
			table.insert(items, { Typed = typed, Text = suggestion })
		end
	end

	local argumentValid, argumentError = true, nil
	if #typed > 0 then
		argumentValid, argumentError = lastArgument:Validate()
	end

	if not atEnd and argumentValid then
		HideInvalidState(self)
	end

	const trailingOffset = if hasTrailingSpace then -1 else 0
	ShowAutocomplete(self, items, {
		Column = if atEnd then #text - #typed + trailingOffset else nil,
		IsLast = #context.Arguments == #context.Definition.Arguments and #typed > 0,
		ArgumentCount = #arguments,
		Context = context,
		Argument = lastArgument,
		Title = `{lastArgument.Name}{if lastArgument.Required then "" else Syntax.Embedding.OPTIONAL_TYPE_SUFFIX}`,
		TypeName = lastArgument.Type.DisplayName,
		Description = if argumentValid then lastArgument.Description else argumentError,
		Invalid = not argumentValid,
		IsPartial = isPartial,
	})
end

const function ShowCommandAutocomplete(self: Console, commandText: string)
	const registry = self._Runtime.Registry
	SetValidity(self, true)

	const items: { Suggestion } = {}
	const exact = registry:GetCommand(commandText)

	if exact and not registry:IsCommandHidden(exact) then
		table.insert(items, {
			Typed = exact.Name,
			Text = exact.Name,
			Name = exact.Name,
			Description = exact.Description,
		})

		const firstSlot = exact.Arguments[Limits.FIRST_ARGUMENT]
		if firstSlot and typeof(firstSlot) ~= "function" and firstSlot.Kind == Enums.ArgumentKind.Required then
			SetValidity(self, false, Messages.Feedback.HAS_REQUIRED_ARGUMENTS)
			HideInvalidState(self)
		end
	else
		SetValidity(self, false, Messages.Feedback.INVALID_COMMAND(commandText))
	end

	const lowered = string.lower(commandText)
	for _, name in registry:GetCommandNames(true) do
		if string.sub(string.lower(name), 1, #lowered) ~= lowered then
			continue
		end
		if exact and name == exact.Name then
			continue
		end

		const definition = registry:GetCommand(name)
		if definition then
			table.insert(items, {
				Typed = commandText,
				Text = name,
				Name = definition.Name,
				Description = definition.Description,
			})
		end
	end

	const first = items[FIRST_ITEM]
	ShowAutocomplete(self, items, {
		Title = if first then first.Name else nil,
		Description = if first then first.Description else nil,
	})
end

const function OnTextChanged(self: Console, text: string)
	if string.find(text, TAB, 1, true) then
		OnTabCompletion(self)
		return
	end

	if string.find(text, Patterns.NEW_LINES) then
		SetEntryText(self, (string.gsub(text, Patterns.NEW_LINES, "")))
		return
	end

	const context = self._Runtime.Dispatcher:Evaluate(text, Players.LocalPlayer, true)
	local arguments = Tokenizer.Split(text)
	const commandText = table.remove(arguments, COMMAND_NAME_INDEX)
	const hasTrailingSpace = string.match(text, Patterns.TRAILING_WHITESPACE) ~= nil

	local atEnd = false
	if context then
		const argumentCount = #context.Definition.Arguments
		arguments = Tokenizer.MashExcessArguments(arguments, argumentCount)
		atEnd = #arguments == argumentCount
	end

	local entryComplete = commandText ~= nil and #arguments > 0
	if hasTrailingSpace and not atEnd then
		entryComplete = true
		table.insert(arguments, "")
	end

	if context and entryComplete then
		ShowArgumentAutocomplete(self, context, arguments, text, hasTrailingSpace, atEnd)
	elseif commandText and #arguments == 0 then
		ShowCommandAutocomplete(self, commandText)
	else
		SetValidity(self, false, Messages.Feedback.USE_HELP)
		HideAutocomplete(self)
	end
end

const function SetInputBound(self: Console, bound: boolean)
	ContextActionService:UnbindAction(Names.Actions.REFOCUS)
	ContextActionService:UnbindAction(Names.Actions.CLICK_OUTSIDE)
	if self._VisibleInputConnection then
		self._VisibleInputConnection:Disconnect()
		self._VisibleInputConnection = nil
	end

	if not bound then
		return
	end

	ContextActionService:BindActionAtPriority(
		Names.Actions.REFOCUS,
		OnKeyReleased(function()
			self._Instances.EntryBox:CaptureFocus()
		end),
		NO_CREATE_TOUCH_BUTTON,
		ACTION_PRIORITY,
		Enum.KeyCode.Tab
	)

	ContextActionService:BindActionAtPriority(
		Names.Actions.CLICK_OUTSIDE,
		function(_action: string, state: Enum.UserInputState, input: InputObject): Enum.ContextActionResult
			if state == Enum.UserInputState.Begin then
				OnPointerInput(self, input)
			end
			return Enum.ContextActionResult.Pass
		end,
		NO_CREATE_TOUCH_BUTTON,
		ACTION_PRIORITY,
		table.unpack(POINTER_INPUTS)
	)

	self._VisibleInputConnection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
		OnVisibleInput(self, input, gameProcessed)
	end)
end

const function SetChatEnabled(self: Console, enabled: boolean)
	const restorers = self._ChatRestorers

	if enabled then
		for _, restore in restorers do
			restore()
		end
		table.clear(restorers)
		return
	end

	CaptureChatState(
		restorers,
		TextChatService:FindFirstChildOfClass "ChatWindowConfiguration",
		function(configuration: ChatWindowConfiguration): boolean
			return configuration.Enabled
		end,
		function(configuration: ChatWindowConfiguration, value: boolean)
			configuration.Enabled = value
		end
	)

	CaptureChatState(
		restorers,
		TextChatService:FindFirstChildOfClass "ChatInputBarConfiguration",
		function(configuration: ChatInputBarConfiguration): boolean
			return configuration.Enabled
		end,
		function(configuration: ChatInputBarConfiguration, value: boolean)
			configuration.Enabled = value
		end
	)

	CaptureChatState(
		restorers,
		TextChatService:FindFirstChildOfClass "ChannelTabsConfiguration",
		function(configuration: ChannelTabsConfiguration): boolean
			return configuration.Enabled
		end,
		function(configuration: ChannelTabsConfiguration, value: boolean)
			configuration.Enabled = value
		end
	)
end

----- Methods -----
const function Show(self: Console)
	if self._Settings.Enabled then
		self:SetVisible(true)
	end
end

const function Hide(self: Console)
	self:SetVisible(false)
end

const function Toggle(self: Console)
	if self._Settings.Enabled then
		self:SetVisible(not self:IsVisible())
	end
end

const function IsVisible(self: Console): boolean
	return Vide.untrack(self._State.Visible)
end

const function SetVisible(self: Console, visible: boolean)
	if self:IsVisible() == visible then
		return
	end

	self._State.Visible(visible)
	SetChatEnabled(self, not visible)
	SetInputBound(self, visible)
	self:UpdateMouseUnlock()

	const entryBox = self._Instances.EntryBox
	if visible then
		entryBox:CaptureFocus()
		SetEntryText(self, "")
	else
		HideAutocomplete(self)
		entryBox:ReleaseFocus()
	end

	self._Toggled:Fire(visible)
end

const function AddLine(self: Console, text: string, options: LineOptions?)
	const lineText = tostring(text)
	if lineText == "" then
		return
	end

	const id = self._NextLineId
	self._NextLineId += 1

	const current: { Line } = Vide.untrack(self._State.Lines)
	const lines = table.clone(current)
	table.insert(lines, {
		Id = id,
		Text = Text.EmulateTabstops(lineText, Limits.TAB_WIDTH),
		Color = if options and options.Color then options.Color else Colors.TEXT,
		RichText = if options and options.RichText then true else false,
	})
	self._State.Lines(lines)
end

const function ClearLines(self: Console)
	self._State.Lines {}
end

const function BindActivationKeys(self: Console)
	ContextActionService:UnbindAction(Names.Actions.ACTIVATION)

	const keys = self._Settings.ActivationKeys
	if #keys == 0 then
		return
	end

	ContextActionService:BindActionAtPriority(
		Names.Actions.ACTIVATION,
		OnKeyReleased(function()
			OnActivationKey(self)
		end),
		NO_CREATE_TOUCH_BUTTON,
		ACTION_PRIORITY,
		table.unpack(keys)
	)
end

const function UpdatePrompt(self: Console)
	const placeName = self._Settings.PlaceName
	const suffix = if placeName ~= "" then `@{placeName}` else ""
	self._State.Prompt(`{Players.LocalPlayer.Name}{suffix}$`)
end

const function UpdateMouseUnlock(self: Console)
	self._State.MouseUnlocked(self:IsVisible() and self._Settings.ActivationUnlocksMouse)
end

const function Destroy(self: Console)
	SetInputBound(self, false)
	SetChatEnabled(self, true)
	ContextActionService:UnbindAction(Names.Actions.ACTIVATION)
	self._Lifetime:Destroy()
end

----- Class -----
const function NewConsole(runtime: Runtime, settings: ClientSettings, toggled: Signal.Signal<boolean>): Console
	const state = CreateState()
	const lifetime = MiCleaner.new()

	-- Callbacks route into `self`, which exists once the window has been built.
	local console: Console? = nil
	const function WithConsole(callback: (Console) -> ())
		if console then
			callback(console)
		end
	end

	const callbacks: WindowCallbacks = {
		OnTextChanged = function(text: string)
			WithConsole(function(self)
				OnTextChanged(self, text)
			end)
		end,
		OnFocusLost = function(submitted: boolean, input: InputObject?)
			WithConsole(function(self)
				OnFocusLost(self, submitted, input)
			end)
		end,
		OnBackdropInput = function(input: InputObject)
			WithConsole(function(self)
				OnPointerInput(self, input)
			end)
		end,
	}

	const destroyInterface, instances = Vide.root(function(): WindowInstances
		return Window(state, callbacks, { AutoComplete(state) })
	end)
	lifetime:Add(destroyInterface)

	const self: Console = {
		_Lifetime = lifetime,
		_Runtime = runtime,
		_Settings = settings,
		_Toggled = toggled,
		_State = state,
		_Instances = instances,
		_Session = EmptySession(),
		_NextLineId = 1,
		_Valid = true,
		_ErrorText = nil,
		_History = nil,
		_HasLostFocus = false,
		_PressCount = 0,
		_LastPressTime = 0,
		_ChatRestorers = {},
		_VisibleInputConnection = nil,

		Show = Show,
		Hide = Hide,
		Toggle = Toggle,
		IsVisible = IsVisible,
		SetVisible = SetVisible,
		AddLine = AddLine,
		ClearLines = ClearLines,
		BindActivationKeys = BindActivationKeys,
		UpdatePrompt = UpdatePrompt,
		UpdateMouseUnlock = UpdateMouseUnlock,
		Destroy = Destroy,
	}
	console = self

	lifetime:Connect(GuiService.MenuOpened, function()
		self:Hide()
	end)

	instances.Gui.Parent = Players.LocalPlayer:WaitForChild(Names.Instances.PLAYER_GUI)
	self:UpdatePrompt()
	self:BindActivationKeys()

	return self
end

const ConsoleClass: ClientTypes.ConsoleClass = {
	new = NewConsole,
}

----- Return -----
return ConsoleClass
