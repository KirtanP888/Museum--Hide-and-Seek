--!strict
-- Quick Hands: this player's steal and smuggle prompts fill in half the time. The server checks the hold itself
-- (ArtifactService), so this only changes what the player sees and how long they have to hold.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

local HOLD_FACTOR = 0.5 -- keep in step with QUICK_HANDS_HOLD_FACTOR in ArtifactService
local PROMPTS = { StealPrompt = true, EscapePrompt = true }

local player = Players.LocalPlayer
local fullHold: { [ProximityPrompt]: number } = {}

ProximityPromptService.PromptShown:Connect(function(prompt)
	if not PROMPTS[prompt.Name] then
		return
	end
	local full = fullHold[prompt] or prompt.HoldDuration -- the server's value, from before this script changed it
	fullHold[prompt] = full
	prompt.HoldDuration = if player:GetAttribute("ThiefPerk") == "QuickHands" then full * HOLD_FACTOR else full
end)
