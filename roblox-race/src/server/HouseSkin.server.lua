--!strict
-- 3D 집 모델로 바꾸기 (선택)
-- Studio에서 Blender 등으로 만든 집 모델을 가져와(3D 가져오기) ReplicatedStorage 안
-- "HouseModels" 폴더에 넣어 두면, 게임이 시작될 때 길 건너 블록 집(RowHouseModel)을
-- 그 모델들로 돌아가며 바꿔요. 모델이 없으면 아무 일도 안 해요.
--  - 모델의 앞면(길 쪽)이 모델의 정면(-Z, LookVector)이 되게 만들어 주세요.
--  - 크기는 자동으로 집 자리 폭·높이에 맞춰요.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = ReplicatedStorage:FindFirstChild("HouseModels")
if not folder then
	return
end
local variants: { Model } = {}
for _, m in folder:GetChildren() do
	if m:IsA("Model") then
		table.insert(variants, m)
	end
end
if #variants == 0 then
	return
end

local course = workspace:WaitForChild("Course", 30)
if not course then
	return
end

local swapped = 0
for _, house in course:GetDescendants() do
	if house:IsA("Model") and house.Name == "RowHouseModel" and house.PrimaryPart then
		local w = house:GetAttribute("Width")
		local h = house:GetAttribute("Height")
		local v = house:GetAttribute("Variant")
		if typeof(w) == "number" and typeof(h) == "number" then
			local idx = (if typeof(v) == "number" then v else 1) % #variants + 1
			local clone = variants[idx]:Clone()
			local _, size = clone:GetBoundingBox()
			-- 폭에 맞추되 높이 차이도 반영 (너무 납작/길쭉하지 않게 평균)
			local scale = ((w / math.max(size.X, 0.1)) + (h / math.max(size.Y, 0.1))) / 2
			clone:ScaleTo(clone:GetScale() * scale)
			local body = house.PrimaryPart :: BasePart
			local bottom = body.CFrame * CFrame.new(0, -body.Size.Y / 2, 0)
			-- 경계 상자 가운데를 집 자리에 맞춰요 (모델의 기준점이 어디든 상관없게)
			local boxCF, newSize = clone:GetBoundingBox()
			local rel = boxCF:ToObjectSpace(clone:GetPivot())
			clone:PivotTo(bottom * CFrame.new(0, newSize.Y / 2, 0) * rel)
			for _, d in clone:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanTouch = false
					d.CanQuery = false
				end
			end
			clone.Name = "RowHouseMesh"
			clone.Parent = house.Parent
			house:Destroy()
			swapped += 1
		end
	end
end
print(string.format("[스노우 루프 레이스] 3D 집 모델 %d채로 바꿨어요", swapped))
