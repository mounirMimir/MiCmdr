--!strict
-- Splits a `var` key into its modifiers: `$` = game-wide, `.` = not saved.

----- Dependencies -----
const Names = require("../../Constants/Names")
const Syntax = require("../../Constants/Syntax")

----- Types -----
export type ParsedKey = {
	read Key: string,
	read GameWide: boolean,
	read Saved: boolean,
	read Namespace: string,
}

----- Functions -----
const function StripPrefix(text: string, prefix: string): (string, boolean)
	if string.sub(text, 1, #prefix) == prefix then
		return string.sub(text, #prefix + 1), true
	end
	return text, false
end

----- StoredKey -----
const StoredKey = {}

function StoredKey.Parse(rawKey: string, executor: Player): ParsedKey
	const withoutGameWide, gameWide = StripPrefix(rawKey, Syntax.StoredKeys.GAME_WIDE)
	const key, unsaved = StripPrefix(withoutGameWide, Syntax.StoredKeys.UNSAVED)
	const owner = if gameWide then Names.Persistence.VAR_GLOBAL_NAMESPACE else tostring(executor.UserId)

	return {
		Key = key,
		GameWide = gameWide,
		Saved = not unsaved,
		Namespace = `{Names.Persistence.VAR_NAMESPACE_PREFIX}{owner}`,
	}
end

function StoredKey.DataStoreKey(parsed: ParsedKey): string
	return `{parsed.Namespace}_{parsed.Key}`
end

----- Return -----
return table.freeze(StoredKey)
