--// ============================================================
--//  YX_Shine + YX_Beauty  合并版
--//  第一部分：流光文本（提取自原版 Library.lua）
--//     MakeBlackWhiteGradient  原版 315 行
--//     标题流光                原版 12082-12108 行
--//     底栏流光                原版 12292-12314 行
--//     计时条流光              原版 11546-11570 行
--//  第二部分：美化补丁（厚度默认 3.5，DraggableLabel 为 1）
--// ============================================================
local RunSvc = game:GetService("RunService")
local Library = getgenv().YX_Library or getgenv().Library

if not Library then
	warn("[YX] 未找到 Library，请先加载 UI 库")
	return
end

--// ============================================================
--//  主题色（跟随 Library.Scheme，切主题自动变）
--// ============================================================
local Theme = {}
do
	local s = Library.Scheme or {}
	Theme.Accent     = s.AccentColor     or Color3.fromRGB(125, 85, 255)
	Theme.Main       = s.MainColor       or Color3.fromRGB(25, 25, 25)
	Theme.Background = s.BackgroundColor or Color3.fromRGB(0, 0, 0)
	Theme.Outline    = s.OutlineColor    or Color3.fromRGB(40, 40, 40)
	Theme.Font       = s.FontColor       or Color3.fromRGB(255, 255, 255)
end

local function RefreshTheme()
	local s = Library.Scheme
	if not s then return end
	if s.AccentColor     then Theme.Accent     = s.AccentColor end
	if s.MainColor       then Theme.Main       = s.MainColor end
	if s.BackgroundColor then Theme.Background = s.BackgroundColor end
	if s.OutlineColor    then Theme.Outline    = s.OutlineColor end
	if s.FontColor       then Theme.Font       = s.FontColor end
end

local function Darken(c, amt)
	return c:Lerp(Color3.new(0, 0, 0), math.clamp(amt, 0, 1))
end

local function Lighten(c, amt)
	return c:Lerp(Color3.new(1, 1, 1), math.clamp(amt, 0, 1))
end

--// 填充渐变：主题深色 -> 主题亮色
local function MakeFillSequence(top)
	local From = top or Darken(Theme.Accent, 0.50)
	local To   = Lighten(Theme.Accent, 0.28)
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, From),
		ColorSequenceKeypoint.new(1, To),
	})
end

--// 边框渐变：主题亮 -> 主题底 -> 主题亮
local function MakeThemeBorderSequence()
	local Edge = Lighten(Theme.Accent, 0.55)
	local Core = Darken(Theme.Main, 0.35)
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, Edge),
		ColorSequenceKeypoint.new(0.5, Core),
		ColorSequenceKeypoint.new(1, Edge),
	})
end

