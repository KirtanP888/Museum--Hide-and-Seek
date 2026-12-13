--!strict
-- The Smoke Bomb's clouds, which are parts tagged "SmokeCloud". A guard standing in one sees nothing (their beam catches
-- nobody, they can't accuse, and SmokeClient fogs their screen), and a thief in one is hidden from motion sensors.

local CollectionService = game:GetService("CollectionService")

local TAG = "SmokeCloud"

local SmokeService = {}
SmokeService.TAG = TAG

function SmokeService.covers(position: Vector3): boolean
	for _, cloud in CollectionService:GetTagged(TAG) do
		if cloud:IsA("BasePart") and (position - cloud.Position).Magnitude <= cloud.Size.X / 2 then
			return true
		end
	end
	return false
end

return SmokeService
