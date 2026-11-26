--!strict
-- Creates the reactive state the console components render from.

----- Typedef -----
const ClientTypes = require("../../Typedef/Client")
type ConsoleState = ClientTypes.ConsoleState
type Line = ClientTypes.Line
type Suggestion = ClientTypes.Suggestion

----- Dependencies -----
const Fusion = require("../../../roblox_packages/Fusion")
const Theme = require("../../Constants/Theme")

type Scope = Fusion.Scope<typeof(Fusion)>

----- Constants -----
const FIRST_ITEM = 1
const START_COLUMN = 0

----- State -----
return function(scope: Scope): ConsoleState
	return {
		Visible = scope:Value(false),
		Lines = scope:Value({} :: { Line }),
		EntryColor = scope:Value(Theme.Colors.TEXT),
		Prompt = scope:Value(""),
		MouseUnlocked = scope:Value(false),
		EntryPosition = scope:Value(Vector2.zero),
		ScreenSize = scope:Value(Vector2.zero),
		Autocomplete = {
			Visible = scope:Value(false),
			Items = scope:Value({} :: { Suggestion }),
			Selected = scope:Value(FIRST_ITEM),
			Title = scope:Value(nil :: string?),
			TypeName = scope:Value(nil :: string?),
			Description = scope:Value(nil :: string?),
			Invalid = scope:Value(false),
			Column = scope:Value(START_COLUMN),
		},
	}
end
