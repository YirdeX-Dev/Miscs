--// YX_Loader.lua —— 一键加载：先挂流光模块，再跑美化补丁
local Library = getgenv().YX_Library or getgenv().Library
if not Library then warn("[YX] Library 未找到") return end

do
--// ============================================================
--//  YX_TextShine —— 从原版 Library.lua 抽取的流光文本模块
--//  来源：MakeBlackWhiteGradient(315行) / Title(12082-12108行)
--//        Footer(12292-12314行) / Timer(11546-11570行)
--// ============================================================
local RunSvc = game:GetService("RunService")
local Library = getgenv().YX_Library or getgenv().Library

--// 原版配色常量（一字未改）
local BWWhite = Color3.fromRGB(255, 255, 255)
local BWGray  = Color3.fromRGB(160, 160, 160)
local BWBlack = Color3.fromRGB(20, 20, 20)

local function MakeBlackWhiteGradient(Shift)
	local t = Shift % 1
	local Wave1 = (math.sin(t * math.pi * 2) + 1) * 0.5
	local Wave2 = (math.sin(t * math.pi * 2 + 1.6) + 1) * 0.5
	local Wave3 = (math.sin(t * math.pi * 2 + 3.2) + 1) * 0.5
	local Wave4 = (math.sin(t * math.pi * 2 + 4.8) + 1) * 0.5
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, BWBlack:Lerp(BWWhite, Wave1)),
		ColorSequenceKeypoint.new(0.33, BWGray:Lerp(BWBlack, Wave2)),
		ColorSequenceKeypoint.new(0.66, BWBlack:Lerp(BWWhite, Wave3)),
		ColorSequenceKeypoint.new(1, BWWhite:Lerp(BWBlack, Wave4)),
	})
end

--// 三种原版预设，参数照抄
local PRESETS = {
	Title  = { Speed = 0.25, OffsetSweep = false, Swing = 0 },
	Footer = { Speed = 0.28, OffsetSweep = true,  Swing = 16, SwingSpeed = 0.85 },
	Timer  = { Speed = 0.35, OffsetSweep = false, Swing = 0 },
}

local Shines = setmetatable({}, { __mode = "k" }) -- [gui] = { grad=, conn= }
local ModelByName = setmetatable({}, { __mode = "v" })

local function IsShineName(gradeName)
	return gradeName == "YX_ShineGrad"
end

--// 判断该 gui 是否已被流光接管（补丁层要据此跳过填充渐变）
function Library.IsShineTarget(gui)
	if typeof(gui) ~= "Instance" then return false end
	if Shines[gui] then return true end
	if gui:FindFirstChild("YX_ShineGrad") then return true end
	return false
end

--// 挂流光。preset 可传 PRESETS 的 key，也可直接传表
function Library.MakeTextShine(gui, preset)
	if typeof(gui) ~= "Instance" or not gui:IsA("TextLabel") and not gui:IsA("TextButton") and not gui:IsA("ImageLabel") then
		return
	end

	local cfg
	if type(preset) == "string" then
		cfg = PRESETS[preset]
	else
		cfg = preset
	end
	cfg = cfg or PRESETS.Title

	--// 已有就复用，别重复挂
	local grad = gui:FindFirstChild("YX_ShineGrad")
	if not grad then
		grad = Instance.new("UIGradient")
		grad.Name = "YX_ShineGrad"
		grad.Rotation = 0
		grad.Offset = Vector2.zero
		grad.Parent = gui
	end
	grad.Color = MakeBlackWhiteGradient(0)

	local entry = Shines[gui]
	if not entry then
		entry = {}
		Shines[gui] = entry
	end
	entry.grad = grad
	entry.cfg = cfg

	if entry.conn and entry.conn.Connected then return end

	entry.conn = RunSvc.RenderStepped:Connect(function()
		if Library.Unloaded then
			if entry.conn then entry.conn:Disconnect() entry.conn = nil end
			Shines[gui] = nil
			return
		end
		if not gui or not gui.Parent then
			Shines[gui] = nil
			if entry.conn then entry.conn:Disconnect() entry.conn = nil end
			return
		end

		local Clock = os.clock()
		--// 原版：每帧强制把文字设白，让渐变当遮罩显示
		if gui:IsA("TextLabel") or gui:IsA("TextButton") then
			gui.TextColor3 = Color3.new(1, 1, 1)
		elseif gui:IsA("ImageLabel") then
			gui.ImageColor3 = Color3.new(1, 1, 1)
		end

		grad.Color = MakeBlackWhiteGradient((Clock * cfg.Speed) % 1)

		if cfg.OffsetSweep then
			grad.Offset = Vector2.new((Clock * cfg.Speed) % 2 - 1, 0)
		end
		if cfg.Swing and cfg.Swing > 0 then
			grad.Rotation = math.sin(Clock * (cfg.SwingSpeed or 0.85)) * cfg.Swing
		end
	end)

	--// 登记给补丁层查表
	if Library.Registry then
		Library.Registry[grad] = Library.Registry[grad] or {}
	end
	return grad
