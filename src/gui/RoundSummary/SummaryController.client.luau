--!strict
-- The end-of-round page, over the whole screen in the winning side's colour: who won and why, whether you won, how you
-- did and the Gems you earned, then what each thief and guard did and the round's awards.
-- The server sends it once as JSON in the workspace attribute "RoundSummary" and clears it when the next round starts.
-- It shows during PostGame only, after the reveal of the hiding places if there is one (RevealClient sets the player
-- attribute "Revealing"), and the close button hides it until the next round ends.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local gui = script.Parent :: ScreenGui
local Keys = require(ReplicatedStorage:WaitForChild("Keys"))
local SoundBank = require(ReplicatedStorage:WaitForChild("SoundBank"))
local localPlayer = Players.LocalPlayer

local CONFIG = {
	Width = 460, -- of the column of text, at most (it is 90% of a narrow phone screen)
	ListHeight = 0.55, -- of the screen: the lists scroll past this
	RestHeight = 360, -- what the rest of the page takes, so the lists also leave room for it on a short screen
	ThievesColor = Color3.fromRGB(110, 190, 255),
	GuardsColor = Color3.fromRGB(255, 208, 108),
	WinColor = Color3.fromRGB(90, 230, 120),
	LoseColor = Color3.fromRGB(255, 80, 80),
	TextColor = Color3.fromRGB(255, 247, 224), -- cream, as in the shop
	DimColor = Color3.fromRGB(172, 186, 206),
	CardColor = Color3.fromRGB(15, 34, 52), -- sapphire felt
	ListColor = Color3.fromRGB(24, 52, 79),
	BrassColor = Color3.fromRGB(255, 208, 108),
	CloseColor = Color3.fromRGB(12, 123, 95),
	GemColor = Color3.fromRGB(120, 215, 255),
	ThievesPage = Color3.fromRGB(10, 22, 40),
	GuardsPage = Color3.fromRGB(38, 26, 10),
	DrawPage = Color3.fromRGB(20, 22, 28),
	AwardColor = "#e0a36a",
}

local page = Instance.new("Frame")
page.Size = UDim2.fromScale(1, 1)
page.BackgroundTransparency = 0.08
page.BorderSizePixel = 0
page.Active = true -- clicks and taps don't go through to the game
page.Parent = gui

local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.fromScale(0.9, 0)
card.BackgroundColor3 = CONFIG.CardColor
card.BackgroundTransparency = 0.03
card.Parent = page
local cardCorner = Instance.new("UICorner")
cardCorner.CornerRadius = UDim.new(0, 12)
cardCorner.Parent = card
local cardRule = Instance.new("UIStroke")
cardRule.Color = CONFIG.BrassColor
cardRule.Thickness = 2
cardRule.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
cardRule.Parent = card
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(CONFIG.Width, math.huge)
limit.Parent = card
local padding = Instance.new("UIPadding")
padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 16), UDim.new(0, 16)
padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 18), UDim.new(0, 18)
padding.Parent = card
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = card
-- Sized from the content: automatic sizing left out the padding, so the close button hung off the bottom
layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	card.Size = UDim2.new(0.9, 0, 0, layout.AbsoluteContentSize.Y + 32)
end)

-- "Larger text" enlarges the reading text only: the big headings would push the page off a phone screen.
local function textSize(base: number): number
	return if base < 24 then base * Keys.TextScale() else base
end

