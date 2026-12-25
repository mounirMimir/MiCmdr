--!strict
-- Per-player request limiting, used for everything clients send the server.

----- Services -----
const Players = game:GetService "Players"

----- Types -----
export type TryConsume = (player: Player) -> boolean

type Bucket = {
	Tokens: number,
	UpdatedAt: number,
}

----- CONFIG -----
const REQUEST_COST = 1

--[[
	Returns a function that reports whether `player` may make another request, counting the
	request when it may. Each player can make `burst` requests at once, refilled at
	`perSecond`. Players are forgotten when they leave.
]]
return function(burst: number, perSecond: number): TryConsume
	const buckets: { [Player]: Bucket } = {}

	Players.PlayerRemoving:Connect(function(player: Player)
		buckets[player] = nil
	end)

	return function(player: Player): boolean
		const now = os.clock()
		const existing = buckets[player]
		const bucket: Bucket = existing or { Tokens = burst, UpdatedAt = now }
		if existing == nil then
			buckets[player] = bucket
		end

		bucket.Tokens = math.min(burst, bucket.Tokens + (now - bucket.UpdatedAt) * perSecond)
		bucket.UpdatedAt = now

		if bucket.Tokens < REQUEST_COST then
			return false
		end
		bucket.Tokens -= REQUEST_COST
		return true
	end
end
