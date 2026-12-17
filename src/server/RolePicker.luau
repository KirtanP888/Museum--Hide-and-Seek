--!strict
-- Who guards the next round. Pure, so tests/roles can check it with Lune.
-- Anyone who has waited too long for a turn goes first, whatever they asked for. Then those who asked to be guard, then
-- those with no preference, then those who asked to be a thief; inside each, whoever has waited longest. Ties are
-- broken at random. A preference never guarantees a role.
-- With an even number of players, waiting longer does not move a player up: with two players it would just swap the
-- roles every round. The pick is random there, and only the overdue rule stops anyone waiting for ever. (Rounds with
-- a Role Guarantee choice keep the usual order.)
--
-- The one exception is the Role Guarantee pass (docs/SHOP_DESIGN.md). A holder who chose a role gets it when there is room:
-- holders who chose Guard go first (the longest waiting when there are more of them than places), and a holder who chose
-- Thief guards only if nobody else can. No one pays for another player's pass three rounds running: if the choices would
-- change the role of a player without one for the third time in a row, they are all skipped for that round.

export type Candidate = {
	waited: number, -- rounds since they last guarded (0 for someone who has just joined)
	preference: string?, -- "Guard", "Thief" or "Any"
	guarantee: string?, -- "Guard" or "Thief", from a pass holder who chose one
	paid: number?, -- rounds in a row that other players' passes have changed this player's role
}

local RANK: { [string]: number } = { Guard = 1, Any = 2, Thief = 3 }
local OVERDUE_TURNS = 2 -- waiting this many times the fair turn puts a player ahead of any preference
local MOST_PAID = 2 -- rounds in a row a player without a pass can have their role changed by others' passes

local RolePicker = {}

-- The indices of the `count` candidates who guard, and the set of indices (players without a pass) whose role the passes
-- changed this round. `random` returns a number from 0 to 1.
function RolePicker.Pick(
	candidates: { Candidate },
	count: number,
	random: () -> number
): ({ number }, { [number]: boolean })
	local overdue = OVERDUE_TURNS * math.ceil(#candidates / math.max(count, 1))
	local randomTurns = #candidates % 2 == 0
	for _, candidate in candidates do
		if candidate.guarantee then
			randomTurns = false -- the pass rules below count rounds paid from the usual order
		end
	end
	local order = {}
	for i, candidate in candidates do
		table.insert(order, {
			index = i,
			rank = if candidate.waited >= overdue then 0 else RANK[candidate.preference or "Any"] or RANK.Any,
			waited = candidate.waited,
			tie = random(),
		})
	end
	table.sort(order, function(a, b)
		if a.rank ~= b.rank then
			return a.rank < b.rank
		elseif (not randomTurns or a.rank == 0) and a.waited ~= b.waited then
			return a.waited > b.waited
		end
		return a.tie < b.tie
	end)

	local places = math.min(count, #order)
	local normal = {}
	for i = 1, places do
		normal[i] = order[i].index
	end

	local picked, taken = {}, {}
	local function take(entry)
		if #picked < places and not taken[entry.index] then
			taken[entry.index] = true
			table.insert(picked, entry.index)
		end
	end
	local wanting = {}
	for _, entry in order do
		if candidates[entry.index].guarantee == "Guard" then
			table.insert(wanting, entry)
		end
	end
	table.sort(wanting, function(a, b)
		if a.waited ~= b.waited then
			return a.waited > b.waited
		end
		return a.tie < b.tie
	end)
	for _, entry in wanting do
		take(entry)
	end
	for _, entry in order do
		if candidates[entry.index].guarantee ~= "Thief" then
			take(entry)
		end
	end
	-- Nobody else can: the longest waiting of those who asked to be a thief
	local rest = table.clone(order)
	table.sort(rest, function(a, b)
		if a.waited ~= b.waited then
			return a.waited > b.waited
		end
		return a.tie < b.tie
	end)
	for _, entry in rest do
		take(entry)
	end

	local paying = {}
	for i, candidate in candidates do
		if not candidate.guarantee and (table.find(normal, i) ~= nil) ~= (table.find(picked, i) ~= nil) then
			if (candidate.paid or 0) >= MOST_PAID then
				return normal, {}
			end
			paying[i] = true
		end
	end
	return picked, paying
end

return RolePicker
