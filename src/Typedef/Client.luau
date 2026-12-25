--!strict
-- Types for the client and server entry points and the console interface.

----- Packages -----
const MiCleaner = require("../../roblox_packages/MiCleaner")
const Signal = require("../../roblox_packages/Signal")
const Vide = require("../../roblox_packages/Vide")

----- Shared -----
const Core = require("./Core")

----- Types -----
type Registry = Core.Registry
type Dispatcher = Core.Dispatcher
type Runtime = Core.Runtime
type Transport = Core.Transport
type DataStoreOptions = Core.DataStoreOptions
type EventHandler = Core.EventHandler
type LineOptions = Core.LineOptions
type CommandContext = Core.CommandContext
type ArgumentContext = Core.ArgumentContext
type Source<T> = Vide.Source<T>

----- Options -----
export type ServerOptions = {
	read Transport: Transport?,
	read DataStore: DataStoreOptions?,
}

export type ClientOptions = {
	read Transport: Transport?,
	read Enabled: boolean?,
	read ActivationKeys: { Enum.KeyCode }?,
	read ActivationUnlocksMouse: boolean?,
	read MashToEnable: boolean?,
	read HideOnLostFocus: boolean?,
	read PlaceName: string?,
}

--[[
	The live, mutable form of ClientOptions the interface reads from.
 
	### Fields
    - `Enabled` -
    - `ActivationUnlocksMouse` -
    - `MashToEnable` -
    - `HideOnLostFocus` -
	- `PlaceName` -
]]
export type ClientSettings = {
	Enabled: boolean,
	ActivationKeys: { Enum.KeyCode },
	ActivationUnlocksMouse: boolean,
	MashToEnable: boolean,
	HideOnLostFocus: boolean,
	PlaceName: string,
}

----- Entry Points -----
export type CmdrServer = {
	read Runtime: Runtime,
	read Registry: Registry,
	read Dispatcher: Dispatcher,
}

export type CmdrClient = {
	--> public
	read Runtime: Runtime,
	read Registry: Registry,
	read Dispatcher: Dispatcher,
	read Toggled: Signal.Signal<boolean>,

	--> private
	_Console: Console,
	_Settings: ClientSettings,

	--> methods
	read SetEnabled: (self: CmdrClient, enabled: boolean) -> (),
	read SetActivationKeys: (self: CmdrClient, keys: { Enum.KeyCode }) -> (),
	read SetActivationUnlocksMouse: (self: CmdrClient, enabled: boolean) -> (),
	read SetMashToEnable: (self: CmdrClient, enabled: boolean) -> (),
	read SetHideOnLostFocus: (self: CmdrClient, enabled: boolean) -> (),
	read SetPlaceName: (self: CmdrClient, name: string) -> (),
	read Show: (self: CmdrClient) -> (),
	read Hide: (self: CmdrClient) -> (),
	read Toggle: (self: CmdrClient) -> (),
	read IsVisible: (self: CmdrClient) -> boolean,
	read HandleEvent: (self: CmdrClient, event: string, handler: EventHandler) -> (),
}

----- Interface State -----
export type Line = {
	read Id: number,
	read Text: string,
	read Color: Color3,
	read RichText: boolean,
}

--[[
    Represents an autocomplete suggestion.
 
	### Fields
    - `Typed` The text the user has already typed.
    - `Text` The complete suggested text.
    - `Name` An optional name associated with the suggestion.
    - `Description` An optional description of the suggestion.
]]
export type Suggestion = {
	read Typed: string,
	read Text: string,
	read Name: string?,
	read Description: string?,
}

export type AutocompleteState = {
	read Visible: Source<boolean>,
	read Items: Source<{ Suggestion }>,
	read Selected: Source<number>,
	read Title: Source<string?>,
	read TypeName: Source<string?>,
	read Description: Source<string?>,
	read Invalid: Source<boolean>,
	-- Character column (in the entry box) the menu is anchored to.
	read Column: Source<number>,
}

export type ConsoleState = {
	read Visible: Source<boolean>,
	read Lines: Source<{ Line }>,
	read EntryColor: Source<Color3>,
	read Prompt: Source<string>,
	read MouseUnlocked: Source<boolean>,
	read EntryPosition: Source<Vector2>,
	read ScreenSize: Source<Vector2>,
	read Autocomplete: AutocompleteState,
}

-- Non-visual state of the current autocomplete menu, used by Tab completion.
export type AutocompleteSession = {
	Context: CommandContext?,
	Argument: ArgumentContext?,
	ArgumentCount: number,
	IsLast: boolean,
	IsPartial: boolean,
}

export type ShowOptions = {
	read Column: number?,
	read Prefix: string?,
	read IsLast: boolean?,
	read ArgumentCount: number?,
	read Context: CommandContext?,
	read Argument: ArgumentContext?,
	read Title: string?,
	read TypeName: string?,
	read Description: string?,
	read Invalid: boolean?,
	read IsPartial: boolean?,
}

----- Interface -----
export type WindowCallbacks = {
	read OnTextChanged: (text: string) -> (),
	read OnFocusLost: (submitted: boolean, input: InputObject?) -> (),
	read OnBackdropInput: (input: InputObject) -> (),
}

export type WindowInstances = {
	read Gui: ScreenGui,
	read Frame: ScrollingFrame,
	read EntryBox: TextBox,
}

export type HistoryState = {
	Position: number,
	InitialText: string,
}

export type Console = {
	--> private
	-- Owns every resource of the console: its connections and the Vide root.
	_Lifetime: MiCleaner.CleanerObject,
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

	--> methods
	read Show: (self: Console) -> (),
	read Hide: (self: Console) -> (),
	read Toggle: (self: Console) -> (),
	read IsVisible: (self: Console) -> boolean,
	read SetVisible: (self: Console, visible: boolean) -> (),
	read AddLine: (self: Console, text: string, options: LineOptions?) -> (),
	read ClearLines: (self: Console) -> (),
	read BindActivationKeys: (self: Console) -> (),
	read UpdatePrompt: (self: Console) -> (),
	read UpdateMouseUnlock: (self: Console) -> (),
	read Destroy: (self: Console) -> (),
}

export type ConsoleClass = {
	read new: (runtime: Runtime, settings: ClientSettings, toggled: Signal.Signal<boolean>) -> Console,
}

return {}