--// ============================================================
--//  第一部分：流光文本
--// ============================================================
do
	--// 流光配色：跟随主题（每次调用现读 Theme，切主题即时生效）
	local function MakeBlackWhiteGradient(Shift)
		local t = Shift % 1
		local Wave1 = (math.sin(t * math.pi * 2) + 1) * 0.5
		local Wave2 = (math.sin(t * math.pi * 2 + 1.6) + 1) * 0.5
		local Wave3 = (math.sin(t * math.pi * 2 + 3.2) + 1) * 0.5
		local Wave4 = (math.sin(t * math.pi * 2 + 4.8) + 1) * 0.5
		local DarkShine  = Darken(Theme.Accent, 0.50)
		local MidShine   = Theme.Accent
		local LightShine = Lighten(Theme.Accent, 0.30)
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, DarkShine:Lerp(LightShine, Wave1)),
			ColorSequenceKeypoint.new(0.33, MidShine:Lerp(DarkShine, Wave2)),
			ColorSequenceKeypoint.new(0.66, DarkShine:Lerp(LightShine, Wave3)),
			ColorSequenceKeypoint.new(1, LightShine:Lerp(DarkShine, Wave4)),
		})
	end

	--// 原版三处预设，参数照抄
	local PRESETS = {
		Title  = { Speed = 0.25, OffsetSweep = false, Swing = 0 },
		Footer = { Speed = 0.28, OffsetSweep = true,  Swing = 16, SwingSpeed = 0.85 },
		Timer  = { Speed = 0.35, OffsetSweep = false, Swing = 0 },
	}

	local Shines = setmetatable({}, { __mode = "k" })

	--// 供美化层查询
	function Library.IsShineTarget(gui)
		if typeof(gui) ~= "Instance" then return false end
		if Shines[gui] then return true end
		return gui:FindFirstChild("YX_ShineGrad") ~= nil
	end

	function Library.MakeTextShine(gui, preset)
		if typeof(gui) ~= "Instance" then return end

		local IsText  = gui:IsA("TextLabel") or gui:IsA("TextButton")
		local IsFrame = gui:IsA("Frame")
		local IsImage = gui:IsA("ImageLabel")
		if not (IsText or IsFrame or IsImage) then return end

		local cfg
		if type(preset) == "string" then
			cfg = PRESETS[preset]
		else
			cfg = preset
		end
		cfg = cfg or PRESETS.Title

		local grad = gui:FindFirstChild("YX_ShineGrad")
		if not grad then
			grad = Instance.new("UIGradient")
			grad.Name = "YX_ShineGrad"
			grad.Parent = gui
		end
		grad.Rotation = 0
		grad.Offset = Vector2.zero
		grad.Color = MakeBlackWhiteGradient(0)

		local entry = Shines[gui]
		if not entry then
			entry = {}
			Shines[gui] = entry
		end
		entry.grad = grad
		entry.cfg = cfg

		if entry.conn and entry.conn.Connected then
			return grad
		end

		entry.conn = RunSvc.RenderStepped:Connect(function()
			if Library.Unloaded or not gui or not gui.Parent then
				if entry.conn then entry.conn:Disconnect() end
				entry.conn = nil
				Shines[gui] = nil
				return
			end

			local Clock = os.clock()

			--// 原版做法：底层刷白，让渐变当遮罩显示
			if IsText then
				gui.TextColor3 = Color3.new(1, 1, 1)
			elseif IsFrame then
				gui.BackgroundColor3 = Color3.new(1, 1, 1)
			elseif IsImage then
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

		return grad
	end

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

	--// 自动套用原版三处
	task.spawn(function()
		for _ = 1, 50 do
			if Library.ScreenGui then break end
			task.wait(0.1)
		end
		task.wait(0.5)
		if not Library.ScreenGui then return end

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

			--// 3. 通知计时条：TimerHolder -> TimerBar 里那个满尺寸填充 Frame
			for _, d in ipairs(Library.ScreenGui:GetDescendants()) do
				if d:IsA("Frame") and d.Name == "TimerHolder" then
					for _, bar in ipairs(d:GetDescendants()) do
						if bar:IsA("Frame") and bar ~= d
							and bar.Size == UDim2.new(1, 0, 0, 2) then
							local fill = bar:FindFirstChildWhichIsA("Frame", false)
							if fill then
								Library.MakeTextShine(fill, "Timer")
							end
						end
					end
				end
			end
		end

		applyShines()

		Library.ScreenGui.DescendantAdded:Connect(function(inst)
			task.defer(function()
				if not inst.Parent then return end
				--// 新通知的计时条
				if inst:IsA("Frame") then
					local p = inst.Parent
					if p and p.Name == "TimerHolder" then
						local fill = inst:FindFirstChildWhichIsA("Frame", false)
						if fill then
							Library.MakeTextShine(fill, "Timer")
						end
					end
				end
			end)
		end)
	end)
end

--// ============================================================
--//  第二部分：美化补丁
--// ============================================================
do
	--// 配色不再写死，统一走 MakeFillSequence / MakeThemeBorderSequence

	--// 默认厚度（恢复原值 3.5）
	local YXDefaultThickness = 3.5
	--// AddDraggableLabel 组件专用厚度
	local YXDraggableThickness = 1

	local function MakeTabBorderGradient()
		return MakeThemeBorderSequence()
	end

	local BorderGrads = Library.__YXBorderGrads
	if not BorderGrads then
		BorderGrads = setmetatable({}, { __mode = "k" })
		Library.__YXBorderGrads = BorderGrads
	end

	--// 识别 Library:AddDraggableLabel(...) 生成的 TextLabel
	--// 特征：TextLabel + AutomaticSize.XY + TextSize 15 + 父级 Floats
	local function IsDraggableLabel(inst)
		if typeof(inst) ~= "Instance" or not inst:IsA("TextLabel") then
			return false
		end
		if inst.AutomaticSize ~= Enum.AutomaticSize.XY then
			return false
		end
		if inst.TextSize ~= 15 then
			return false
		end
		if Library.Floats and inst.Parent == Library.Floats then
			return true
		end
		local pad = inst:FindFirstChildOfClass("UIPadding")
		if pad
			and inst:FindFirstChildOfClass("UICorner")
			and inst:FindFirstChildOfClass("UIStroke")
			and pad.PaddingTop.Offset == 6
			and pad.PaddingBottom.Offset == 6
			and pad.PaddingLeft.Offset == 12
			and pad.PaddingRight.Offset == 12 then
			return true
		end
		return false
	end

	local function GetThickness(inst)
		if IsDraggableLabel(inst) then
			return YXDraggableThickness
		end
		return YXDefaultThickness
	end

	--// 流光已接管的不再挂填充渐变
	local function IsShineOwned(gui)
		if not gui then return false end
		if Library.IsShineTarget and Library.IsShineTarget(gui) then return true end
		return gui:FindFirstChild("YX_ShineGrad") ~= nil
	end

	local function ApplyFillGradient(gui, top)
		if not gui then return end
		if IsShineOwned(gui) then return end
		local g = gui:FindFirstChild("YX_FillGrad")
		if not g then
			g = Instance.new("UIGradient")
			g.Name = "YX_FillGrad"
			g.Rotation = 90
			g.Parent = gui
		end
		g.Color = MakeFillSequence(top)
	end

	local function ForceWhiteStroke(stroke, thickness)
		if not stroke then return end
		stroke.Color = Color3.new(1, 1, 1)
		if thickness then
			stroke.Thickness = thickness
		end
		pcall(function()
			Library.Registry[stroke].Color = function()
				return Color3.new(1, 1, 1)
			end
		end)
	end

	local function StyleTabButton(TabButton)
		if typeof(TabButton) ~= "Instance" or not TabButton.Parent then return end

		local BorderStroke = TabButton:FindFirstChild("YX_TabBorder")
		if not BorderStroke then
			BorderStroke = Instance.new("UIStroke")
			BorderStroke.Name = "YX_TabBorder"
			BorderStroke.Parent = TabButton
		end
		BorderStroke.Color = Lighten(Theme.Accent, 0.62)
		BorderStroke.Thickness = GetThickness(TabButton)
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

		local Thickness = GetThickness(inst)

		if inst:IsA("TextButton")
			and inst.Name == "Main"
			and inst.Parent == Library.ScreenGui
			and inst:FindFirstChildOfClass("UIStroke")
			and inst:FindFirstChildOfClass("UICorner") then
			ApplyFillGradient(inst, Darken(Theme.Accent, 0.72))
			local stroke = inst:FindFirstChildOfClass("UIStroke")
			ForceWhiteStroke(stroke, Thickness)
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
			ApplyFillGradient(inst, Darken(Theme.Accent, 0.66))
			local stroke = inst:FindFirstChildOfClass("UIStroke")
			ForceWhiteStroke(stroke, Thickness)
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
				ApplyFillGradient(inst, Darken(Theme.Accent, 0.60))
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
			pcall(function()
				if Library.Unloaded then return end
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
		end)
	end

	local function stripAllBeauty()
		pcall(function()
			local c = Library.__YXBorderAnimConn
			if c then c:Disconnect() end
			Library.__YXBorderAnimConn = nil
		end)
		pcall(function()
			if Library.__YXBorderGrads then table.clear(Library.__YXBorderGrads) end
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
				if not inst.Parent then return end

				pcall(BeautifyComponent, inst)
				if inst:IsA("TextButton") and inst.Size.Y.Offset == 40 then
					pcall(StyleTabButton, inst)
				end

				--// 子节点一起处理，避免嵌套控件等一轮
				for _, c in ipairs(inst:GetDescendants()) do
					pcall(BeautifyComponent, c)
				end

				--// 后续补挂的 UIStroke / UICorner 也要立刻跟上
				inst.ChildAdded:Connect(function(child)
					if getgenv().YX_BeautyEnabled == false then return end
					if child:IsA("UICorner") or child:IsA("UIStroke")
						or child:IsA("UIPadding") or child:IsA("UIGradient") then
						task.defer(function()
							if inst.Parent then
								pcall(BeautifyComponent, inst)
							end
						end)
					end
				end)
			end)
		end)

		while true do
			task.wait(1)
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

