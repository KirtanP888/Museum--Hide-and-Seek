--!strict
-- Rotates the special exhibitions. ReplicatedStorage.Exhibits keeps all of them built; one at a time moves onto each of
-- the museum's stages (tag "ExhibitBay") and back again, so nothing is loaded or destroyed while the game runs.
-- What replicates, for ExhibitClient: the stage's attributes "Exhibit" (its id) and "Closed" (the curtain is down), and
-- workspace "NextExhibitsAt" (server time of the next change). Workspace "ExhibitInterval" overrides INTERVAL.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ExhibitCatalogue = require(ReplicatedStorage.ExhibitCatalogue)
local ThiefController = require(ReplicatedStorage.ThiefController)

local INTERVAL = 120 -- seconds each set of exhibits stays
local CURTAIN_TIME = 3 -- seconds the curtain takes to fall; ExhibitClient matches it
local DARK_TIME = 1 -- seconds behind the curtain, so the new exhibit has reached everyone before it rises
local STAGE_RADIUS, STAGE_HEIGHT = 19, 24
local EDGE_RADIUS = 21 -- where anyone still on the stage ends up

local ExhibitService = {}

local pool = ReplicatedStorage:WaitForChild("Exhibits") :: Folder
local rng = Random.new()
local queue: { string } = {} -- exhibits still to come in this cycle

-- The next ids to show. A cycle shows every exhibit once, and never one that is on display already.
local function draw(count: number, showing: { [string]: boolean }): { string }
	if #queue < count then
		local fresh, rest = {}, {}
		for _, exhibit in ExhibitCatalogue do
			if not table.find(queue, exhibit.Id) then
				table.insert(if showing[exhibit.Id] then rest else fresh, exhibit.Id)
			end
		end
		rng:Shuffle(fresh)
		while #queue < count do
			table.insert(queue, table.remove(fresh) :: string)
		end
		table.move(fresh, 1, #fresh, #rest + 1, rest)
		rng:Shuffle(rest)
		table.move(rest, 1, #rest, #queue + 1, queue)
	end
	local drawn = table.move(queue, 1, count, 1, {})
	queue = table.move(queue, count + 1, #queue, 1, {})
	return drawn
end

local function clearStage(bay: Model)
	local pivot = bay:GetPivot()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local offset = if root then pivot:PointToObjectSpace(root.Position) else Vector3.one * math.huge
		local flat = offset * Vector3.new(1, 0, 1)
		if character and flat.Magnitude < STAGE_RADIUS and offset.Y > -2 and offset.Y < STAGE_HEIGHT then
			local direction = if flat.Magnitude > 0.1 then flat.Unit else Vector3.zAxis
			local edge = pivot:PointToWorldSpace(direction * EDGE_RADIUS + Vector3.yAxis * 3.5)
			character:PivotTo(CFrame.lookAlong(edge, pivot:VectorToWorldSpace(direction)))
		end
	end
end

local function show(bay: Model, id: string)
	local old = bay:FindFirstChild(bay:GetAttribute("Exhibit") or "")
	if old then
		ThiefController.Release(old)
		old.Parent = pool
	end
	clearStage(bay)
	local model = pool:FindFirstChild(id) :: Model
	model:PivotTo(bay:GetPivot())
	model.Parent = bay
	bay:SetAttribute("Exhibit", id)
end

local function rotate(bays: { Model }, curtain: boolean)
	local showing = {}
	for _, bay in bays do
		showing[bay:GetAttribute("Exhibit") or ""] = true
		bay:SetAttribute("Closed", true)
	end
	if curtain then
		task.wait(CURTAIN_TIME)
	end
	local ids = draw(#bays, showing)
	for i, bay in bays do
		show(bay, ids[i])
		task.wait() -- one exhibit a frame
	end
	task.wait(DARK_TIME)
	for _, bay in bays do
		bay:SetAttribute("Closed", false)
	end
end

function ExhibitService.Start()
	for _, exhibit in ExhibitCatalogue do
		assert(
			pool:FindFirstChild(exhibit.Id),
			`ReplicatedStorage.Exhibits.{exhibit.Id} is missing: run studio/museum/Build`
		)
	end
	local bays = CollectionService:GetTagged("ExhibitBay") :: { any }
	task.spawn(function()
		rotate(bays, false)
		while true do
			local nextAt = workspace:GetServerTimeNow() + (workspace:GetAttribute("ExhibitInterval") or INTERVAL)
			workspace:SetAttribute("NextExhibitsAt", nextAt)
			task.wait(nextAt - workspace:GetServerTimeNow())
			rotate(bays, true)
		end
	end)
end

return ExhibitService
