-- YX-Theme.lua（链接版 · 全源融合版）
-- 依赖：主脚本在加载本库之前必须写 _G.WindUI = WindUI
-- 导出：9 个符号到 _G，供主脚本与美化模块使用
-- 本文件 = 主题库(芙宁娜/黑曜 + 双壁纸 + 边框 + 打开按钮 + 标签流光 + 文字流光等9模块)
--          + 组件底色渐变(上深下浅 · 开关/按钮/通知/下拉/章节)
local WindUI = _G.WindUI
if not WindUI then
    error("YX-Themes: 缺失 _G.WindUI（主脚本须先写 _G.WindUI = WindUI）")
end

local THEME_FOLDER = "YX-HUB"
local THEME_FILE   = THEME_FOLDER .. "/yx_last_theme.txt"

local ALLOWED_THEMES = { "芙宁娜", "黑曜" }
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

local savedTheme = ThemeMemory.load() or "芙宁娜"

local THEME_BACKGROUNDS = {
    ["芙宁娜"] = {
        "https://raw.githubusercontent.com/YirdeX-Dev/Miscs/refs/heads/main/%E3%80%90%E5%93%B2%E9%A3%8E%E5%A3%81%E7%BA%B8%E3%80%91%E4%BA%8C%E6%AC%A1%E5%85%83-%E5%8E%9F%E7%A5%9E-%E6%B0%94%E6%B3%A1.jpg",
        "https://raw.githubusercontent.com/YirdeX-Dev/Miscs/refs/heads/main/IMG_20261107_105307.jpg",
    },
    ["黑曜"] = {
        "https://raw.githubusercontent.com/YirdeX-Dev/Miscs/refs/heads/main/%E3%80%90%E5%93%B2%E9%A3%8E%E5%A3%81%E7%BA%B8%E3%80%91%E4%BA%8C%E6%AC%A1%E5%85%83%E5%B0%91%E5%A5%B3-%E5%86%B7%E5%85%89.jpg",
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

WindUI:AddTheme({
    Name = "芙宁娜",
    Accent = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#00E5FF"), Transparency = 0 },
        ["50"] = { Color = Color3.fromHex("#00B0FF"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#2979FF"), Transparency = 0 },
    }, { Rotation = 45 }),
    Dialog = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#0A1929"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#16324A"), Transparency = 0 },
    }, { Rotation = 90 }),
    Outline = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#448AFF"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#00E5FF"), Transparency = 0 },
    }, { Rotation = 90 }),
    Text = Color3.fromHex("#FFFFFF"),
    Placeholder = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#80D8FF"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#B3E5FC"), Transparency = 0 },
    }, { Rotation = 0 }),
    Background = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#0A1929"), Transparency = 0 },
        ["50"] = { Color = Color3.fromHex("#0D2137"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#10293F"), Transparency = 0 },
    }, { Rotation = 90 }),
    Button = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#448AFF"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#0D47A1"), Transparency = 0 },
    }, { Rotation = 135 }),
    Icon = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#00FFFF"), Transparency = 0 },
        ["50"] = { Color = Color3.fromHex("#E0FFFF"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#FFFFFF"), Transparency = 0 },
    }, { Rotation = 135 }),
    -- 开关底色：同色系低对比（蓝 -> 亮蓝，上深下浅）
    Toggle = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#2979FF"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#00D0FF"), Transparency = 0 },
    }, { Rotation = 90 }),
    Slider = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#2979FF"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#00E5FF"), Transparency = 0 },
    }, { Rotation = 90 }),
    Checkbox = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#2979FF"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#00B0FF"), Transparency = 0 },
    }, { Rotation = 90 }),
    Primary = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#2979FF"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#00B0FF"), Transparency = 0 },
    }, { Rotation = 90 }),
    SliderIcon = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#80D8FF"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#B3E5FC"), Transparency = 0 },
    }, { Rotation = 90 }),
    ElementBackground = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#0D2137"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#16324A"), Transparency = 0 },
    }, { Rotation = 90 }),
    LabelBackground = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#071722"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#0D2137"), Transparency = 0 },
    }, { Rotation = 90 }),
    PanelBackground = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#10293F"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#16324A"), Transparency = 0 },
    }, { Rotation = 90 }),
})

