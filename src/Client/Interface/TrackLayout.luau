--!strict
-- Mirrors a layout property such as AbsoluteSize into a source.

----- Packages -----
const Vide = require("../../../roblox_packages/Vide")

----- TrackLayout -----
-- Deferred because layout signals can fire while an effect is still setting a property, and
-- updating a source then would re-run the active effect, which strict Vide does not allow.
return function(property: string, output: Vide.Source<Vector2>)
	return Vide.changed(property, function(value: Vector2)
		task.defer(output :: (value: Vector2) -> Vector2, value)
	end)
end
