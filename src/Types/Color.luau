--!strict
----- Shared -----
const Type = require("../Core/Type")
const Fuzzy = require("../Core/Util/Fuzzy")
const Log = require("../Core/Util/Log")
const Limits = require("../Constants/Limits")
const Messages = require("../Constants/Messages")
const Patterns = require("../Constants/Patterns")

----- Types -----
const Core = require("../Typedef/Core")
type TypeDefinition<T, P> = Core.TypeDefinition<T, P>
type AutocompleteOptions = Core.AutocompleteOptions
type HexComponents = { number? }

----- CONFIG -----
const COLOR3_DISPLAY_NAME = "Color3"
const UNVALIDATED_COLOR3 = Log.Format(Messages.Errors.UNVALIDATED_PARSE(COLOR3_DISPLAY_NAME))
const RED = 1
const GREEN = 2
const BLUE = 3
const SHORT_HEX_LENGTH = 1

const BRICK_COLOR_NAMES = table.freeze {
	"White",
	"Grey",
	"Light yellow",
	"Brick yellow",
	"Light green (Mint)",
	"Light reddish violet",
	"Pastel Blue",
	"Light orange brown",
	"Nougat",
	"Bright red",
	"Med. reddish violet",
	"Bright blue",
	"Bright yellow",
	"Earth orange",
	"Black",
	"Dark grey",
	"Dark green",
	"Medium green",
	"Lig. Yellowich orange",
	"Bright green",
	"Dark orange",
	"Light bluish violet",
	"Transparent",
	"Tr. Red",
	"Tr. Lg blue",
	"Tr. Blue",
	"Tr. Yellow",
	"Light blue",
	"Tr. Flu. Reddish orange",
	"Tr. Green",
	"Tr. Flu. Green",
	"Phosph. White",
	"Light red",
	"Medium red",
	"Medium blue",
	"Light grey",
	"Bright violet",
	"Br. yellowish orange",
	"Bright orange",
	"Bright bluish green",
	"Earth yellow",
	"Bright bluish violet",
	"Tr. Brown",
	"Medium bluish violet",
	"Tr. Medi. reddish violet",
	"Med. yellowish green",
	"Med. bluish green",
	"Light bluish green",
	"Br. yellowish green",
	"Lig. yellowish green",
	"Med. yellowish orange",
	"Br. reddish orange",
	"Bright reddish violet",
	"Light orange",
	"Tr. Bright bluish violet",
	"Gold",
	"Dark nougat",
	"Silver",
	"Neon orange",
	"Neon green",
	"Sand blue",
	"Sand violet",
	"Medium orange",
	"Sand yellow",
	"Earth blue",
	"Earth green",
	"Tr. Flu. Blue",
	"Sand blue metallic",
	"Sand violet metallic",
	"Sand yellow metallic",
	"Dark grey metallic",
	"Black metallic",
	"Light grey metallic",
	"Sand green",
	"Sand red",
	"Dark red",
	"Tr. Flu. Yellow",
	"Tr. Flu. Red",
	"Gun metallic",
	"Red flip/flop",
	"Yellow flip/flop",
	"Silver flip/flop",
	"Curry",
	"Fire Yellow",
	"Flame yellowish orange",
	"Reddish brown",
	"Flame reddish orange",
	"Medium stone grey",
	"Royal blue",
	"Dark Royal blue",
	"Bright reddish lilac",
	"Dark stone grey",
	"Lemon metalic",
	"Light stone grey",
	"Dark Curry",
	"Faded green",
	"Turquoise",
	"Light Royal blue",
	"Medium Royal blue",
	"Rust",
	"Brown",
	"Reddish lilac",
	"Lilac",
	"Light lilac",
	"Bright purple",
	"Light purple",
	"Light pink",
	"Light brick yellow",
	"Warm yellowish orange",
	"Cool yellow",
	"Dove blue",
	"Medium lilac",
	"Slime green",
	"Smoky grey",
	"Dark blue",
	"Parsley green",
	"Steel blue",
	"Storm blue",
	"Lapis",
	"Dark indigo",
	"Sea green",
	"Shamrock",
	"Fossil",
	"Mulberry",
	"Forest green",
	"Cadet blue",
	"Electric blue",
	"Eggplant",
	"Moss",
	"Artichoke",
	"Sage green",
	"Ghost grey",
	"Lilac",
	"Plum",
	"Olivine",
	"Laurel green",
	"Quill grey",
	"Crimson",
	"Mint",
	"Baby blue",
	"Carnation pink",
	"Persimmon",
	"Maroon",
	"Gold",
	"Daisy orange",
	"Pearl",
	"Fog",
	"Salmon",
	"Terra Cotta",
	"Cocoa",
	"Wheat",
	"Buttermilk",
	"Mauve",
	"Sunrise",
	"Tawny",
	"Rust",
	"Cashmere",
	"Khaki",
	"Lily white",
	"Seashell",
	"Burgundy",
	"Cork",
	"Burlap",
	"Beige",
	"Oyster",
	"Pine Cone",
	"Fawn brown",
	"Hurricane grey",
	"Cloudy grey",
	"Linen",
	"Copper",
	"Dirt brown",
	"Bronze",
	"Flint",
	"Dark taupe",
	"Burnt Sienna",
	"Institutional white",
	"Mid gray",
	"Really black",
	"Really red",
	"Deep orange",
	"Alder",
	"Dusty Rose",
	"Olive",
	"New Yeller",
	"Really blue",
	"Navy blue",
	"Deep blue",
	"Cyan",
	"CGA brown",
	"Magenta",
	"Pink",
	"Deep orange",
	"Teal",
	"Toothpaste",
	"Lime green",
	"Camo",
	"Grime",
	"Lavender",
	"Pastel light blue",
	"Pastel orange",
	"Pastel violet",
	"Pastel blue-green",
	"Pastel green",
	"Pastel yellow",
	"Pastel brown",
	"Royal purple",
	"Hot pink",
}

