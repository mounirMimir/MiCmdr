--!strict
-- Splits a `var` key into its modifiers: `$` = game-wide, `.` = not saved.

----- Dependencies -----
const Syntax = require("../../Constants/Syntax")
const DataStore = require("../../Core/Util/DataStore")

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
	const settings = DataStore.GetSettings()
	const owner = if gameWide then settings.GlobalNamespace else tostring(executor.UserId)

	return {
		Key = key,
		GameWide = gameWide,
		Saved = not unsaved,
		Namespace = `{settings.KeyPrefix}{owner}`,
	}
end

function StoredKey.DataStoreKey(parsed: ParsedKey): string
	return `{parsed.Namespace}_{parsed.Key}`
end

----- Return -----
return table.freeze(StoredKey)