local function createText(parent: Instance, order: number, size: number, font: Enum.Font): TextLabel
	local label = Instance.new("TextLabel")
	label.LayoutOrder = order
	label.Size = UDim2.fromScale(1, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.BackgroundTransparency = 1
	label.Font = font
	label.TextSize = textSize(size)
	label:SetAttribute("BaseTextSize", size)
	label.TextColor3 = CONFIG.TextColor
	label.TextWrapped = true
	label.RichText = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

local function createCentred(order: number, size: number, font: Enum.Font): TextLabel
	local label = createText(card, order, size, font)
	label.TextXAlignment = Enum.TextXAlignment.Center
	return label
end

local headline = createCentred(0, 54, Enum.Font.GothamBlack) -- "THIEVES WIN", "GUARDS WIN" or "DRAW"
local verdict = createCentred(1, 30, Enum.Font.GothamBlack) -- "YOU WIN" or "YOU LOSE"
local reason = createCentred(2, 17, Enum.Font.Gotham)
local own = createCentred(3, 17, Enum.Font.GothamMedium) -- how you did
local gems = createCentred(4, 24, Enum.Font.GothamBold)
gems.TextColor3 = CONFIG.GemColor
local duration = createCentred(5, 14, Enum.Font.Gotham)
duration.TextColor3 = CONFIG.DimColor

-- A brass rule between the headline block and the lists
local rule = Instance.new("Frame")
rule.LayoutOrder = 6
rule.Size = UDim2.new(1, 0, 0, 2)
rule.BackgroundColor3 = CONFIG.BrassColor
rule.BorderSizePixel = 0
rule.Parent = card

local list = Instance.new("ScrollingFrame")
list.LayoutOrder = 7
list.Size = UDim2.fromScale(1, 0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.ScrollBarThickness = 4
list.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar -- so the bar doesn't cover the text
list.BackgroundColor3 = CONFIG.ListColor
list.BorderSizePixel = 0
list.Parent = card
local listCorner = Instance.new("UICorner")
listCorner.CornerRadius = UDim.new(0, 8)
listCorner.Parent = list
local listPadding = Instance.new("UIPadding")
listPadding.PaddingTop, listPadding.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
listPadding.PaddingLeft, listPadding.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
listPadding.Parent = list
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 3)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list
-- Sized by hand, since automatic sizing ignores a size limit: a long list scrolls and the card stays on screen
local listMax = 0
local function sizeList()
	list.Size = UDim2.new(1, 0, 0, math.min(listLayout.AbsoluteContentSize.Y + 12, listMax))
end
listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(sizeList)

local close = Instance.new("TextButton")
close.LayoutOrder = 8
close.Size = UDim2.new(1, 0, 0, 44) -- tall enough for a thumb
close.BackgroundColor3 = CONFIG.CloseColor
close.Font = Enum.Font.GothamBold
close.TextSize = 18
close.TextColor3 = Color3.new(1, 1, 1)
close.Text = "Close"
close.Parent = card
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)
local closeRule = Instance.new("UIStroke")
closeRule.Color = CONFIG.BrassColor
closeRule.Thickness = 1
closeRule.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
closeRule.Parent = close

localPlayer:GetAttributeChangedSignal("LargeText"):Connect(function()
	for _, label in card:GetDescendants() do
		local size = label:GetAttribute("BaseTextSize")
		if label:IsA("TextLabel") and size then
			label.TextSize = textSize(size)
		end
	end
end)

-- Display names are typed by players, so their markup characters are escaped.
local function escape(text: string): string
	return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function formatTime(seconds: number): string
	seconds = math.floor(seconds)
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function plural(count: number, word: string): string
	return `{count} {word}{if count == 1 then "" else "s"}`
end

local order = 0
local function addLine(text: string, bold: boolean?, color: Color3?)
	order += 1
	local label = createText(list, order, 15, if bold then Enum.Font.GothamBold else Enum.Font.Gotham)
	label.Text = text
	if color then
		label.TextColor3 = color
	end
end

-- The side this player was on this round. Teams are cleared as the round ends (and when a thief is caught), so it is
-- remembered from when it was given.
local side: string? = nil
local function rememberSide()
	if localPlayer.Team then
		side = localPlayer.Team.Name
	end
end
localPlayer:GetPropertyChangedSignal("Team"):Connect(rememberSide)
rememberSide()

local function thiefResult(thief: any): string
	if thief.caughtAt then
		local by = if thief.caughtBy then ` by {escape(thief.caughtBy)}` else ""
		local result = `caught after {formatTime(thief.caughtAt)}{by}`
		if thief.artifacts > 0 then
			result ..= `, {plural(thief.artifacts, "artifact")} got out first`
		end
		return result
	elseif thief.artifacts > 0 then
		return `escaped with {plural(thief.artifacts, "artifact")}`
	end
	return "still free"
end

local function guardResult(guard: any): string
	return if guard.catches == 1 then "1 catch" else `{guard.catches} catches`
end

-- The Gems line: the amount, with the wins in a row and a new best when there are any (T188)
local function gemLine(amount: number): string
	local line = `💎 +{amount} Gems`
	local extras = {}
	local streak = localPlayer:GetAttribute("WinStreak") or 0
	if streak >= 2 then
		table.insert(extras, `🔥 {streak} in a row`)
	end
	if localPlayer:GetAttribute("NewBest") then
		table.insert(extras, "⭐ NEW BEST")
	end
	if #extras > 0 then
		line ..= `\n{table.concat(extras, "   ")}` -- a second line, so a phone never wraps it in the middle
	end
	return line
end

