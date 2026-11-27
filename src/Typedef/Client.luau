--!strict
-- Types for the client and server entry points and the console interface.

----- Dependencies -----
const Core = require("./Core")
const Fusion = require("../../roblox_packages/Fusion")
const Signal = require("../../roblox_packages/Signal")

type Registry = Core.Registry
type Dispatcher = Core.Dispatcher
type Runtime = Core.Runtime
type Transport = Core.Transport
type DataStoreOptions = Core.DataStoreOptions
type EventHandler = Core.EventHandler
type LineOptions = Core.LineOptions
type CommandContext = Core.CommandContext
type ArgumentContext = Core.ArgumentContext
type Value<T> = Fusion.Value<T>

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

export type CmdrClientPublicMethods<self = any> = {
	read SetEnabled: (self: self, enabled: boolean) -> (),
	read SetActivationKeys: (self: self, keys: { Enum.KeyCode }) -> (),
	read SetActivationUnlocksMouse: (self: self, enabled: boolean) -> (),
	read SetMashToEnable: (self: self, enabled: boolean) -> (),
	read SetHideOnLostFocus: (self: self, enabled: boolean) -> (),
	read SetPlaceName: (self: self, name: string) -> (),
	read Show: (self: self) -> (),
	read Hide: (self: self) -> (),
	read Toggle: (self: self) -> (),
	read IsVisible: (self: self) -> boolean,
	read HandleEvent: (self: self, event: string, handler: EventHandler) -> (),
}

export type CmdrClient = {
	read Runtime: Runtime,
	read Registry: Registry,
	read Dispatcher: Dispatcher,
	read Toggled: Signal.Signal<boolean>,
} & CmdrClientPublicMethods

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
	read Visible: Value<boolean>,
	read Items: Value<{ Suggestion }>,
	read Selected: Value<number>,
	read Title: Value<string?>,
	read TypeName: Value<string?>,
	read Description: Value<string?>,
	read Invalid: Value<boolean>,
	-- Character column (in the entry box) the menu is anchored to.
	read Column: Value<number>,
}

export type ConsoleState = {
	read Visible: Value<boolean>,
	read Lines: Value<{ Line }>,
	read EntryColor: Value<Color3>,
	read Prompt: Value<string>,
	read MouseUnlocked: Value<boolean>,
	read EntryPosition: Value<Vector2>,
	read ScreenSize: Value<Vector2>,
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

export type ConsolePublicMethods<self = any> = {
	read Show: (self: self) -> (),
	read Hide: (self: self) -> (),
	read Toggle: (self: self) -> (),
	read IsVisible: (self: self) -> boolean,
	read SetVisible: (self: self, visible: boolean) -> (),
	read AddLine: (self: self, text: string, options: LineOptions?) -> (),
	read ClearLines: (self: self) -> (),
	read BindActivationKeys: (self: self) -> (),
	read UpdatePrompt: (self: self) -> (),
	read UpdateMouseUnlock: (self: self) -> (),
	read Destroy: (self: self) -> (),
}

export type Console = ConsolePublicMethods

return {}
