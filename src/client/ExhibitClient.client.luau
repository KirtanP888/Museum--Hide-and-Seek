--!strict
-- Draws the rotating exhibits ExhibitService puts on: curtains, lights and signs, and everything in the museum that turns.
-- Turning parts follow the server's clock, so every player sees the same.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ExhibitCatalogue = require(ReplicatedStorage:WaitForChild("ExhibitCatalogue"))
local MuseumPlan = require(ReplicatedStorage:WaitForChild("MuseumPlan"))

local FALL = TweenInfo.new(3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local CURTAIN_HEIGHT = 22.6 -- let down; gathered, it is as short as it was built
local SWING_PERIOD = 3
local SPIN_DISTANCE = 220 -- studs from the camera beyond which nothing turns

type Spinner = {
	part: BasePart,
	model: Model,
	center: CFrame,
	axis: Vector3,
	rest: CFrame,
	speed: number,
	swings: boolean,
}

local GOLD, GREY = "#F0C46A", "#B9B2A2"

local function getExhibit(id: string?): ExhibitCatalogue.Exhibit?
	for _, exhibit in ExhibitCatalogue do
		if exhibit.Id == id then
			return exhibit
		end
	end
	return nil
end

-- Signs ----------------------------------------------------------------------

local bays: { [string]: Model } = {}

local function getShown(bay: string): ExhibitCatalogue.Exhibit?
	return getExhibit(bays[bay] and bays[bay]:GetAttribute("Exhibit") :: string?)
end

local function writeSigns()
	for _, label in CollectionService:GetTagged("ExhibitPlaque") :: { any } do
		local exhibit = getShown(label:GetAttribute("Bay"))
		label.Text = if exhibit
			then `<font size="22" color="{GOLD}"><b>{exhibit.Name}</b></font>\n<font color="{GREY}">{exhibit.Theme}</font>\n\n{exhibit.Blurb}`
			else ""
	end
	for _, label in CollectionService:GetTagged("ExhibitBanner") :: { any } do
		local bay = label:GetAttribute("Bay")
		local exhibit = getShown(bay)
		local room = MuseumPlan.GetRoom(bay) :: MuseumPlan.Room
		label.Text = if exhibit
			then `<font size="18">NOW SHOWING</font>\n\n<b>{exhibit.Name}</b>\n\n<font size="18">{exhibit.Theme}\n\n{room.Title}</font>`
			else ""
	end
	local lines = { `<font size="40" color="{GOLD}"><b>On show now</b></font>` }
	for _, bay in MuseumPlan.Bays do
		local exhibit = getShown(bay.Id)
		local room = MuseumPlan.GetRoom(bay.Id) :: MuseumPlan.Room
		if exhibit then
			table.insert(lines, `<b>{exhibit.Name}</b>\n<font size="18" color="{GREY}">{room.Title}</font>`)
		end
	end
	for _, label in CollectionService:GetTagged("ExhibitProgramme") :: { any } do
		label.Text = table.concat(lines, "\n\n")
	end
end

-- Curtains and lights --------------------------------------------------------

local function addBay(bay: Model)
	bays[bay:GetAttribute("Bay") :: string] = bay
	local curtains = {}
	for _, child in bay:GetChildren() do
		if child.Name == "Curtain" and child:IsA("BasePart") then
			table.insert(curtains, { part = child, size = child.Size, cframe = child.CFrame })
		end
	end

	local function update()
		local closed = bay:GetAttribute("Closed") == true
		for _, curtain in curtains do
			local size = if closed then Vector3.new(curtain.size.X, CURTAIN_HEIGHT, curtain.size.Z) else curtain.size
			local drop = (size.Y - curtain.size.Y) / 2
			TweenService:Create(curtain.part, FALL, { Size = size, CFrame = curtain.cframe * CFrame.new(0, -drop, 0) })
				:Play()
		end
		local exhibit = getExhibit(bay:GetAttribute("Exhibit") :: string?)
		for _, light in bay:GetDescendants() do
			if light:IsA("SpotLight") and light:HasTag("ExhibitLight") then
				if exhibit and not closed then
					light.Color = if light.Name == "Back" then exhibit.Back else exhibit.Key
				end
				local brightness = if closed or not exhibit then 0 else exhibit.Brightness
				TweenService:Create(light, FALL, { Brightness = brightness }):Play()
			end
		end
	end

	bay:GetAttributeChangedSignal("Closed"):Connect(update)
	bay:GetAttributeChangedSignal("Exhibit"):Connect(writeSigns)
	update()
	writeSigns()
end

CollectionService:GetInstanceAddedSignal("ExhibitBay"):Connect(addBay)
for _, bay in CollectionService:GetTagged("ExhibitBay") do
	addBay(bay :: Model)
end

-- Things that turn -----------------------------------------------------------

local spinners: { Spinner } = {}

local function addSpinner(instance: Instance)
	local part = instance :: BasePart
	local center = part:GetAttribute("SpinCenter") :: Vector3
	local rest = part:GetAttribute("SpinRest") :: Vector3
	table.insert(spinners, {
		part = part,
		model = part:FindFirstAncestorOfClass("Model") :: Model,
		center = CFrame.new(center),
		axis = part:GetAttribute("SpinAxis") :: Vector3,
		rest = CFrame.new(rest - center),
		speed = math.rad(part:GetAttribute("SpinSpeed") :: number),
		swings = part:GetAttribute("SpinSwing") == true,
	})
end

CollectionService:GetInstanceAddedSignal("Spinner"):Connect(addSpinner)
for _, part in CollectionService:GetTagged("Spinner") do
	addSpinner(part)
end

RunService.PreRender:Connect(function()
	local now = workspace:GetServerTimeNow()
	local eye = workspace.CurrentCamera.CFrame.Position
	local parts, cframes = {}, {}
	for _, spinner in spinners do
		if spinner.part:IsDescendantOf(workspace) and (spinner.part.Position - eye).Magnitude < SPIN_DISTANCE then
			local angle = if spinner.swings
				then spinner.speed * math.sin(now * 2 * math.pi / SWING_PERIOD)
				else now * spinner.speed % (2 * math.pi)
			table.insert(parts, spinner.part)
			table.insert(
				cframes,
				spinner.model:GetPivot() * spinner.center * CFrame.fromAxisAngle(spinner.axis, angle) * spinner.rest
			)
		end
	end
	workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end)
