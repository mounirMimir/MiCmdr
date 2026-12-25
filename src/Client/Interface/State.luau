--!strict
-- Creates the reactive state the console components render from.

----- Packages -----
const Vide = require("../../../roblox_packages/Vide")

----- Shared -----
const Theme = require("../../Constants/Theme")

----- Types -----
const ClientTypes = require("../../Typedef/Client")
type ConsoleState = ClientTypes.ConsoleState
type Line = ClientTypes.Line
type Suggestion = ClientTypes.Suggestion

----- CONFIG -----
const FIRST_ITEM = 1
const START_COLUMN = 0

----- Fn Refs -----
const Source = Vide.source

----- State -----
return function(): ConsoleState
	return {
		Visible = Source(false),
		Lines = Source({} :: { Line }),
		EntryColor = Source(Theme.Colors.TEXT),
		Prompt = Source "",
		MouseUnlocked = Source(false),
		EntryPosition = Source(Vector2.zero),
		ScreenSize = Source(Vector2.zero),
		Autocomplete = {
			Visible = Source(false),
			Items = Source({} :: { Suggestion }),
			Selected = Source(FIRST_ITEM),
			Title = Source(nil :: string?),
			TypeName = Source(nil :: string?),
			Description = Source(nil :: string?),
			Invalid = Source(false),
			Column = Source(START_COLUMN),
		},
	}
end
