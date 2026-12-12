--!strict
-- Who guards the next round. Pure, so tests/roles can check it with Lune.
-- Anyone who has waited too long for a turn goes first, whatever they asked for. Then those who asked to be guard, then
-- those with no preference, then those who asked to be a thief; inside each, whoever has waited longest. Ties are
-- broken at random. A preference never guarantees a role.

export type Candidate = {
	waited: number, -- rounds since they last guarded (0 for someone who has just joined)
	preference: string?, -- "Guard", "Thief" or "Any"
}

local RANK: { [string]: number } = { Guard = 1, Any = 2, Thief = 3 }
local OVERDUE_TURNS = 2 -- waiting this many times the fair turn puts a player ahead of any preference

local RolePicker = {}

-- The indices of the `count` candidates who guard. `random` returns a number from 0 to 1.
function RolePicker.Pick(candidates: { Candidate }, count: number, random: () -> number): { number }
	local overdue = OVERDUE_TURNS * math.ceil(#candidates / math.max(count, 1))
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
		elseif a.waited ~= b.waited then
			return a.waited > b.waited
		end
		return a.tie < b.tie
	end)

	local picked = {}
	for i = 1, math.min(count, #order) do
		picked[i] = order[i].index
	end
	return picked
end

return RolePicker
