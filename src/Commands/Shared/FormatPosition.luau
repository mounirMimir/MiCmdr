--!strict
-- `x,y,z` of a player's root part, or nil when they have no character.

----- Dependencies -----
const Names = require("../../Constants/Names")
const Patterns = require("../../Constants/Patterns")

----- FormatPosition -----
return function(player: Player): string?
	const character = player.Character
	const rootPart = if character then character:FindFirstChild(Names.Instances.HUMANOID_ROOT_PART) else nil
	if rootPart == nil or not rootPart:IsA("BasePart") then
		return nil
	end
	return (string.gsub(tostring(rootPart.Position), Patterns.HAS_WHITESPACE, ""))
end
