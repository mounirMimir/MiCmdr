--!strict
-- Drives the console: entry handling, autocomplete, Tab completion, history, activation
-- keys, focus and chat suppression. Rendering lives in Components; this only updates state.

----- Services -----
const ContextActionService = game:GetService("ContextActionService")
const GuiService = game:GetService("GuiService")
const Players = game:GetService("Players")
const TextChatService = game:GetService("TextChatService")
const UserInputService = game:GetService("UserInputService")

----- Typedef -----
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
type WindowInstances = ClientTypes.WindowInstances
type Line = ClientTypes.Line

type HistoryState = {
	Position: number,
	InitialText: string,
}

----- Dependencies -----
const Fusion = require("../../../roblox_packages/Fusion")
const Scythe = require("../../../roblox_packages/Scythe")
const Signal = require("../../../roblox_packages/Signal")
const Limits = require("../../Constants/Limits")
const Messages = require("../../Constants/Messages")
const Names = require("../../Constants/Names")
const Patterns = require("../../Constants/Patterns")
const Syntax = require("../../Constants/Syntax")
const Theme = require("../../Constants/Theme")
const Enums = require("../../Enums")
const Text = require("../../Core/Util/Text")
const Tokenizer = require("../../Core/Util/Tokenizer")
const CreateState = require("./State")
const Window = require("./Components/Window")
const AutoComplete = require("./Components/AutoComplete")

type Scope = Fusion.Scope<typeof(Fusion)>

type PrivateAttributes = {
	_FusionScope: Scope,
	-- Owns every non-Fusion resource of the console (connections, the Fusion scope itself).
	_Lifetime: Scythe.Scope,
	_Runtime: Runtime,
	_Settings: ClientSettings,
	_Toggled: Signal.Signal<boolean>,
	_State: ConsoleState,
	_Instances: WindowInstances,
	_Session: AutocompleteSession,
	_NextLineId: number,
	_Valid: boolean,
	_ErrorText: string?,
	_History: HistoryState?,
	_HasLostFocus: boolean,
	_PressCount: number,
	_LastPressTime: number,
	_ChatRestorers: { () -> () },
	_VisibleInputConnection: RBXScriptConnection?,
}

type PrivateMethods<self = any> = {
	read __SetEntryText: (self: self, text: string) -> (),
	read __GetEntryText: (self: self) -> string,
	read __SetValidity: (self: self, valid: boolean, errorText: string?) -> (),
	read __HideInvalidState: (self: self) -> (),
	read __TraverseHistory: (self: self, delta: number) -> (),
	read __SelectVertical: (self: self, delta: number) -> (),
	read __ProcessEntry: (self: self, text: string) -> (),
	read __OnFocusLost: (self: self, submitted: boolean, input: InputObject?) -> (),
	read __OnActivationKey: (self: self) -> (),
	read __OnTabCompletion: (self: self) -> (),
	read __OnPointerInput: (self: self, input: InputObject) -> (),
	read __OnVisibleInput: (self: self, input: InputObject, gameProcessed: boolean) -> (),
	read __OnTextChanged: (self: self, text: string) -> (),
	read __SetInputBound: (self: self, bound: boolean) -> (),
	read __SetChatEnabled: (self: self, enabled: boolean) -> (),
	read __ShowArgumentAutocomplete: (
		self: self,
		context: CommandContext,
		arguments: { string },
		text: string,
		hasTrailingSpace: boolean,
		atEnd: boolean
	) -> (),
	read __ShowCommandAutocomplete: (self: self, commandText: string) -> (),
	read __ShowAutocomplete: (self: self, items: { Suggestion }, options: ShowOptions) -> (),
	read __HideAutocomplete: (self: self) -> (),
	read __SelectSuggestion: (self: self, delta: number) -> (),
}

type ConsoleInternal = Console & PrivateAttributes & PrivateMethods

type ConsoleClass = {
	read new: (runtime: Runtime, settings: ClientSettings, toggled: Signal.Signal<boolean>) -> Console,
}