end

--// 解除某一个 gui 的流光
function Library.RemoveTextShine(gui)
	local entry = Shines[gui]
	if entry then
		if entry.conn then entry.conn:Disconnect() end
		Shines[gui] = nil
	end
	local grad = gui and gui:FindFirstChild("YX_ShineGrad")
	if grad then grad:Destroy() end
end

Library.YXMakeBlackWhiteGradient = MakeBlackWhiteGradient
Library.YXShinePresets = PRESETS

--// ============================================================
--//  自动给原版三处套用（跑在 ScreenGui 就绪后）
--// ============================================================
task.spawn(function()
	for _ = 1, 50 do
		if Library.ScreenGui and Library.Window then break end
		task.wait(0.1)
	end
	task.wait(0.5)
	if not Library.ScreenGui then return end

	local function FindDeepByName(root, name)
		for _, d in ipairs(root:GetDescendants()) do
			if d.Name == name then return d end
		end
	end

	local function applyShines()
		--// 1. 窗口标题
		local TitleLabel
		if Library.Window and Library.Window.WindowTitle then
			TitleLabel = Library.Window.WindowTitle
		else
			for _, d in ipairs(Library.ScreenGui:GetDescendants()) do
				if d:IsA("TextLabel") and d.TextSize == 20
					and d.TextXAlignment == Enum.TextXAlignment.Left
					and d.TextYAlignment == Enum.TextYAlignment.Center
					and d.BackgroundTransparency == 1 then
					TitleLabel = d
					break
				end
			end
		end
		if TitleLabel then
			Library.MakeTextShine(TitleLabel, "Title")
		end

		--// 2. 底栏 Footer
		local FooterLabel
		if Library.Window and Library.Window.FooterLabel then
			FooterLabel = Library.Window.FooterLabel
		else
			for _, d in ipairs(Library.ScreenGui:GetDescendants()) do
				if d:IsA("TextLabel") and d.TextSize == 14
					and d.TextTransparency == 0.5
					and d.BackgroundTransparency == 1 then
					FooterLabel = d
					break
				end
			end
		end
		if FooterLabel then
			Library.MakeTextShine(FooterLabel, "Footer")
		end

		--// 3. 通知计时条
		for _, d in ipairs(Library.ScreenGui:GetDescendants()) do
			if d:IsA("Frame") and d.Size == UDim2.new(1, 0, 0, 2)
				and d.Parent and d.Parent.Name == "TimerHolder" then
				Library.MakeTextShine(d, "Timer")
			end
		end
	end

	applyShines()

	--// 新生成的通知也要有流光
	Library.ScreenGui.DescendantAdded:Connect(function(inst)
		task.defer(function()
			if not inst.Parent then return end
			if inst:IsA("Frame") and inst.Size == UDim2.new(1, 0, 0, 2)
				and inst.Parent.Name == "TimerHolder" then
				Library.MakeTextShine(inst, "Timer")
			end
		end)
	end)
end)

return true

end

do
local RunSvc = game:GetService("RunService")
local Library = getgenv().YX_Library or getgenv().Library

--// 叠加层厚度：1
local YXStrokeThickness = 1

local YXFillTop = Color3.fromRGB(150, 150, 150)
local YXFillBottom = Color3.fromRGB(255, 255, 255)

local function MakeVerticalFill()
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, YXFillTop),
		ColorSequenceKeypoint.new(1, YXFillBottom),
	})
end

local function MakeTabBorderGradient()
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(18, 18, 18)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
	})
end

local BorderGrads = Library.__YXBorderGrads
if not BorderGrads then
	BorderGrads = setmetatable({}, { __mode = "k" })
	Library.__YXBorderGrads = BorderGrads
end

