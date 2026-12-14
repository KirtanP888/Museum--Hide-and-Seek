--!strict
-- Draws every player's lobby emote (the character attribute "Emote", set by LobbyCosmetics).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Emotes = require(ReplicatedStorage:WaitForChild("Emotes"))

local started: { [Model]: number } = {}

RunService.PreSimulation:Connect(function()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if not character then
			continue
		end
		local move = character:GetAttribute("Emote")
		if not move and not started[character] then
			continue
		end
		started[character] = started[character] or os.clock()
		local joints = if move then Emotes.Joints(move :: string, os.clock() - started[character]) else {}
		for _, joint in character:GetDescendants() do
			if joint:IsA("AnimationConstraint") or joint:IsA("Motor6D") then
				local turn = joints and joints[joint.Name]
				if turn then
					joint.Transform = turn
				end
			end
		end
		if not move then
			started[character] = nil
		end
	end
end)
