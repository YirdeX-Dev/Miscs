-- YX · WindUI UI 美化模块（库已内置主题，本模块只做渐变+记忆主题）
-- 依赖：主脚本先写 _G.WindUI / _G.Window，再 loadstring
local WindUI = _G.WindUI
if not WindUI then
    error("YX-Themes: 缺失 _G.WindUI（主脚本须先写 _G.WindUI = WindUI）")
end

local THEME_FOLDER = "YX-HUB"
local THEME_FILE   = THEME_FOLDER .. "/yx_last_theme.txt"

local ALLOWED_THEMES = { "默认" }
local function isAllowedTheme(name)
    return type(name) == "string" and table.find(ALLOWED_THEMES, name) ~= nil
end

local ThemeMemory = {}
do
    function ThemeMemory.load()
        if not (isfile and readfile) then return nil end
        local ok, content = pcall(function()
            if not isfile(THEME_FILE) then return nil end
            return readfile(THEME_FILE)
        end)
        if not ok or type(content) ~= "string" then return nil end
        local name = content:match("^%s*(.-)%s*$")
        if isAllowedTheme(name) then return name end
        return nil
    end

    function ThemeMemory.save(name)
        if not (writefile and isAllowedTheme(name)) then return end
        pcall(function()
            if isfolder and makefolder and not isfolder(THEME_FOLDER) then
                pcall(makefolder, THEME_FOLDER)
            end
            writefile(THEME_FILE, name)
        end)
    end
end

local savedTheme = ThemeMemory.load() or "默认"

local THEME_BACKGROUNDS = {
    ["默认"] = {
        "https://raw.githubusercontent.com/YirdeX-Dev/Miscs/refs/heads/main/%E3%80%90%E5%93%B2%E9%A3%8E%E5%A3%81%E7%BA%B8%E3%80%91%E4%BA%94%E6%9D%A1%E6%82%9F-%E5%89%AA%E5%BD%B1.jpg",
    },
}

local pickedWallpaper = {}
local lastPick        = {}
local enteredTheme    = nil

