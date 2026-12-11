--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ThiefController = require(ReplicatedStorage:WaitForChild("ThiefController"))

ThiefController.StartClient()
