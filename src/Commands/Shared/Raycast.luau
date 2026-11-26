--!strict
-- Shared mouse raycast used by `blink` and `thru`.

----- Dependencies -----
const Limits = require("../../Constants/Limits")

----- Raycast -----
return function(player: Player, character: Model): (RaycastResult?, Mouse)
	const mouse = player:GetMouse()

	const params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.IgnoreWater = true
	params.RespectCanCollide = true

	const ray = mouse.UnitRay
	return workspace:Raycast(ray.Origin, ray.Direction * Limits.RAYCAST_DISTANCE, params), mouse
end
