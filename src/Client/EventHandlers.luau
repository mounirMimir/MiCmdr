--!strict
-- The events the server can send every client.

----- Services -----
const TextChatService = game:GetService "TextChatService"

----- Shared -----
const Names = require("../Constants/Names")
const Responses = require("../Constants/Responses")
const Theme = require("../Constants/Theme")
const Text = require("../Core/Util/Text")

----- Types -----
const Core = require("../Typedef/Core")
type EventHandler = Core.EventHandler

export type EventHandlerTarget = {
	read AddLine: (text: string, options: Core.LineOptions?) -> (),
	read RunBeforeCommandRegisterHooks: () -> (),
}

----- Helpers -----
const function DisplayAnnouncement(text: string)
	const channels = TextChatService:WaitForChild(Names.Instances.TEXT_CHANNELS)
	const systemChannel = channels:WaitForChild(Names.Instances.SYSTEM_CHANNEL)
	if systemChannel:IsA "TextChannel" then
		systemChannel:DisplaySystemMessage(
			Responses.Admin.ANNOUNCEMENT(Theme.Colors.ANNOUNCEMENT_RICH_TEXT, Text.EscapeRichText(text))
		)
	end
end

----- EventHandlers -----
--[[
	Returns the built-in handlers keyed by event name.
]]
return function(target: EventHandlerTarget): { [string]: EventHandler }
	return {
		[Names.Events.MESSAGE] = function(text: any)
			if typeof(text) == "string" then
				DisplayAnnouncement(text)
			end
		end,
		[Names.Events.ADD_LINE] = function(text: any, options: any)
			const lineOptions = if typeof(options) == "table" then options else nil
			target.AddLine(tostring(text), lineOptions)
		end,
		[Names.Events.RUN_BEFORE_COMMAND_REGISTER_HOOKS] = function()
			target.RunBeforeCommandRegisterHooks()
		end,
	}
end