--// 判断是否被流光接管（原版 YX_ShineGrad 或任何非本补丁命名的 UIGradient）
local function IsShineOwned(gui)
	if Library.IsShineTarget and Library.IsShineTarget(gui) then return true end
	if not gui then return false end
	for _, child in ipairs(gui:GetChildren()) do
		if child:IsA("UIGradient") and child.Name ~= "YX_FillGrad" then
			return true
		end
	end
	return false
end

--// 兼容旧接口名
local HasForeignGradient = IsShineOwned

local function ApplyFillGradient(gui, top)
	if not gui then return end
	--// 已被流光/原版渐变接管，绝不覆盖
	if IsShineOwned(gui) then return end

	local g = gui:FindFirstChild("YX_FillGrad")
	if not g then
		g = Instance.new("UIGradient")
		g.Name = "YX_FillGrad"
		g.Rotation = 90
		g.Parent = gui
	end
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top or YXFillTop),
		ColorSequenceKeypoint.new(1, YXFillBottom),
	})
	--// 文本类不做遮罩，避免把文字糊死
	if gui:IsA("TextLabel") or gui:IsA("TextButton") or gui:IsA("TextBox") then
		g.Enabled = false
	end
end

local function ForceWhiteStroke(stroke, thickness)
	if not stroke then return end
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Thickness = thickness or YXStrokeThickness
	local reg = Library.Registry
	if reg and reg[stroke] then
		pcall(function()
			reg[stroke].Color = function()
				return Color3.new(1, 1, 1)
			end
		end)
	end
end

local function StyleTabButton(TabButton)
	if typeof(TabButton) ~= "Instance" or not TabButton.Parent then return end

	local BorderStroke = TabButton:FindFirstChild("YX_TabBorder")
	if not BorderStroke then
		BorderStroke = Instance.new("UIStroke")
		BorderStroke.Name = "YX_TabBorder"
		BorderStroke.Parent = TabButton
	end
	BorderStroke.Color = Color3.fromRGB(255, 255, 255)
	BorderStroke.Thickness = YXStrokeThickness
	BorderStroke.Transparency = 0.35
	BorderStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local BorderGrad = BorderStroke:FindFirstChild("YX_TabBorderGrad")
	if not BorderGrad then
		BorderGrad = Instance.new("UIGradient")
		BorderGrad.Name = "YX_TabBorderGrad"
		BorderGrad.Parent = BorderStroke
	end
	BorderGrad.Color = MakeTabBorderGradient()
	BorderGrads[BorderGrad] = true

	ApplyFillGradient(TabButton)
end

local function BeautifyComponent(inst)
	if typeof(inst) ~= "Instance" or not inst:IsA("GuiObject") then return end
	--// 流光目标整体跳过
	if IsShineOwned(inst) then return end

	if inst:IsA("TextButton")
		and inst.Name == "Main"
		and inst.Parent == Library.ScreenGui
		and inst:FindFirstChildOfClass("UIStroke")
		and inst:FindFirstChildOfClass("UICorner") then
		ApplyFillGradient(inst, Color3.fromRGB(0, 0, 0))
		local stroke = inst:FindFirstChildOfClass("UIStroke")
		ForceWhiteStroke(stroke, YXStrokeThickness)
		local bg = stroke:FindFirstChild("YX_BorderGrad")
		if not bg then
			bg = Instance.new("UIGradient")
			bg.Name = "YX_BorderGrad"
			bg.Parent = stroke
		end
		bg.Color = MakeTabBorderGradient()
		BorderGrads[bg] = true
		return
	end

	if inst:IsA("TextLabel")
		and inst.AutomaticSize == Enum.AutomaticSize.XY
		and inst:FindFirstChildOfClass("UICorner")
		and inst:FindFirstChildOfClass("UIStroke") then
		ApplyFillGradient(inst, Color3.fromRGB(0, 0, 0))
		local stroke = inst:FindFirstChildOfClass("UIStroke")
		ForceWhiteStroke(stroke, YXStrokeThickness)
		local bg = stroke:FindFirstChild("YX_BorderGrad")
		if not bg then
			bg = Instance.new("UIGradient")
			bg.Name = "YX_BorderGrad"
			bg.Parent = stroke
		end
		bg.Color = MakeTabBorderGradient()
		BorderGrads[bg] = true
		return
	end

	if (inst:IsA("TextButton") or inst:IsA("TextBox"))
		and inst:FindFirstChildOfClass("UIStroke")
		and inst:FindFirstChildOfClass("UICorner") then
		ApplyFillGradient(inst)
		return
	end

	if inst:IsA("Frame")
		and inst.AutomaticSize == Enum.AutomaticSize.Y
		and inst:FindFirstChildOfClass("UICorner")
		and inst:FindFirstChildOfClass("UIStroke")
		and inst.Parent
		and inst.Parent:IsA("Frame")
		and inst.Parent.BackgroundTransparency == 1 then
		ApplyFillGradient(inst)
		return
	end

	if inst:IsA("Frame") then
		local corner = inst:FindFirstChildOfClass("UICorner")
		if corner and corner.CornerRadius.Scale == 1
			and inst:FindFirstChildOfClass("UIStroke")
			and inst:FindFirstChildOfClass("UIPadding")
			and inst.Size.Y.Offset > 0
			and math.abs((inst.Size.X.Offset / inst.Size.Y.Offset) - (32 / 18)) < 0.25 then
			ApplyFillGradient(inst)
			return
		end

		if inst.SizeConstraint == Enum.SizeConstraint.RelativeYY
			and inst:FindFirstChildOfClass("UICorner")
			and inst:FindFirstChildOfClass("UIStroke")
			and inst:FindFirstChildOfClass("ImageLabel") then
			ApplyFillGradient(inst, Color3.fromRGB(40, 40, 40))
			return
		end

		if inst.Size.Y.Offset == 2
			and inst.BackgroundTransparency == 0
			and not inst:FindFirstChild("YX_DividerGrad") then
			local g = Instance.new("UIGradient")
			g.Name = "YX_DividerGrad"
			g.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.2, 0.5),
				NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(0.8, 0.5),
				NumberSequenceKeypoint.new(1, 1),
			})
			g.Parent = inst
		end
	end
