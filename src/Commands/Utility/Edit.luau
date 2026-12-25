--!strict
----- Shared -----
const Command = require("../../Core/Command")
const Argument = require("../../Core/Argument")
const Types = require("../../Types").Types
const Groups = require("../../Constants/Groups")
const Names = require("../../Constants/Names")
const Responses = require("../../Constants/Responses")
const Syntax = require("../../Constants/Syntax")
const Theme = require("../../Constants/Theme")
const Mutex = require("../../Core/Util/Mutex")

----- CONFIG -----
const NEW_LINE = Syntax.Separators.LINE

----- variables -----
-- Only one editor may be open at a time.
const lock = Mutex()

----- Helpers -----
const function CreateEditor(text: string): (ScreenGui, TextBox)
	const screenGui = Instance.new "ScreenGui"
	screenGui.Name = Names.Instances.EDIT_GUI
	screenGui.ResetOnSpawn = false

	const textBox = Instance.new "TextBox"
	textBox.AnchorPoint = Theme.Layout.EDITOR_ANCHOR
	textBox.Position = Theme.Layout.EDITOR_POSITION
	textBox.Size = Theme.Layout.EDITOR_SIZE
	textBox.BackgroundColor3 = Theme.Colors.WINDOW_BACKGROUND
	textBox.BackgroundTransparency = Theme.Transparency.EDITOR
	textBox.BorderColor3 = Theme.Colors.WINDOW_BACKGROUND
	textBox.BorderSizePixel = Theme.Layout.EDITOR_BORDER
	textBox.ClearTextOnFocus = false
	textBox.MultiLine = true
	textBox.TextWrapped = true
	textBox.FontFace = Theme.Fonts.CODE
	textBox.TextSize = Theme.TextSizes.EDITOR
	textBox.TextColor3 = Theme.Colors.TEXT_EDITOR
	textBox.TextXAlignment = Enum.TextXAlignment.Left
	textBox.TextYAlignment = Enum.TextYAlignment.Top
	textBox.AutoLocalize = false
	textBox.PlaceholderText = Responses.Utility.EDIT_PLACEHOLDER
	textBox.Text = text
	textBox.Parent = screenGui

	return screenGui, textBox
end

----- Arguments -----
const Text = Argument.Default(Types.String, "", {
	Name = "Input text",
	Description = "The text you wish to edit.",
})

const Delimiter = Argument.Default(Types.String, Responses.Utility.DEFAULT_EDIT_DELIMITER, {
	Name = "Delimiter",
	Description = "The character that separates each line.",
})

----- Command -----
return table.freeze {
	Text = Text,
	Delimiter = Delimiter,
	Command = Command.new {
		Name = "edit",
		Description = "Edit text in a TextBox.",
		Group = Groups.DEFAULT_UTIL,
		Arguments = { Text, Delimiter },
		Client = function(context)
			const delimiter = context:Get(Delimiter)
			if delimiter == "" then
				return "Delimiter cannot be empty."
			end

			const initialText = table.concat(string.split(context:Get(Text), delimiter), NEW_LINE)

			const unlock = lock()
			context:Reply(Responses.Utility.EDIT_HINT, Theme.Colors.TEXT_MUTED)

			const screenGui, textBox = CreateEditor(initialText)
			screenGui.Parent = context.Executor:WaitForChild(Names.Instances.PLAYER_GUI)

			const thread = coroutine.running()
			textBox.InputBegan:Connect(function(input: InputObject)
				if input.UserInputType ~= Enum.UserInputType.MouseButton2 then
					return
				end

				const result = string.gsub(textBox.Text, NEW_LINE, delimiter)
				screenGui:Destroy()
				unlock()
				task.spawn(thread, result)
			end)

			const result: string = coroutine.yield()
			return result
		end,
	},
}
