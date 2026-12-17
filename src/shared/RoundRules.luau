--!strict
-- The rules of a round as plain values (no services), so tests/rules.luau and tests/poses.luau can run them.

local RoundRules = {}

-- One guard for every three thieves or part of three: 1–3 thieves get one guard, 4–6 two, 7–9 three. So 2–4 players get
-- one guard and 5–8 two (5 and 9 players cannot match exactly, and get the extra guard).
local PLAYERS_PER_GUARD = 4

-- At least one thief is always left, so a lone player has no human guard.
function RoundRules.CountGuards(playerCount: number, spawnCount: number): number
	return math.min(math.ceil(playerCount / PLAYERS_PER_GUARD), playerCount - 1, spawnCount)
end

-- Seconds the thieves move alone when a round starts: the guards stand still while the screen counts down (T181).
RoundRules.HEAD_START = 3

-- Whether the guards are still held at `now`, given the workspace's "GuardsHeldUntil" server time (nil when not held).
function RoundRules.GuardsHeld(heldUntil: any, now: number): boolean
	return typeof(heldUntil) == "number" and now < heldUntil
end

export type State = {
	HadGuards: boolean, -- a human guard started the round
	Practice: boolean, -- the practice guard is playing
	Guards: number, -- guards and thieves still in it
	Thieves: number,
	Escaped: number, -- money carried out, against what the thieves need
	Needed: number,
}

-- The reason the round ended, and whether the thieves won, or nil while it goes on. `money` writes an amount.
function RoundRules.Result(state: State, money: (number) -> string): (string?, boolean?)
	if state.HadGuards and state.Guards == 0 then
		return "The guards left. Thieves win!", true
	elseif state.Thieves == 0 then
		return if state.Practice then "The practice guard caught you. Guards win!" else "No thieves left. Guards win!",
			false
	elseif state.Escaped >= state.Needed then
		return `The thieves got away with {money(state.Escaped)}. Thieves win!`, true
	end
	return nil, nil
end

export type Outcome = { winner: string?, draw: boolean, early: boolean }

-- Who won a finished round. `early` is a win for want of an opponent, which pays no win bonus; with both sides gone it is
-- a draw. `guards` and `thieves` are how many are still in it, `caught` how many thieves were caught.
function RoundRules.Outcome(
	thievesWon: boolean,
	hadGuards: boolean,
	guards: number,
	thieves: number,
	caught: number
): Outcome
	local guardsLeft = hadGuards and guards == 0
	local draw = guardsLeft and thieves == 0
	local early = draw or (if thievesWon then guardsLeft else thieves == 0 and caught == 0)
	local winner: string? = nil
	if not draw then
		winner = if thievesWon then "Thieves" else "Guards"
	end
	return { winner = winner, draw = draw, early = early }
end

function RoundRules.TimeUpResult(escaped: number, needed: number, money: (number) -> string): string
	return `Time's up: {money(escaped)} of {money(needed)} got out. Guards win!`
end

-- Whether a pose fits a figure: a statue with a pose of its own needs that pose, any other figure takes any.
function RoundRules.PoseFits(poses: { { Statue: string? } }, statue: string?, index: number): boolean
	for _, pose in poses do
		if pose.Statue == statue then
			return poses[index].Statue == statue
		end
	end
	return true
end

-- How much of a figure's look a thief in its place shows: all of it within `tolerance` degrees of the figure's facing,
-- none of it facing the opposite way.
function RoundRules.TakeoverMatch(degreesOff: number, tolerance: number): number
	return math.clamp((180 - degreesOff) / (180 - tolerance), 0, 1)
end

return RoundRules
