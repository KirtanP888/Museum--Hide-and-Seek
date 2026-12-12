--!strict
-- One scan remembers only targets lit during that scan. The attachment identifies one
-- flashlight, and the target model identifies one life (or a decoy). No player IDs to recycle.
local BeamHold = {}

export type Scan = {
	now: number,
	started: { [Attachment]: { [Model]: number } },
	resolved: { [Model]: boolean },
}

function BeamHold.new(now: number): Scan
	return { now = now, started = {}, resolved = {} }
end

-- Called for visible targets only. A missed scan breaks the hold. A good disguise blocks
-- the catch but still counts as illuminated, so moving under a steady beam remains risky.
function BeamHold.ready(
	previous: Scan,
	current: Scan,
	beam: Attachment,
	target: Model,
	seconds: number,
	exposed: boolean
): boolean
	if current.resolved[target] then
		return false
	end
	local last = previous.started[beam]
	local start = if last and last[target] then last[target] else current.now
	local hits = current.started[beam]
	if not hits then
		hits = {}
		current.started[beam] = hits
	end
	hits[target] = start
	if not exposed or current.now - start < seconds then
		return false
	end
	current.resolved[target] = true
	return true
end

return BeamHold