-- 黑曜：黑 / 白 / 灰 + 冷色调 + 偏暗黑系
WindUI:AddTheme({
    Name = "黑曜",
    Accent = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#E8EAED"), Transparency = 0 },
        ["50"] = { Color = Color3.fromHex("#9AA0A6"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#5F6368"), Transparency = 0 },
    }, { Rotation = 45 }),
    Dialog = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#0B0C0E"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#23262B"), Transparency = 0 },
    }, { Rotation = 90 }),
    Outline = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#5F6368"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#B8BDC2"), Transparency = 0 },
    }, { Rotation = 90 }),
    Text = Color3.fromHex("#F1F3F4"),
    Placeholder = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#9AA0A6"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#5F6368"), Transparency = 0 },
    }, { Rotation = 0 }),
    Background = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#0B0C0E"), Transparency = 0 },
        ["50"] = { Color = Color3.fromHex("#131519"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#1C1F24"), Transparency = 0 },
    }, { Rotation = 90 }),
    Button = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#5F6368"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#2A2D31"), Transparency = 0 },
    }, { Rotation = 135 }),
    Icon = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#E8EAED"), Transparency = 0 },
        ["50"] = { Color = Color3.fromHex("#B8BDC2"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#FFFFFF"), Transparency = 0 },
    }, { Rotation = 135 }),
    -- 开关底色：同色系低对比（灰 -> 亮灰，上深下浅）
    Toggle = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#5F6368"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#9AA0A6"), Transparency = 0 },
    }, { Rotation = 90 }),
    Slider = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#5F6368"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#9AA0A6"), Transparency = 0 },
    }, { Rotation = 90 }),
    Checkbox = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#5F6368"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#9AA0A6"), Transparency = 0 },
    }, { Rotation = 90 }),
    Primary = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#5F6368"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#9AA0A6"), Transparency = 0 },
    }, { Rotation = 90 }),
    SliderIcon = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#9AA0A6"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#B8BDC2"), Transparency = 0 },
    }, { Rotation = 90 }),
    ElementBackground = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#0F1114"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#23262B"), Transparency = 0 },
    }, { Rotation = 90 }),
    LabelBackground = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#000000"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#131519"), Transparency = 0 },
    }, { Rotation = 90 }),
    PanelBackground = WindUI:Gradient({
        ["0"] = { Color = Color3.fromHex("#131519"), Transparency = 0 },
        ["100"] = { Color = Color3.fromHex("#1C1F24"), Transparency = 0 },
    }, { Rotation = 90 }),
})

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
        local ok, name = pcall(function()
            return WindUI:GetCurrentTheme()
        end)
        if ok and type(name) == "string" and name ~= "" then
            return name
        end
        if type(WindUI.CurrentTheme) == "string" then
            return WindUI.CurrentTheme
        end
        if type(WindUI.CurrentTheme) == "table" and WindUI.CurrentTheme.Name then
            return WindUI.CurrentTheme.Name
        end
        return "Dark"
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
        local ok, themes = pcall(function()
            return WindUI:GetThemes()
        end)
        local tbl = (ok and type(themes) == "table" and themes) or WindUI.Themes
        if type(tbl) == "table" and type(tbl[name]) == "table" then
            return tbl[name]
        end
        if type(WindUI.CurrentTheme) == "table" then
            return WindUI.CurrentTheme
        end
        return nil
    end

    local function toColor3(v)
        if typeof(v) == "Color3" then
            return v
        end
        if type(v) == "string" then
            local ok, c = pcall(Color3.fromHex, v)
            if ok and typeof(c) == "Color3" then
                return c
            end
            return nil
        end
        if type(v) == "table" then
            if typeof(v.Color) == "ColorSequence" then
                local kp = v.Color.Keypoints
                if kp and #kp > 0 then
                    local r, g, b = 0, 0, 0
                    for _, k in ipairs(kp) do
                        r = r + k.Value.R
                        g = g + k.Value.G
                        b = b + k.Value.B
                    end
                    return Color3.new(r / #kp, g / #kp, b / #kp)
                end
            end
            if typeof(v.Color) == "Color3" then
                return v.Color
            end
            if type(v["0"]) == "table" and typeof(v["0"].Color) == "Color3" then
                return v["0"].Color
            end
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
            task.spawn(function()
                pcall(fn, name)
            end)
        end
    end

    local function onChange(fn)
        if type(fn) == "function" then
            table.insert(listeners, fn)
        end
    end

    lastName = getName()

    pcall(function()
        local Creator = WindUI.Creator
        if Creator and type(Creator.OnThemeChange) == "function" then
            Creator:OnThemeChange(function(newTheme)
                local name
                if type(newTheme) == "table" then
                    name = newTheme.Name
                elseif type(newTheme) == "string" then
                    name = newTheme
                end
                dispatch(name or getName())
            end)
        end
    end)

    task.spawn(function()
        while task.wait(0.3) do
            local name = getName()
            if name and name ~= lastName then
                dispatch(name)
            end
        end
    end)

    local PALETTES = {
        ["芙宁娜"] = {
            waveA = Color3.fromHex("#00E5FF"), waveB = Color3.fromHex("#FFFFFF"),
            gradEdge = Color3.fromHex("#FFFFFF"), gradMid = Color3.fromHex("#00B0FF"),
            tagA = Color3.fromHex("#00E5FF"), tagMid = Color3.fromHex("#2979FF"), tagB = Color3.fromHex("#00E5FF"),
            openBtnBg = Color3.fromHex("#0D2438"),
            btnGradA = Color3.fromHex("#FFFFFF"), btnGradB = Color3.fromHex("#2979FF"),
            textFlowA = Color3.fromRGB(72, 219, 251), textFlowB = Color3.fromHex("#FFFFFF"),
        },
        ["黑曜"] = {
            waveA = Color3.fromHex("#9AA0A6"), waveB = Color3.fromHex("#E8EAED"),
            gradEdge = Color3.fromHex("#E8EAED"), gradMid = Color3.fromHex("#5F6368"),
            tagA = Color3.fromHex("#B8BDC2"), tagMid = Color3.fromHex("#5F6368"), tagB = Color3.fromHex("#9AA0A6"),
            openBtnBg = Color3.fromHex("#1A1C20"),
            btnGradA = Color3.fromHex("#9AA0A6"), btnGradB = Color3.fromHex("#3C4043"),
            textFlowA = Color3.fromHex("#FFFFFF"), textFlowB = Color3.fromHex("#000000"),
        },
    }
    local paletteCache = {}

    local function colorToHex(c)
        return string.format("#%02X%02X%02X",
            math.floor(c.R * 255 + 0.5),
            math.floor(c.G * 255 + 0.5),
            math.floor(c.B * 255 + 0.5))
    end

    local function getPalette()
        local name = getName()
        if paletteCache[name] then return paletteCache[name] end

        -- 返回独立副本，避免写入 openBtnText 时污染共享配色表
        local p = {}
        local source = PALETTES[name]
        if source then
            for key, value in pairs(source) do
                p[key] = value
            end
        else
            local theme = getTable()
            local main = Color3.fromHex("#00B0FF")
            if theme and WindUI.Creator and type(WindUI.Creator.GetThemeProperty) == "function" then
                local ok, c = pcall(function()
                    return WindUI.Creator:GetThemeProperty("Outline", theme)
                end)
                if ok and typeof(c) == "Color3" then main = c end
            end
            local white = Color3.fromHex("#FFFFFF")
            p = {
                waveA = main, waveB = white,
                gradEdge = white, gradMid = main,
                tagA = main:Lerp(white, 0.5), tagMid = main, tagB = main:Lerp(white, 0.5),
                openBtnBg = white,
                btnGradA = white, btnGradB = main,
                textFlowA = main, textFlowB = white,
            }
        end

        p.openBtnText = getTextColor()
        paletteCache[name] = p
        return p
    end

    return {
        getName = getName,
        getTable = getTable,
        getTextColor = getTextColor,
        getPalette = getPalette,
        colorToHex = colorToHex,
        onChange = onChange,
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
            ColorSequenceKeypoint.new(0,   p.gradEdge),
            ColorSequenceKeypoint.new(0.5, p.gradMid),
            ColorSequenceKeypoint.new(1,   p.gradEdge),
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

        borders[border] = {
            grad = grad, stroke = stroke,
            thickness = opts.thickness or 2, pulse = opts.pulse, fitTo = fitTo,
        }
    end

    YXTheme.onChange(function()
        local seq = gradient()
        for border, r in pairs(borders) do
            if border.Parent then
                r.grad.Color = seq
            else
                borders[border] = nil
            end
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
                    border:Destroy()
                    borders[border] = nil
                    alive = false
                else
                    local w, h = f.AbsoluteSize.X, f.AbsoluteSize.Y
                    if w >= 40 and h >= 40 then
                        local host = border.Parent
                        border.Size = UDim2.fromOffset(w, h)
                        border.Position = UDim2.fromOffset(
                            f.AbsolutePosition.X - host.AbsolutePosition.X,
                            f.AbsolutePosition.Y - host.AbsolutePosition.Y)
                        border.Visible = true
                    else
                        border.Visible = false
                    end
                end
            end
            if alive then
                r.grad.Rotation = (r.grad.Rotation + Speed * dt) % 360
                if r.pulse then
                    r.stroke.Thickness = r.thickness + math.sin(now * 3) * 0.4
                end
            else
                borders[border] = nil
            end
        end
    end)
end

YXTheme.onChange(function(name)
    if isAllowedTheme(name) then
        ThemeMemory.save(name)
    end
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


-- ================================================================
-- 【组件底色渐变 · 优化版】上深下浅 · 跟随主题
-- 覆盖：开关 / 组件底 / 通知 / 下拉 / 章节框 / 按钮 / 标签底 / 对话框 等
-- 算法：往黑混 30% + 往白混 22%（保色相，不像乘法那样把亮色冲白）
-- 已是渐变表的字段原样保留，不覆盖手调配色
-- ================================================================
do
    local FIELDS = {
        "ElementBackground",
        "Toggle",
        "Button",
        "Background",
        "Dialog",
        "TabBackground",
        "DropdownBackground",
        "LabelBackground",
        "Notification",
        "SectionBoxBackground",
        "Slider",
        "Checkbox",
        "Primary",
        "SliderIcon",
        "PanelBackground",
    }
    local ROTATION = 90    -- 90° = 从上到下（上深下浅）
    local DARKEN   = 0.30  -- 顶部往黑混 30%（保色相）
    local LIGHTEN  = 0.22  -- 底部往白混 22%（保色相，不冲白）

    local BLACK = Color3.new(0, 0, 0)
    local WHITE = Color3.new(1, 1, 1)

    local function isGradientTable(v)
        return type(v) == "table" and typeof(v.Color) == "ColorSequence"
    end

    local function lerpColor(c, target, t)
        if t < 0 then t = 0 elseif t > 1 then t = 1 end
        local r = c.R + (target.R - c.R) * t
        local g = c.G + (target.G - c.G) * t
        local b = c.B + (target.B - c.B) * t
        return Color3.new(
            r < 0 and 0 or (r > 1 and 1 or r),
            g < 0 and 0 or (g > 1 and 1 or g),
            b < 0 and 0 or (b > 1 and 1 or b)
        )
    end

    local function baseColor(v)
        if typeof(v) == "Color3" then return v end
        if type(v) == "string" then
            local ok, c = pcall(Color3.fromHex, v)
            if ok then return c end
            return nil
        end
        if type(v) == "table" then
            if typeof(v.Color) == "Color3" then return v.Color end
            if typeof(v.Color) == "ColorSequence" then
                local kp = v.Color.Keypoints
                if kp and #kp > 0 then return kp[math.ceil(#kp / 2)].Value end
            end
            local z = v["0"] or v["50"] or v["100"]
            if z and z.Color then return baseColor(z.Color) end
        end
        return nil
    end

    local function applyTheme(theme)
        if type(theme) ~= "table" then return end
        for _, field in ipairs(FIELDS) do
            local raw = theme[field]
            if raw == nil and type(WindUI.Themes.Dark) == "table" then
                raw = WindUI.Themes.Dark[field]
            end
            -- 已是渐变表则保留，不覆盖
            if raw ~= nil and not isGradientTable(raw) then
                local base = baseColor(raw)
                if base and type(WindUI.Gradient) == "function" then
                    local ok = pcall(function()
                        theme[field] = WindUI:Gradient({
                            ["0"]   = { Color = lerpColor(base, BLACK, DARKEN),  Transparency = 0 },
                            ["100"] = { Color = lerpColor(base, WHITE, LIGHTEN), Transparency = 0 },
                        }, { Rotation = ROTATION })
                    end)
                    if not ok then theme[field] = raw end
                end
            end
        end
    end

    -- 应用到所有主题并刷新当前
    if type(WindUI.Themes) == "table" then
        for _, theme in pairs(WindUI.Themes) do
            applyTheme(theme)
        end
        local ok, cur = pcall(function() return WindUI:GetCurrentTheme() end)
        if ok and cur and WindUI.Themes[cur] then
            pcall(function() WindUI:SetTheme(cur) end)
        end
    end
end