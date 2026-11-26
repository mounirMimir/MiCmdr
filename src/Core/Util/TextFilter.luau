--!strict
-- Server-side text filtering for text broadcast to other players.

----- Services -----
const TextService = game:GetService("TextService")

----- TextFilter -----
const TextFilter = {}

--[[
	Filters `text` sent by `userId` for public display. Returns false and the reason on failure.
]]
function TextFilter.ForBroadcast(text: string, userId: number): (boolean, string)
	const success, result = pcall(function(): string
		const filterResult = TextService:FilterStringAsync(text, userId, Enum.TextFilterContext.PublicChat)
		return filterResult:GetNonChatStringForBroadcastAsync()
	end)
	return success, tostring(result)
end

----- Return -----
return table.freeze(TextFilter)