local function wallpaperFor(name)
    local v = THEME_BACKGROUNDS[name]
    if type(v) == "string" then return v end
    if type(v) ~= "table" or #v == 0 then return nil end
    if pickedWallpaper[name] then return pickedWallpaper[name] end
    local idx = math.random(1, #v)
    if #v > 1 and lastPick[name] and v[idx] == lastPick[name] then
        idx = idx % #v + 1
    end
    local chosen = v[idx]
    pickedWallpaper[name] = chosen
    lastPick[name] = chosen
    return chosen
end

local function onEnterTheme(name)
    if enteredTheme == nil then
        enteredTheme = name
        return
    end
    if enteredTheme ~= name then
        enteredTheme = name
        pickedWallpaper[name] = nil
    end
end

local onUserCardClick = function() end

local YXTheme = (function()
    local listeners = {}
    local lastName = nil

    local function getName()
        local Creator = WindUI.Creator
        if Creator and type(Creator.Theme) == "table" and type(Creator.Theme.Name) == "string" then
            return Creator.Theme.Name
        end
        if type(WindUI.Theme) == "table" and type(WindUI.Theme.Name) == "string" then
            return WindUI.Theme.Name
        end
        local ok, name = pcall(function() return WindUI:GetCurrentTheme() end)
        if ok and type(name) == "string" and name ~= "" then return name end
        if type(WindUI.CurrentTheme) == "string" then return WindUI.CurrentTheme end
        if type(WindUI.CurrentTheme) == "table" and WindUI.CurrentTheme.Name then
            return WindUI.CurrentTheme.Name
        end
        return "默认"
    end

    local function getTable()
        local Creator = WindUI.Creator
        if Creator and type(Creator.Theme) == "table" and Creator.Theme.Name then
            return Creator.Theme
        end
        if type(WindUI.Theme) == "table" and WindUI.Theme.Name then
            return WindUI.Theme
        end
        local name = getName()
        local ok, themes = pcall(function() return WindUI:GetThemes() end)
        local tbl = (ok and type(themes) == "table" and themes) or WindUI.Themes
        if type(tbl) == "table" and type(tbl[name]) == "table" then return tbl[name] end
        if type(WindUI.CurrentTheme) == "table" then return WindUI.CurrentTheme end
        return nil
    end

    local function toColor3(v)
        if typeof(v) == "Color3" then return v end
        if type(v) == "string" then
            local ok, c = pcall(Color3.fromHex, v)
            if ok and typeof(c) == "Color3" then return c end
            return nil
        end
        if type(v) == "table" then
            if typeof(v.Color) == "ColorSequence" then
                local kp = v.Color.Keypoints
                if kp and #kp > 0 then
                    local r, g, b = 0, 0, 0
                    for _, k in ipairs(kp) do
                        r = r + k.Value.R; g = g + k.Value.G; b = b + k.Value.B
                    end
                    return Color3.new(r / #kp, g / #kp, b / #kp)
                end
            end
            if typeof(v.Color) == "Color3" then return v.Color end
            if type(v["0"]) == "table" and typeof(v["0"].Color) == "Color3" then return v["0"].Color end
        end
        return nil
    end

    local function getTextColor()
        local theme = getTable()
        if theme and WindUI.Creator and type(WindUI.Creator.GetThemeProperty) == "function" then
            local ok, value = pcall(function()
                return WindUI.Creator:GetThemeProperty("Text", theme)
            end)
            if ok then
                local c = toColor3(value)
                if c then return c end
            end
        end
        if theme then
            local c = toColor3(theme.Text)
            if c then return c end
        end
        if type(WindUI.CurrentTheme) == "table" then
            local c = toColor3(WindUI.CurrentTheme.Text)
            if c then return c end
        end
        return Color3.new(1, 1, 1)
    end

    local function dispatch(name)
        if type(name) ~= "string" or name == "" or name == lastName then return end
        lastName = name
        for _, fn in ipairs(listeners) do
            task.spawn(function() pcall(fn, name) end)
        end
    end

    local function onChange(fn)
        if type(fn) == "function" then table.insert(listeners, fn) end
    end

    lastName = getName()

    pcall(function()
        local Creator = WindUI.Creator
        if Creator and type(Creator.OnThemeChange) == "function" then
            Creator:OnThemeChange(function(newTheme)
                local name
                if type(newTheme) == "table" then name = newTheme.Name
                elseif type(newTheme) == "string" then name = newTheme end
                dispatch(name or getName())
            end)
        end
    end)

    task.spawn(function()
        while task.wait(0.3) do
            local name = getName()
            if name and name ~= lastName then dispatch(name) end
        end
    end)

    local PALETTES = {
        ["默认"] = {
            waveA = Color3.fromHex("#FFFFFF"), waveB = Color3.fromHex("#000000"),
            gradEdge = Color3.fromHex("#FFFFFF"), gradMid = Color3.fromHex("#000000"),
            tagA = Color3.fromHex("#FFFFFF"), tagMid = Color3.fromHex("#000000"), tagB = Color3.fromHex("#FFFFFF"),
            openBtnBg = Color3.fromHex("#1A1A1A"),
            btnGradA = Color3.fromHex("#FFFFFF"), btnGradB = Color3.fromHex("#000000"),
            textFlowA = Color3.fromHex("#FFFFFF"), textFlowB = Color3.fromHex("#000000"),
        },
    }
    local paletteCache = {}

    local function colorToHex(c)
        return string.format("#%02X%02X%02X",
            math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
    end

    local function getPalette()
        local name = getName()
        if paletteCache[name] then return paletteCache[name] end
        local p = {}
        local source = PALETTES[name]
        if source then
            for key, value in pairs(source) do p[key] = value end
        else
            local theme = getTable()
            local main = Color3.fromHex("#000000")
            if theme and WindUI.Creator and type(WindUI.Creator.GetThemeProperty) == "function" then
                local ok, c = pcall(function() return WindUI.Creator:GetThemeProperty("Outline", theme) end)
                if ok and typeof(c) == "Color3" then main = c end
            end
            local white = Color3.fromHex("#FFFFFF")
            p = {
                waveA = main, waveB = white,
                gradEdge = white, gradMid = main,
                tagA = main:Lerp(white, 0.5), tagMid = main, tagB = main:Lerp(white, 0.5),
                openBtnBg = white, btnGradA = white, btnGradB = main,
                textFlowA = main, textFlowB = white,
            }
        end
        p.openBtnText = getTextColor()
        paletteCache[name] = p
        return p
    end

    return {
        getName = getName, getTable = getTable, getTextColor = getTextColor,
        getPalette = getPalette, colorToHex = colorToHex, onChange = onChange,
    }
end)()

local addGradientBorder
do
    local RunService = game:GetService("RunService")
    local borders = {}
    local Speed = 120
    local last = os.clock()

    local function gradient()
        local p = YXTheme.getPalette()
        return ColorSequence.new({
            ColorSequenceKeypoint.new(0, p.gradEdge),
            ColorSequenceKeypoint.new(0.5, p.gradMid),
            ColorSequenceKeypoint.new(1, p.gradEdge),
        })
    end

    addGradientBorder = function(target, opts)
        if not target or not opts or not opts.name then return end
        if target:FindFirstChild(opts.name) then return end
        local fitTo = opts.fitTo
        local border = Instance.new("Frame")
        border.Name = opts.name
        border.BackgroundTransparency = 1
        border.BorderSizePixel = 0
        border.Active = false
        if fitTo then
            border.AnchorPoint = Vector2.new(0, 0)
            border.Size = UDim2.fromOffset(0, 0)
            border.Position = UDim2.fromOffset(0, 0)
            border.Visible = false
            border.ZIndex = (fitTo.ZIndex or 1) + 1
        elseif opts.inset then
            border.Size = UDim2.new(1, -opts.inset, 1, -opts.inset)
            border.AnchorPoint = Vector2.new(0.5, 0.5)
            border.Position = UDim2.new(0.5, 0, 0.5, 0)
        else
            border.Size = UDim2.fromScale(1, 1)
        end
        border.Parent = target

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, opts.radius or 16)
        corner.Parent = border

        local stroke = Instance.new("UIStroke")
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke.Thickness = opts.thickness or 2
        stroke.Transparency = opts.transparency or 0
        stroke.Color = Color3.new(1, 1, 1)
        stroke.Parent = border

        local grad = Instance.new("UIGradient")
        grad.Enabled = true
        grad.Color = gradient()
        grad.Parent = stroke

        borders[border] = { grad = grad, stroke = stroke, thickness = opts.thickness or 2, pulse = opts.pulse, fitTo = fitTo }
    end

    YXTheme.onChange(function()
        local seq = gradient()
        for border, r in pairs(borders) do
            if border.Parent then r.grad.Color = seq else borders[border] = nil end
        end
    end)

    RunService.Heartbeat:Connect(function()
        local now = os.clock()
        local dt = now - last
        last = now
        for border, r in pairs(borders) do
            local alive = border.Parent ~= nil
            if alive and r.fitTo then
                local f = r.fitTo
                if not f.Parent then
                    border:Destroy(); borders[border] = nil; alive = false
                else
                    local w, h = f.AbsoluteSize.X, f.AbsoluteSize.Y
                    if w >= 40 and h >= 40 then
                        local host = border.Parent
                        border.Size = UDim2.fromOffset(w, h)
                        border.Position = UDim2.fromOffset(f.AbsolutePosition.X - host.AbsolutePosition.X, f.AbsolutePosition.Y - host.AbsolutePosition.Y)
                        border.Visible = true
                    else
                        border.Visible = false
                    end
                end
            end
            if alive then
                r.grad.Rotation = (r.grad.Rotation + Speed * dt) % 360
                if r.pulse then r.stroke.Thickness = r.thickness + math.sin(now * 3) * 0.4 end
            else
                borders[border] = nil
            end
        end
    end)
end

YXTheme.onChange(function(name)
    if isAllowedTheme(name) then ThemeMemory.save(name) end
end)

_G.savedTheme        = savedTheme
_G.ALLOWED_THEMES    = ALLOWED_THEMES
_G.isAllowedTheme    = isAllowedTheme
_G.ThemeMemory       = ThemeMemory
_G.THEME_BACKGROUNDS = THEME_BACKGROUNDS
_G.wallpaperFor      = wallpaperFor
_G.onEnterTheme      = onEnterTheme
_G.YXTheme           = YXTheme
_G.addGradientBorder = addGradientBorder

-- 组件渐变
local GRADIENT_ROTATION = 90
local DARKEN  = 0.50
local LIGHTEN = 0.28

local BG_FIELDS = {
    "ElementBackground", "Toggle", "Button", "Background", "Dialog",
    "TabBackground", "DropdownBackground", "DropdownTabBackground",
    "LabelBackground", "Notification", "SectionBoxBackground",
    "Slider", "Checkbox", "Primary",
}

local function clamp(v, lo, hi)
    return math.clamp and math.clamp(v, lo, hi) or math.max(lo, math.min(hi, v))
end

local BLACK3 = Color3.new(0, 0, 0)
local WHITE3 = Color3.new(1, 1, 1)
local function darken(c, amt) return c:Lerp(BLACK3, clamp(amt, 0, 1)) end
local function lighten(c, amt) return c:Lerp(WHITE3, clamp(amt, 0, 1)) end

local function toColor3(value, theme)
    local t = typeof(value)
    if t == "Color3" then return value end
    if t == "string" then
        local ok, c = pcall(Color3.fromHex, value)
        if ok then return c end
    end
    if t == "table" then
        if typeof(value.Color) == "Color3" then return value.Color end
        if typeof(value.Color) == "ColorSequence" then
            local kp = value.Color.Keypoints
            if kp and #kp > 0 then return kp[math.ceil(#kp / 2)].Value end
        end
        local z = value["0"] or value["50"] or value["100"]
        if z then return toColor3(z.Color, theme) end
    end
    if t == "function" then
        local ok, c = pcall(value, theme)
        if ok then return toColor3(c, theme) end
    end
    return nil
end

local function getField(theme, field)
    if type(theme) ~= "table" then return nil end
    local v = theme[field]
    if v ~= nil then return v end
    local base = type(WindUI.Themes) == "table" and WindUI.Themes["默认"] or nil
    if type(base) == "table" then return base[field] end
    return nil
end

local baseCache = setmetatable({}, { __mode = "k" })

local function applyTheme(theme)
    if type(theme) ~= "table" then return end
    local cache = baseCache[theme]
    if type(cache) ~= "table" then
        cache = {}
        baseCache[theme] = cache
    end
    for _, field in ipairs(BG_FIELDS) do
        local base = cache[field]
        if typeof(base) ~= "Color3" then
            base = toColor3(getField(theme, field), theme)
            if typeof(base) == "Color3" then cache[field] = base end
        end
        if base and type(WindUI.Gradient) == "function" then
            pcall(function()
                theme[field] = WindUI:Gradient({
                    ["0"]   = { Color = darken(base, DARKEN),  Transparency = 0 },
                    ["100"] = { Color = lighten(base, LIGHTEN), Transparency = 0 },
                }, { Rotation = GRADIENT_ROTATION })
            end)
        end
    end
end

local function run()
    if type(WindUI.Themes) ~= "table" then return end
    for _, theme in pairs(WindUI.Themes) do applyTheme(theme) end
    local ok, current = pcall(function() return WindUI:GetCurrentTheme() end)
    if ok and current and WindUI.Themes[current] then
        pcall(function() WindUI:SetTheme(current) end)
    end
end

run()
if type(WindUI.OnThemeChange) == "function" then
    pcall(function() WindUI:OnThemeChange(function() task.defer(run) end) end)
end

-- 实例级兜底：直接给真实底色对象挂渐变 + 心跳维持
do
    local Run = game:GetService("RunService")
    local targets = setmetatable({}, { __mode = "k" })
    local COLOR = Color3.fromHex("#101010")

    local function want(inst)
        if typeof(inst) ~= "Instance" then return false end
        if not (inst:IsA("ImageLabel") or inst:IsA("Frame")) then return false end
        local n = inst.Name
        if n == "GlassBackground" or n == "Main" or n == "Background" then return true end
        return false
    end

    local function attach(inst)
        if not want(inst) then return end
        if targets[inst] then return end
        if inst:FindFirstChild("LibraryGradient") then return end
        local g = inst:FindFirstChild("YXGrad")
        if not g then
            g = Instance.new("UIGradient")
            g.Name = "YXGrad"
            g.Rotation = 90
            g.Parent = inst
        end
        g.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, COLOR:Lerp(Color3.new(0,0,0), 0.5)),
            ColorSequenceKeypoint.new(1, COLOR:Lerp(Color3.new(1,1,1), 0.35)),
        })
        targets[inst] = g
        if inst:IsA("ImageLabel") then
            inst.ImageColor3 = Color3.new(1,1,1)
        else
            inst.BackgroundColor3 = Color3.new(1,1,1)
        end
    end

    local gui = WindUI.ScreenGui
    if typeof(gui) == "Instance" then
        for _, d in ipairs(gui:GetDescendants()) do attach(d) end
        gui.DescendantAdded:Connect(function(inst) task.defer(attach, inst) end)
    end

    Run.RenderStepped:Connect(function()
        for inst in pairs(targets) do
            if inst.Parent then
                if inst:IsA("ImageLabel") and inst.ImageColor3 ~= Color3.new(1,1,1) then
                    inst.ImageColor3 = Color3.new(1,1,1)
                elseif inst:IsA("Frame") and inst.BackgroundColor3 ~= Color3.new(1,1,1) then
                    inst.BackgroundColor3 = Color3.new(1,1,1)
                end
            else
                targets[inst] = nil
            end
        end
    end)
end