--// ============================================================
--//  主题切换：刷新所有已挂渐变与描边
--// ============================================================
do
	local original = Library.UpdateColorsUsingRegistry
	if type(original) == "function" and not Library.__YXThemePatched then
		Library.__YXThemePatched = true
		Library.UpdateColorsUsingRegistry = function(self, ...)
			local res = original(self, ...)
			RefreshTheme()

			local sg = Library.ScreenGui
			if not sg then return res end

			for _, d in ipairs(sg:GetDescendants()) do
				if d:IsA("UIGradient") then
					if d.Name == "YX_FillGrad" then
						d.Color = MakeFillSequence()
					elseif d.Name == "YX_BorderGrad" or d.Name == "YX_TabBorderGrad" then
						d.Color = MakeThemeBorderSequence()
					end
				elseif d:IsA("UIStroke") and d.Name == "YX_TabBorder" then
					d.Color = Lighten(Theme.Accent, 0.6)
				end
			end

			if Library.__YXBGRefresh then
				pcall(Library.__YXBGRefresh)
			end

			return res
		end
	end
end

--// ============================================================
--//  背景图：自己下载 + getcustomasset，绕开库的 HasBackgroundImage
--//  开关只切 ImageTransparency，URL 只在变化时重设
--// ============================================================
do
	local BG_ALPHA = 0.75
	local BG_ENABLED_FILE = "YX_Background_Enabled.txt"

	local bgEnabled = true
	do
		local v = nil
		if isfile and readfile and isfile(BG_ENABLED_FILE) then
			local ok, data = pcall(readfile, BG_ENABLED_FILE)
			if ok and type(data) == "string" then
				v = data:gsub("%s", "")
			end
		end
		if v == "0" then bgEnabled = false end
	end

	local bgLayer = nil
	local bgLastUrl = nil
	local bgFailUntil = 0
	local bgAssetImage = nil
	local assetCache = {}

	local function GetBackgroundLayer()
		if bgLayer and bgLayer.Parent then return bgLayer end
		bgLayer = nil
		local sg = Library.ScreenGui
		if not sg then return nil end
		for _, d in ipairs(sg:GetChildren()) do
			if d:IsA("ImageLabel") then
				bgLayer = d
				return d
			end
		end
	end

	--// 主题没读到图时的兜底（芙宁娜壁纸）
	local BG_FALLBACK_URL = "https://raw.githubusercontent.com/YirdeX-Dev/Miscs/refs/heads/main/%E3%80%90%E5%93%B2%E9%A3%8E%E5%A3%81%E7%BA%B8%E3%80%91%E4%BA%8C%E6%AC%A1%E5%85%83-%E5%8E%9F%E7%A5%9E-%E6%B0%B4%E5%85%83%E7%B4%A0.jpg"

	local bgUrlCache = ""

	local function NormalizeUrl(v)
		if type(v) ~= "string" then return "" end
		v = v:match("^%s*(.-)%s*$")
		if v == "" then return "" end
		if v:match("^%d+$") then return "rbxassetid://" .. v end
		return v
	end

	--// 三级取值：ThemeManager 控件 -> Scheme -> 上次非空缓存 -> 兜底常量
	local function ResolveUrl()
		local opt = Library.Options and Library.Options.BackgroundImage
		local fromOption = NormalizeUrl(opt and opt.Value)
		if fromOption ~= "" then
			bgUrlCache = fromOption
			return fromOption
		end

		local sch = Library.Scheme
		local fromScheme = NormalizeUrl(sch and sch.BackgroundImage)
		if fromScheme ~= "" then
			bgUrlCache = fromScheme
			return fromScheme
		end

		if bgUrlCache ~= "" then return bgUrlCache end
		return NormalizeUrl(BG_FALLBACK_URL)
	end

	--// http(s) -> 本地缓存文件 -> getcustomasset 生成可用资源
	--// 全程分步返回失败原因，便于定位
	local function ToAsset(url)
		if url == "" then return nil, "空链接" end
		if url:match("^rbxassetid://") or url:match("^rbxasset://")
			or url:match("^rbxthumb://") or url:match("^content://") then
			return url
		end

		if not getcustomasset then return nil, "缺少 getcustomasset" end
		if not writefile then return nil, "缺少 writefile" end
		if not isfile then return nil, "缺少 isfile" end

		if assetCache[url] then return assetCache[url] end

		--// 用 URL 哈希做文件名，避免不同链接长度相同时复用旧图
		local h = 0
		for i = 1, #url do
			h = (h * 31 + url:byte(i)) % 2147483647
		end
		local name = "YX_BG_" .. tostring(h) .. ".png"
		local has = false
		pcall(function() has = isfile(name) end)

		if not has then
			local okHttp, body = pcall(game.HttpGet, game, url)
			if not okHttp then return nil, "HttpGet 抛错" end
			if type(body) ~= "string" or #body < 512 then
				return nil, "下载内容异常(" .. tostring(#body) .. " 字节，可能 404)"
			end
			local isJpg = body:sub(1, 3) == "\255\216\255"
			local isPng = body:sub(1, 4) == "\137PNG"
			local isWebp = body:sub(1, 4) == "RIFF"
			if not (isJpg or isPng or isWebp) then
				return nil, "内容不是图片(可能是404页面或需要登录)"
			end
			local okWrite = pcall(writefile, name, body)
			if not okWrite then return nil, "writefile 写入失败" end
		end

		local okAsset, id = pcall(getcustomasset, name)
		if not okAsset then return nil, "getcustomasset 调用抛错" end
		if type(id) ~= "string" or id == "" then return nil, "getcustomasset 返回空" end

		assetCache[url] = id
		return id
	end

	--// 单一出口决定背景层透明度，任何外部改动都会被这里纠正
	local function EnforceTransparency()
		local layer = GetBackgroundLayer()
		if not layer then return end
		local want = (bgEnabled and layer.Image ~= "") and BG_ALPHA or 1
		if layer.ImageTransparency ~= want then
			layer.ImageTransparency = want
		end
	end

	local function ApplyBackground()
		local layer = GetBackgroundLayer()
		if not layer then return end

		local url = ResolveUrl()

		if url ~= "" and url ~= bgLastUrl then
			bgLastUrl = url
			local img, reason = ToAsset(url)
			if img then
				bgFailUntil = 0
				bgAssetImage = img
				pcall(Library.SetBackgroundImage, Library, img)
			else
				--// 30 秒内不重复刷同一条
				if os.clock() > bgFailUntil then
					bgFailUntil = os.clock() + 30
					warn("[YX] 背景图失败：" .. tostring(reason) .. " | url=" .. tostring(url))
				end
			end
		end

		layer = GetBackgroundLayer()
		if layer then
			--// 被别的模块清空后自己补回来，不需要重新下载
			if bgEnabled and bgAssetImage and layer.Image ~= bgAssetImage then
				pcall(Library.SetBackgroundImage, Library, bgAssetImage)
			end

			EnforceTransparency()
		end
	end

	Library.__YXBGRefresh = ApplyBackground
	Library.SetBackgroundEnabled = function(v)
		bgEnabled = v == true
		if writefile then
			pcall(writefile, BG_ENABLED_FILE, bgEnabled and "1" or "0")
		end
		ApplyBackground()
	end
	Library.GetBackgroundEnabled = function()
		return bgEnabled
	end

	--// 每帧对准一次透明度，压过其它模块的定时覆盖
	RunSvc.RenderStepped:Connect(function()
		if Library.Unloaded then return end
		local layer = GetBackgroundLayer()
		if not layer then return end
		local want = (bgEnabled and layer.Image ~= "") and BG_ALPHA or 1
		if layer.ImageTransparency ~= want then
			layer.ImageTransparency = want
		end
	end)

	--// 属性被外部改写时立刻拉回
	task.spawn(function()
		for _ = 1, 100 do
			if GetBackgroundLayer() then break end
			task.wait(0.1)
		end
		local layer = GetBackgroundLayer()
		if layer then
			layer:GetPropertyChangedSignal("ImageTransparency"):Connect(function()
				local want = (bgEnabled and layer.Image ~= "") and BG_ALPHA or 1
				if layer.ImageTransparency ~= want then
					layer.ImageTransparency = want
				end
			end)
		end
	end)

	task.spawn(function()
		for _ = 1, 100 do
			if GetBackgroundLayer() then break end
			task.wait(0.1)
		end
		while not Library.Unloaded do
			pcall(ApplyBackground)
			task.wait(0.5)
		end
	end)
end
