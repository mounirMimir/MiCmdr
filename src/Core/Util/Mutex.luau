--!strict
----- Types -----
export type Unlock = () -> ()
export type Lock = () -> Unlock

----- CONFIG -----
const FIRST = 1

--[[
	Returns a lock function. Calling it yields until the lock is free and returns the
	function that releases it. Each call to the returned factory makes an independent lock.

	Waiters are served first-in, first-out, and the lock is handed directly to the next
	waiter on release. Call the returned `Unlock` exactly once: a second call would hand
	the lock to the next waiter while the first holder is not finished. If the code between
	`lock()` and `unlock()` can error, release in a way that still runs (for example after
	a `pcall`), or everyone queued behind it waits forever. Not re-entrant.

	Example:

		const lock = Mutex()
		const unlock = lock() -- waits if someone else holds it
		-- ... exclusive work ...
		unlock()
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