----- Helpers -----
const FindBrickColorNames = Fuzzy.Strings(BRICK_COLOR_NAMES)

const function FindBrickColors(text: string, _executor: Player): { BrickColor }
	const colors: { BrickColor } = {}
	for index, name: "White" in FindBrickColorNames(text) do
		colors[index] = BrickColor.new(name)
	end
	return colors
end

const function ValidateBrickColors(colors: { BrickColor }): (boolean, string?)
	return Type.HasAny(colors), Messages.Validation.NO_BRICK_COLOR
end

const function BrickColorNames(colors: { BrickColor }): ({ string }, AutocompleteOptions?)
	const names: { string } = table.create(#colors, "")
	for index, color in colors do
		names[index] = color.Name
	end
	return names, nil
end

const function ParseHexComponent(component: string?): number?
	if component == nil then
		return nil
	end
	const expanded = if #component == SHORT_HEX_LENGTH then `{component}{component}` else component
	return tonumber(expanded, Limits.HEX_RADIX)
end

const function ValidateColorComponent(value: number?, index: number): (boolean, string?)
	if value == nil then
		return false, Messages.Validation.SEQUENCE_MISSING(index, COLOR3_DISPLAY_NAME)
	elseif value < Limits.BYTE_MIN or value > Limits.BYTE_MAX then
		return false,
			Messages.Validation.SEQUENCE_OUT_OF_RANGE(index, COLOR3_DISPLAY_NAME, Limits.BYTE_MIN, Limits.BYTE_MAX)
	elseif math.floor(value) ~= value then
		return false, Messages.Validation.SEQUENCE_NOT_INTEGER(index, COLOR3_DISPLAY_NAME)
	end
	return true, nil
end

-- Validation rejected missing components, so all three are numbers here.
const function ToRGB(components: { number? }): Color3
	const red, green, blue = components[RED], components[GREEN], components[BLUE]
	assert(red and green and blue, UNVALIDATED_COLOR3)
	return Color3.fromRGB(red, green, blue)
end

const function ToNumber(text: string): number?
	return tonumber(text)
end

----- Type Definitions -----
const BrickColorType: TypeDefinition<{ BrickColor }, BrickColor> = Type.Define("brickColor", {
	Transform = FindBrickColors,
	Validate = ValidateBrickColors,
	Autocomplete = BrickColorNames,
	Parse = function(colors: { BrickColor }): BrickColor
		return Type.FirstOf(colors)
	end,
})

const BrickColor3Type: TypeDefinition<{ BrickColor }, Color3> = Type.Define("brickColor3", {
	Transform = FindBrickColors,
	Validate = ValidateBrickColors,
	Autocomplete = BrickColorNames,
	Parse = function(colors: { BrickColor }): Color3
		return Type.FirstOf(colors).Color
	end,
})

const HexColor3Type: TypeDefinition<HexComponents, Color3> = Type.Define("hexColor3", {
	Transform = function(text: string, _executor: Player): HexComponents
		const red, green, blue = string.match(text, Patterns.HEX_COLOR)
		return { ParseHexComponent(red), ParseHexComponent(green), ParseHexComponent(blue) }
	end,
	Validate = function(components: HexComponents): (boolean, string?)
		const valid = components[RED] ~= nil and components[GREEN] ~= nil and components[BLUE] ~= nil
		return valid, Messages.Validation.INVALID_HEX
	end,
	Parse = ToRGB,
})

const Color3Type: TypeDefinition<{ number? }, Color3> = Type.Sequence("color3", {
	DisplayName = COLOR3_DISPLAY_NAME,
	Length = Limits.COLOR_COMPONENTS,
	TransformEach = ToNumber,
	ValidateEach = ValidateColorComponent,
	Construct = ToRGB,
})

----- Return -----
return table.freeze {
	BrickColor = BrickColorType,
	BrickColors = Type.Listable("brickColors", BrickColorType),
	BrickColor3 = BrickColor3Type,
	BrickColor3s = Type.Listable("brickColor3s", BrickColor3Type),
	HexColor3 = HexColor3Type,
	HexColor3s = Type.Listable("hexColor3s", HexColor3Type),
	Color3 = Color3Type,
	Color3s = Type.Listable("color3s", Color3Type),
}
