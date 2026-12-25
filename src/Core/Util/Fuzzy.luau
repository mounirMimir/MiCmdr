--!strict
----- Type Definitions -----
--[[
	The search function returned by `Fuzzy.Named`: takes the query text and an optional
	`matchStart` flag (only names that start with the query) and returns the matching
	items, best match first.
]]
export type FuzzyFinder<V> = (text: string, matchStart: boolean?) -> { V }

--- Returns the searchable name of an item. Passed to `Fuzzy.Named` and `Fuzzy.Names`.
export type NameGetter<V> = (item: V) -> string

--[[
	Internal record for one matching item while a search runs. Not exported.
	- `Value`: the value held 
	- `Priority`: 0 = exact, 1 = prefix, otherwise the position where the query was found
	(lower is better). 
	- `Length` is the lowercased name length, used as the tie-breaker for `Priority`.
]]
type Match<V> = {
	Value: V,
	Priority: number,
	Length: number,
}

----- CONFIG -----
const EXACT_PRIORITY = 0
const PREFIX_PRIORITY = 1
const PLAIN_FIND = true
const FIRST_CHARACTER = 1

----- Helpers -----
--[[
	Comparator for `table.sort`: returns true when match `a` should come before match `b`.

	Ordering is by priority first (lower is better: exact = 0, then the position where the
	query appears in the name), and by name length second (shorter first). Length never
	overrides priority; it only breaks ties within the same priority.

	Example:

		SortMatches({ Value = x, Priority = 2, Length = 3 }, { Value = y, Priority = 2, Length = 5 })
		--> true   (same priority, shorter name first)

	@param a The first match.
	@param b The second match.
	@return Whether `a` should be ordered before `b`.
]]
const function SortMatches<V>(a: Match<V>, b: Match<V>): boolean
	if a.Priority ~= b.Priority then
		return a.Priority < b.Priority
	end
	return a.Length < b.Length
end

--[[
	Name getter for items that are already strings: returns its input unchanged.

	`Fuzzy.Named` needs a `NameGetter` to know what text to search for each item. For plain
	string lists the item is its own name, so `Fuzzy.Strings` passes this function.

	Example:

		Identity("Bobcat") --> "Bobcat"

	@param text A string item.
	@return The same string.
]]
const function Identity(text: string): string
	return text
end

--[[
	Substring-based name search used by autocomplete and the built-in types.

	`Fuzzy.Named(items, nameOf)` builds a finder: call it with the typed text to get the
	matching items, best match first (exact, then earlier in the name, then shorter name).
	`Fuzzy.Strings`, `Fuzzy.InstanceName` and `Fuzzy.EnumItemName` are shortcuts for common
	cases, and `Fuzzy.Names` turns matched items back into strings for display.
]]
const Fuzzy = {}

--[[
	Creates a finder over `items`. Exact (case-insensitive) matches come first, then matches
	ordered by where the query appears in the name, then by name length.
	With `matchStart`, only names starting with the query are returned.

	The names are lowercased once, here, and cached; the returned function only lowercases
	the query. `items` is captured by reference, so do not add, remove or reorder items
	after calling this, or the cached names will no longer line up with them. Build a new
	finder when the list changes.

	The query is matched as plain text, never as a Lua pattern. An empty query returns
	every item, shortest name first. Items that tie on priority and length come back in an
	unspecified order.

	Example:

		const find = Fuzzy.Named({ "Bobcat", "Rob", "abob" }, function(s) return s end)
		find("ob") --> { "Rob", "Bobcat", "abob" }

	@param items The things to search (array, may be read-only).
	@param nameOf Returns the searchable name of an item.
	@return A function taking the query text and an optional `matchStart` flag, returning
	        the matching items, best match first.
]]
function Fuzzy.Named<V>(items: { V } | { read V }, nameOf: NameGetter<V>): FuzzyFinder<V>
	const loweredNames: { string } = table.create(#items, "")
	for index, item in items do
		loweredNames[index] = string.lower(nameOf(item))
	end

	return function(text: string, matchStart: boolean?): { V }
		const query = string.lower(text)
		const matches: { Match<V> } = {}

		for index, name in loweredNames do
			local priority: number? = nil

			if name == query then
				priority = EXACT_PRIORITY
			elseif matchStart then
				if string.sub(name, FIRST_CHARACTER, #query) == query then
					priority = PREFIX_PRIORITY
				end
			else
				priority = string.find(name, query, FIRST_CHARACTER, PLAIN_FIND)
			end

			if priority then
				table.insert(matches, {
					Value = items[index],
					Priority = priority,
					Length = #name,
				})
			end
		end

		table.sort(matches, SortMatches)

		const results: { V } = table.create(#matches)
		for index, match in matches do
			results[index] = match.Value
		end
		return results
	end
end

--[[
	Creates a finder over a plain list of strings. The strings are their own names, so
	`Identity` is used as the name getter. Equivalent to `Fuzzy.Named(names, Identity)`.

	@param names The strings to search.
	@return A finder; see `Fuzzy.Named`.
]]
function Fuzzy.Strings(names: { string }): FuzzyFinder<string>
	return Fuzzy.Named(names, Identity)
end

--[[
	Ready-made `NameGetter` for Roblox instances (players, teams, ...): returns `instance.Name`.
	Pass it as `nameOf` to `Fuzzy.Named` or `Fuzzy.Names`.
]]
function Fuzzy.InstanceName(instance: Instance): string
	return instance.Name
end

--[[
	Ready-made `NameGetter` for Roblox enum items: returns `item.Name`.
	Pass it as `nameOf` to `Fuzzy.Named` or `Fuzzy.Names`.
]]
function Fuzzy.EnumItemName(item: EnumItem): string
	return item.Name
end

--[[
	Converts a list of items into a list of their names, in the same order. Used to turn
	the items a finder returned back into strings for autocomplete. Names keep their
	original capitalization.

	Example:

		Fuzzy.Names({ player1, player2 }, Fuzzy.InstanceName) --> { "Bob", "Bobby" }

	@param items The items to name.
	@param nameOf Returns the name of an item (use the same one you gave `Fuzzy.Named`).
	@return An array of names, parallel to `items`.
]]
function Fuzzy.Names<V>(items: { V }, nameOf: NameGetter<V>): { string }
	const names: { string } = table.create(#items, "")
	for index, item in items do
		names[index] = nameOf(item)
	end
	return names
end

return table.freeze(Fuzzy)