local function fill(summary: any)
	for _, child in list:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	order = 0
	local camera = workspace.CurrentCamera
	-- The gui is shorter than the screen by the top bar
	local height = if gui.AbsoluteSize.Y > 0 then gui.AbsoluteSize.Y elseif camera then camera.ViewportSize.Y else 600
	listMax = math.max(40, math.min(height * CONFIG.ListHeight, height - CONFIG.RestHeight))

	if summary.draw then
		headline.Text = "DRAW"
		headline.TextColor3 = CONFIG.TextColor
		page.BackgroundColor3 = CONFIG.DrawPage
	else
		local thieves = summary.winner == "Thieves"
		headline.Text = if thieves then "THIEVES WIN" else "GUARDS WIN"
		headline.TextColor3 = if thieves then CONFIG.ThievesColor else CONFIG.GuardsColor
		page.BackgroundColor3 = if thieves then CONFIG.ThievesPage else CONFIG.GuardsPage
	end
	-- Someone who joined during the round had no side, so they only see who won.
	verdict.Visible = side ~= nil
	if summary.draw then
		verdict.Text = "Nobody wins this one"
		verdict.TextColor3 = CONFIG.DimColor
	elseif side then
		local won = side == summary.winner
		verdict.Text = if won then "YOU WIN!" else "YOU LOSE"
		verdict.TextColor3 = if won then CONFIG.WinColor else CONFIG.LoseColor
	end
	reason.Text = if summary.draw
		then "Everyone left before the round was over."
		elseif summary.early then `Ended early, no win bonus. {escape(summary.reason)}`
		else escape(summary.reason)
	local mine: string? = nil
	for _, thief in summary.thieves do
		if thief.userId == localPlayer.UserId then
			mine = thiefResult(thief)
		end
	end
	for _, guard in summary.guards do
		if guard.userId == localPlayer.UserId then
			mine = guardResult(guard)
		end
	end
	own.Visible = mine ~= nil
	own.Text = `You: {mine or ""}`
	local earned = localPlayer:GetAttribute("RoundCoins") -- unset in a practice round, which pays nothing
	gems.Visible = earned ~= nil
	gems.Text = gemLine(earned or 0)
	duration.Text = `Round time {formatTime(summary.seconds)}`

	addLine("THIEVES", true, CONFIG.ThievesColor)
	for _, thief in summary.thieves do
		addLine(`<b>{escape(thief.name)}</b>  {thiefResult(thief)}`)
	end
	addLine("GUARDS", true, CONFIG.GuardsColor)
	for _, guard in summary.guards do
		addLine(`<b>{escape(guard.name)}</b>  {guardResult(guard)}`)
	end
	if #summary.awards > 0 then
		addLine("HIGHLIGHTS", true, CONFIG.DimColor)
		for _, award in summary.awards do
			addLine(
				`<font color="{CONFIG.AwardColor}"><b>{award.title}</b></font>  {escape(award.name)}: {award.detail}`
			)
		end
	end
	sizeList()
end

local dismissed = false

-- The Gems count up from 0 in about a second with a few rising ticks, once per round's summary, when the card shows.
-- Closing the card ends it; a later update shows the final number at once.
local countedFor: string? = nil
local countToken = 0
local function countUp(earned: number)
	countToken += 1
	local token = countToken
	task.spawn(function()
		local steps = 8
		for step = 1, steps do
			if token ~= countToken or not gui.Enabled then
				return
			end
			gems.Text = gemLine(math.floor(earned * step / steps))
			local tick = SoundBank.PlayOnce("RewardPop", SoundService)
			tick.PlaybackSpeed = 0.9 + 0.1 * step
			task.wait(0.11)
		end
		if token == countToken then
			gems.Text = gemLine(earned)
		end
	end)
end

local function update()
	local json = workspace:GetAttribute("RoundSummary")
	local summary = nil
	if workspace:GetAttribute("RoundState") == "PostGame" and json then
		local ok, decoded = pcall(HttpService.JSONDecode, HttpService, json)
		summary = if ok and type(decoded) == "table" then decoded else nil
	end
	if summary and not dismissed then
		fill(summary)
	end
	gui.Enabled = summary ~= nil
		and not dismissed
		and not localPlayer:GetAttribute("Revealing")
		and not localPlayer:GetAttribute("Replaying")
	local earned = localPlayer:GetAttribute("RoundCoins")
	if gui.Enabled and type(json) == "string" and countedFor ~= json and earned then
		countedFor = json
		if earned > 0 then
			countUp(earned)
		end
	end
end

close.Activated:Connect(function()
	dismissed = true
	update()
end)
workspace:GetAttributeChangedSignal("RoundState"):Connect(function()
	if workspace:GetAttribute("RoundState") ~= "PostGame" then
		dismissed = false -- the next round's card shows again
	end
	if workspace:GetAttribute("RoundState") == "Intermission" then
		side = nil
	end
	update()
end)
workspace:GetAttributeChangedSignal("RoundSummary"):Connect(update)
localPlayer:GetAttributeChangedSignal("Revealing"):Connect(update)
localPlayer:GetAttributeChangedSignal("Replaying"):Connect(update) -- the final-catch replay holds the card back too
localPlayer:GetAttributeChangedSignal("RoundCoins"):Connect(update) -- paid just after the summary is sent
update()