----- Constants -----
const Colors = Theme.Colors
const ACTION_PRIORITY = Enum.ContextActionPriority.High.Value
const POINTER_INPUTS = table.freeze({
	Enum.UserInputType.MouseButton1,
	Enum.UserInputType.MouseButton2,
	Enum.UserInputType.Touch,
})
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

----- Functions -----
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

----- Class -----
const PrivateMethods: PrivateMethods<ConsoleInternal> = {
	__SetEntryText = function(self, text)
		const entryBox = self._Instances.EntryBox
		entryBox.Text = text
		if self:IsVisible() then
			entryBox.CursorPosition = #text + 1
		end
	end,

	__GetEntryText = function(self)
		return (string.gsub(self._Instances.EntryBox.Text, TAB, ""))
	end,

	__SetValidity = function(self, valid, errorText)
		self._Valid = valid
		self._ErrorText = errorText
		self._State.EntryColor:set(if valid then Colors.TEXT else Colors.TEXT_INVALID)
	end,

	__HideInvalidState = function(self)
		self._State.EntryColor:set(Colors.TEXT)
	end,

	__TraverseHistory = function(self, delta)
		const history = self._Runtime.Dispatcher:GetHistory()
		local state = self._History
		if state == nil then
			state = {
				Position = #history + 1,
				InitialText = self:__GetEntryText(),
			}
			self._History = state
		end

		const current = state :: HistoryState
		current.Position = math.clamp(current.Position + delta, 1, #history + 1)
		self:__SetEntryText(if current.Position == #history + 1 then current.InitialText else history[current.Position])
	end,

	__SelectVertical = function(self, delta)
		if Fusion.peek(self._State.Autocomplete.Visible) and self._History == nil then
			self:__SelectSuggestion(delta)
		else
			self:__TraverseHistory(delta)
		end
	end,

	__ProcessEntry = function(self, text)
		const trimmed = Text.Trim(text)
		if #trimmed == 0 then
			return
		end

		self:AddLine(`{Fusion.peek(self._State.Prompt)}{SPACE}{trimmed}`, { Color = Colors.TEXT_PROCESSING })
		self:AddLine(self._Runtime.Dispatcher:EvaluateAndRun(trimmed, Players.LocalPlayer, { IsHuman = true }))
	end,

	__OnFocusLost = function(self, submitted, input)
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
			self:__SetEntryText("")
			self:__ProcessEntry(text)
		elseif self._ErrorText then
			self:AddLine(self._ErrorText, { Color = Colors.TEXT_ERROR })
		end

		self._HasLostFocus = false
	end,

	__OnActivationKey = function(self)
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
	end,

	__OnTabCompletion = function(self)
		const autocomplete = self._State.Autocomplete
		const text = self:__GetEntryText()
		const items = Fusion.peek(autocomplete.Items)
		const item = if Fusion.peek(autocomplete.Visible) then items[Fusion.peek(autocomplete.Selected)] else nil
		const session = self._Session

		if item == nil or (session.IsLast and string.match(text, Patterns.TRAILING_WHITESPACE)) then
			self:__SetEntryText(text)
			return
		end

		const context = session.Context
		if context == nil then
			self:__SetEntryText(`{item.Text}{SPACE}`)
			return
		end

		const completed = BuildCompletion(context, session.Argument, item.Text)
		const moveOn = session.ArgumentCount ~= #context.Definition.Arguments and not session.IsPartial
		self:__SetEntryText(if moveOn then `{completed}{SPACE}` else completed)
	end,

	__OnPointerInput = function(self, input)
		const isPointer = table.find(POINTER_INPUTS, input.UserInputType) ~= nil
		if self._Settings.HideOnLostFocus and isPointer and IsOutside(input.Position, self._Instances.Frame) then
			self:Hide()
		end
	end,

	__OnVisibleInput = function(self, input, gameProcessed)
		const keyCode = input.KeyCode

		if table.find(self._Settings.ActivationKeys, keyCode) then
			if gameProcessed then
				self:Hide()
			end
		elseif keyCode == Enum.KeyCode.Backspace and input:IsModifierKeyDown(Enum.ModifierKey.Ctrl) then
			self:__SetEntryText("")
		elseif keyCode == Enum.KeyCode.Down then
			self:__SelectVertical(SELECT_NEXT)
		elseif keyCode == Enum.KeyCode.Up then
			self:__SelectVertical(SELECT_PREVIOUS)
		elseif input.UserInputType == Enum.UserInputType.Keyboard and keyCode ~= Enum.KeyCode.Tab then
			self._History = nil
		end
	end,

	__OnTextChanged = function(self, text)
		if string.find(text, TAB, 1, true) then
			self:__OnTabCompletion()
			return
		end

		if string.find(text, Patterns.NEW_LINES) then
			self:__SetEntryText((string.gsub(text, Patterns.NEW_LINES, "")))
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
			self:__ShowArgumentAutocomplete(context, arguments, text, hasTrailingSpace, atEnd)
		elseif commandText and #arguments == 0 then
			self:__ShowCommandAutocomplete(commandText)
		else
			self:__SetValidity(false, Messages.Feedback.USE_HELP)
			self:__HideAutocomplete()
		end
	end,

	__SetInputBound = function(self, bound)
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
					self:__OnPointerInput(input)
				end
				return Enum.ContextActionResult.Pass
			end,
			NO_CREATE_TOUCH_BUTTON,
			ACTION_PRIORITY,
			table.unpack(POINTER_INPUTS)
		)

		self._VisibleInputConnection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
			self:__OnVisibleInput(input, gameProcessed)
		end)
	end,

	__SetChatEnabled = function(self, enabled)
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
			TextChatService:FindFirstChildOfClass("ChatWindowConfiguration"),
			function(configuration: ChatWindowConfiguration): boolean
				return configuration.Enabled
			end,
			function(configuration: ChatWindowConfiguration, value: boolean)
				configuration.Enabled = value
			end
		)

		CaptureChatState(
			restorers,
			TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration"),
			function(configuration: ChatInputBarConfiguration): boolean
				return configuration.Enabled
			end,
			function(configuration: ChatInputBarConfiguration, value: boolean)
				configuration.Enabled = value
			end
		)

		CaptureChatState(
			restorers,
			TextChatService:FindFirstChildOfClass("ChannelTabsConfiguration"),
			function(configuration: ChannelTabsConfiguration): boolean
				return configuration.Enabled
			end,
			function(configuration: ChannelTabsConfiguration, value: boolean)
				configuration.Enabled = value
			end
		)
	end,

	__ShowArgumentAutocomplete = function(self, context, arguments, text, hasTrailingSpace, atEnd)
		const valid, errorText = context:Validate()
		self:__SetValidity(valid, Messages.Feedback.VALIDATION_ERRORS(errorText))

		const lastArgument = context:GetArgument(#arguments)
		if lastArgument == nil then
			self:__HideAutocomplete()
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
			self:__HideInvalidState()
		end

		const trailingOffset = if hasTrailingSpace then -1 else 0
		self:__ShowAutocomplete(items, {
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
	end,

	__ShowCommandAutocomplete = function(self, commandText)
		const registry = self._Runtime.Registry
		self:__SetValidity(true)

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
				self:__SetValidity(false, Messages.Feedback.HAS_REQUIRED_ARGUMENTS)
				self:__HideInvalidState()
			end
		else
			self:__SetValidity(false, Messages.Feedback.INVALID_COMMAND(commandText))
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
		self:__ShowAutocomplete(items, {
			Title = if first then first.Name else nil,
			Description = if first then first.Description else nil,
		})
	end,

	__ShowAutocomplete = function(self, items, options)
		const autocomplete = self._State.Autocomplete

		self._Session = {
			Context = options.Context,
			Argument = options.Argument,
			ArgumentCount = options.ArgumentCount or 0,
			IsLast = options.IsLast == true,
			IsPartial = options.IsPartial == true,
		}

		local column = options.Column
		if column == nil then
			const text = self._Instances.EntryBox.Text
			const words = Tokenizer.Split(text)
			if string.match(text, Patterns.TRAILING_WHITESPACE) then
				table.insert(words, PLACEHOLDER_WORD)
			end
			table.remove(words)
			column = #table.concat(words, SPACE) + 1
		end

		autocomplete.Items:set(items)
		autocomplete.Selected:set(FIRST_ITEM)
		autocomplete.Column:set(column :: number)
		autocomplete.Title:set(options.Title)
		autocomplete.TypeName:set(options.TypeName)
		autocomplete.Description:set(options.Description)
		autocomplete.Invalid:set(options.Invalid == true)
		autocomplete.Visible:set(#items > 0 or options.Title ~= nil)
	end,

	__HideAutocomplete = function(self)
		self._Session = EmptySession()
		self._State.Autocomplete.Visible:set(false)
	end,

	__SelectSuggestion = function(self, delta)
		const autocomplete = self._State.Autocomplete
		const items = Fusion.peek(autocomplete.Items)
		if #items == 0 then
			return
		end

		local selected = Fusion.peek(autocomplete.Selected) + delta
		if selected > #items then
			selected = FIRST_ITEM
		elseif selected < FIRST_ITEM then
			selected = #items
		end
		autocomplete.Selected:set(selected)

		const item = items[selected]
		if item.Name then
			autocomplete.Title:set(item.Name)
			autocomplete.Description:set(item.Description)
		end
	end,
}

const PublicMethods: ClientTypes.ConsolePublicMethods<ConsoleInternal> = {
	Show = function(self)
		if self._Settings.Enabled then
			self:SetVisible(true)
		end
	end,

	Hide = function(self)
		self:SetVisible(false)
	end,

	Toggle = function(self)
		if self._Settings.Enabled then
			self:SetVisible(not self:IsVisible())
		end
	end,

	IsVisible = function(self)
		return Fusion.peek(self._State.Visible)
	end,

	SetVisible = function(self, visible)
		if self:IsVisible() == visible then
			return
		end

		self._State.Visible:set(visible)
		self:__SetChatEnabled(not visible)
		self:__SetInputBound(visible)
		self:UpdateMouseUnlock()

		const entryBox = self._Instances.EntryBox
		if visible then
			entryBox:CaptureFocus()
			self:__SetEntryText("")
		else
			self:__HideAutocomplete()
			entryBox:ReleaseFocus()
		end

		self._Toggled:Fire(visible)
	end,

	AddLine = function(self, text, options)
		const lineText = tostring(text)
		if lineText == "" then
			return
		end

		const id = self._NextLineId
		self._NextLineId += 1

		const lines = table.clone(Fusion.peek(self._State.Lines))
		table.insert(
			lines,
			{
				Id = id,
				Text = Text.EmulateTabstops(lineText, Limits.TAB_WIDTH),
				Color = if options and options.Color then options.Color else Colors.TEXT,
				RichText = if options and options.RichText then true else false,
			} :: Line
		)
		self._State.Lines:set(lines)
	end,

	ClearLines = function(self)
		self._State.Lines:set({})
	end,

	BindActivationKeys = function(self)
		ContextActionService:UnbindAction(Names.Actions.ACTIVATION)

		const keys = self._Settings.ActivationKeys
		if #keys == 0 then
			return
		end

		ContextActionService:BindActionAtPriority(
			Names.Actions.ACTIVATION,
			OnKeyReleased(function()
				self:__OnActivationKey()
			end),
			NO_CREATE_TOUCH_BUTTON,
			ACTION_PRIORITY,
			table.unpack(keys)
		)
	end,

	UpdatePrompt = function(self)
		const placeName = self._Settings.PlaceName
		const suffix = if placeName ~= "" then `@{placeName}` else ""
		self._State.Prompt:set(`{Players.LocalPlayer.Name}{suffix}$`)
	end,

	UpdateMouseUnlock = function(self)
		self._State.MouseUnlocked:set(self:IsVisible() and self._Settings.ActivationUnlocksMouse)
	end,

	Destroy = function(self)
		self:__SetInputBound(false)
		self:__SetChatEnabled(true)
		ContextActionService:UnbindAction(Names.Actions.ACTIVATION)
		Scythe.destroy(self._Lifetime)
	end,
}

const ConsoleClass: ConsoleClass = {
	new = function(runtime, settings, toggled)
		const scope: Scope = Fusion.scoped(Fusion)
		const state = CreateState(scope)
		const lifetime = Scythe.scope()
		Scythe.add(lifetime, function()
			Fusion.doCleanup(scope)
		end)

		-- Callbacks route into `self`, which exists once the window has been built.
		local console: ConsoleInternal? = nil
		const function WithConsole(callback: (ConsoleInternal) -> ())
			if console then
				callback(console)
			end
		end

		const instances = Window(scope, state, {
			OnTextChanged = function(text: string)
				WithConsole(function(self)
					self:__OnTextChanged(text)
				end)
			end,
			OnFocusLost = function(submitted: boolean, input: InputObject?)
				WithConsole(function(self)
					self:__OnFocusLost(submitted, input)
				end)
			end,
			OnBackdropInput = function(input: InputObject)
				WithConsole(function(self)
					self:__OnPointerInput(input)
				end)
			end,
		}, { AutoComplete(scope, state) })

		const self: ConsoleInternal = {
			_FusionScope = scope,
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

			Show = PublicMethods.Show,
			Hide = PublicMethods.Hide,
			Toggle = PublicMethods.Toggle,
			IsVisible = PublicMethods.IsVisible,
			SetVisible = PublicMethods.SetVisible,
			AddLine = PublicMethods.AddLine,
			ClearLines = PublicMethods.ClearLines,
			BindActivationKeys = PublicMethods.BindActivationKeys,
			UpdatePrompt = PublicMethods.UpdatePrompt,
			UpdateMouseUnlock = PublicMethods.UpdateMouseUnlock,
			Destroy = PublicMethods.Destroy,

			__SetEntryText = PrivateMethods.__SetEntryText,
			__GetEntryText = PrivateMethods.__GetEntryText,
			__SetValidity = PrivateMethods.__SetValidity,
			__HideInvalidState = PrivateMethods.__HideInvalidState,
			__TraverseHistory = PrivateMethods.__TraverseHistory,
			__SelectVertical = PrivateMethods.__SelectVertical,
			__ProcessEntry = PrivateMethods.__ProcessEntry,
			__OnFocusLost = PrivateMethods.__OnFocusLost,
			__OnActivationKey = PrivateMethods.__OnActivationKey,
			__OnTabCompletion = PrivateMethods.__OnTabCompletion,
			__OnPointerInput = PrivateMethods.__OnPointerInput,
			__OnVisibleInput = PrivateMethods.__OnVisibleInput,
			__OnTextChanged = PrivateMethods.__OnTextChanged,
			__SetInputBound = PrivateMethods.__SetInputBound,
			__SetChatEnabled = PrivateMethods.__SetChatEnabled,
			__ShowArgumentAutocomplete = PrivateMethods.__ShowArgumentAutocomplete,
			__ShowCommandAutocomplete = PrivateMethods.__ShowCommandAutocomplete,
			__ShowAutocomplete = PrivateMethods.__ShowAutocomplete,
			__HideAutocomplete = PrivateMethods.__HideAutocomplete,
			__SelectSuggestion = PrivateMethods.__SelectSuggestion,
		}
		console = self

		Scythe.add(
			lifetime,
			GuiService.MenuOpened:Connect(function()
				self:Hide()
			end)
		)

		instances.Gui.Parent = Players.LocalPlayer:WaitForChild(Names.Instances.PLAYER_GUI)
		self:UpdatePrompt()
		self:BindActivationKeys()

		return self
	end,
}

----- Return -----
return ConsoleClass
