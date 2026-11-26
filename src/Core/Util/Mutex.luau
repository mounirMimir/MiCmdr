--!strict
----- Types -----
export type Unlock = () -> ()
export type Lock = () -> Unlock

----- Constants -----
const FIRST = 1

----- Mutex -----
--[[
	Returns a lock function. Calling it yields until the lock is free and returns the
	function that releases it.
]]
return function(): Lock
	const queue: { thread } = {}
	local locked = false

	const function Unlock()
		const nextThread = table.remove(queue, FIRST)
		if nextThread then
			task.spawn(nextThread)
		else
			locked = false
		end
	end

	return function(): Unlock
		if locked then
			table.insert(queue, coroutine.running())
			coroutine.yield()
		else
			locked = true
		end
		return Unlock
	end
end
