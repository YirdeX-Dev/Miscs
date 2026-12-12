--[[
    YX · 组件渐变模块（链接接入版）
    范式：主脚本先写 _G.Window / _G.WindUI，再 loadstring 加载本模块
    功能：给所有组件底色、开关底色套「上深下浅」渐变，跟随当前主题

    主脚本接入：
        _G.Window = Window
        _G.WindUI = WindUI
        loadstring(game:HttpGet("本模块链接"))()

    导出到 _G：YXComponentGradient
]]

local WindUI = _G.WindUI
local Window = _G.Window

if type(WindUI) ~= "table" then
    error("[YX组件渐变] 缺失 _G.WindUI（主脚本须先写 _G.WindUI = WindUI）")
end

local M = {}
M.Version = "1.0"

-- ============ 配置 ============
local GRADIENT_ROTATION = 90   -- 90° = 上 -> 下（上深下浅）
local DARKEN = 0.62            -- 顶部 = 基准色 × 0.62
local LIGHTEN = 1.35           -- 底部 = 基准色 × 1.35

-- 需要做渐变的字段：组件底色 + 开关底色为主
local BG_FIELDS = {
    "ElementBackground",       -- 组件底色
    "Toggle",                  -- 开关底色
    "Button",                  -- 按钮底色
    "Background",              -- 窗口背景
    "Dialog",                  -- 对话框底色
    "TabBackground",           -- 标签页底色
    "DropdownBackground",      -- 下拉底色
    "LabelBackground",         -- 标签底色
}

-- ============ 工具 ============
local function clamp(v, lo, hi)
    return math.clamp and math.clamp(v, lo, hi) or math.max(lo, math.min(hi, v))
end

local function shade(c, f)
    return Color3.new(clamp(c.R * f, 0, 1), clamp(c.G * f, 0, 1), clamp(c.B * f, 0, 1))
end

-- 从主题里取出某字段的基准 Color3（兼容 Color3 / 字符串 / 渐变表 / 函数）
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
    -- fallback 到 Dark 主题
    local dark = type(WindUI.Themes) == "table" and WindUI.Themes.Dark or nil
    if type(dark) == "table" then return dark[field] end
    return nil
end

-- ============ 核心：把一个主题的底色改成上深下浅渐变 ============
local function applyTheme(theme)
    if type(theme) ~= "table" then return end
    for _, field in ipairs(BG_FIELDS) do
        local raw = getField(theme, field)
        local base = toColor3(raw, theme)
        if base and type(WindUI.Gradient) == "function" then
            local ok = pcall(function()
                theme[field] = WindUI:Gradient({
                    ["0"]   = { Color = shade(base, DARKEN),  Transparency = 0 },
                    ["100"] = { Color = shade(base, LIGHTEN), Transparency = 0 },
                }, { Rotation = GRADIENT_ROTATION })
            end)
            if not ok then theme[field] = raw end
        end
    end
end

-- ============ 应用到所有主题并刷新 ============
function M:Apply()
    if type(WindUI.Themes) ~= "table" then
        warn("[YX组件渐变] 未找到 WindUI.Themes")
        return false
    end

    for _, theme in pairs(WindUI.Themes) do
        applyTheme(theme)
    end

    -- 重新应用当前主题，立即刷新界面
    local ok, current = pcall(function() return WindUI:GetCurrentTheme() end)
    if ok and current and WindUI.Themes[current] then
        pcall(function() WindUI:SetTheme(current) end)
    end

    self.Applied = true
    return true
end

-- ============ 主题切换后自动补渐变 ============
function M:Hook()
    if type(WindUI.OnThemeChange) ~= "function" then return end
    pcall(function()
        WindUI:OnThemeChange(function()
            task.defer(function()
                for _, theme in pairs(WindUI.Themes) do
                    applyTheme(theme)
                end
                pcall(function()
                    WindUI:SetTheme(WindUI:GetCurrentTheme())
                end)
            end)
        end)
    end)
end

-- ============ 执行 ============
M:Apply()
M:Hook()

-- 导出到 _G（照你的范式）
_G.YXComponentGradient = M

return M