end

local function EnsureBorderAnimation()
	local conn = Library.__YXBorderAnimConn
	if conn and conn.Connected then return end
	Library.__YXBorderAnimConn = RunSvc.RenderStepped:Connect(function()
		if Library.Unloaded then
			local c = Library.__YXBorderAnimConn
			if c then c:Disconnect() end
			Library.__YXBorderAnimConn = nil
			return
		end
		local grads = Library.__YXBorderGrads
		if not grads then return end
		local rot = (tick() * 60) % 360
		for grad in pairs(grads) do
			if grad.Parent then
				grad.Rotation = rot
			else
				grads[grad] = nil
			end
		end
	end)
end

local function stripAllBeauty()
	pcall(function()
		local c = Library.__YXBorderAnimConn
		if c then c:Disconnect() end
		Library.__YXBorderAnimConn = nil
	end)
	pcall(function()
		if not Library.ScreenGui then return end
		for _, d in ipairs(Library.ScreenGui:GetDescendants()) do
			if d.Name == "YX_FillGrad" or d.Name == "YX_BorderGrad"
				or d.Name == "YX_DividerGrad" or d.Name == "YX_TabBorder"
				or d.Name == "YX_TabBorderGrad" then
				d:Destroy()
			end
		end
	end)
	pcall(function()
		if Library.__YXBorderGrads then table.clear(Library.__YXBorderGrads) end
	end)
end

task.spawn(function()
	for _ = 1, 50 do
		if Library.ScreenGui then break end
		task.wait(0.1)
	end
	task.wait(0.5)
	if not Library.ScreenGui then return end

	local function applyAll()
		for _, tab in pairs(Library.Tabs or {}) do
			if type(tab) == "table" and tab.Button then
				pcall(StyleTabButton, tab.Button)
			end
		end
		for _, d in ipairs(Library.ScreenGui:GetDescendants()) do
			if d:IsA("TextButton")
				and d.Size.Y.Offset == 40
				and d.Parent
				and d.Parent:IsA("ScrollingFrame") then
				pcall(StyleTabButton, d)
			end
		end
		for _, d in ipairs(Library.ScreenGui:GetDescendants()) do
			pcall(BeautifyComponent, d)
		end
	end
	applyAll()
	EnsureBorderAnimation()

	Library.ScreenGui.DescendantAdded:Connect(function(inst)
		task.defer(function()
			if getgenv().YX_BeautyEnabled == false then return end
			pcall(BeautifyComponent, inst)
			if inst:IsA("TextButton") and inst.Size.Y.Offset == 40 then
				pcall(StyleTabButton, inst)
			end
		end)
	end)

	while true do
		task.wait(3)
		if Library.Unloaded then break end
		if getgenv().YX_BeautyEnabled == false then
			pcall(stripAllBeauty)
		else
			pcall(EnsureBorderAnimation)
			pcall(applyAll)
		end
	end
end)

end
