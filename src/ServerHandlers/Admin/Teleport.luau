--!strict
----- Dependencies -----
const Command = require("../../Core/Command")
const Teleport = require("../../Commands/Admin/Teleport")
const Limits = require("../../Constants/Limits")
const Responses = require("../../Constants/Responses")

----- Functions -----
const function TeleportCharacter(humanoid: Humanoid, character: Model, destination: CFrame): boolean
	if humanoid.Sit then
		const wasSeated = humanoid.SeatPart ~= nil
		humanoid.Sit = false

		if wasSeated then
			const deadline = os.clock() + Limits.SEAT_RELEASE_TIMEOUT_SECONDS
			while humanoid.SeatPart and os.clock() < deadline do
				task.wait()
			end
		end
	end

	if not character:IsDescendantOf(workspace) then
		return false
	end

	character:PivotTo(destination)
	return true
end

const function ResolveDestination(destination: Player | Vector3): CFrame?
	if typeof(destination) == "Vector3" then
		return CFrame.new(destination)
	end

	const character = destination.Character
	return if character then character:GetPivot() else nil
end

----- Handler -----
return Command.OnServer(Teleport.Command, function(context)
	const players = context:Get(Teleport.From)
	const destination = context:Get(Teleport.Destination)

	const resolvedTarget = ResolveDestination(destination)
	if resolvedTarget == nil then
		return Responses.Debug.NO_CHARACTER
	end
	const target: CFrame = resolvedTarget

	local pending = 0
	local teleported = 0

	for _, player in players do
		const character = player.Character
		const humanoid = if character then character:FindFirstChildWhichIsA("Humanoid") else nil
		if character == nil or humanoid == nil then
			continue
		end

		-- Refinements do not flow into closures, so pin the narrowed values first.
		const resolvedHumanoid: Humanoid = humanoid
		const resolvedCharacter: Model = character

		pending += 1
		task.spawn(function()
			const ok, moved = pcall(TeleportCharacter, resolvedHumanoid, resolvedCharacter, target)
			if ok and moved then
				teleported += 1
			end
			pending -= 1
		end)
	end

	while pending > 0 do
		task.wait()
	end

	return if teleported == #players
		then Responses.Admin.TELEPORTED_ALL(teleported)
		else Responses.Admin.TELEPORTED_SOME(teleported, #players)
end)
