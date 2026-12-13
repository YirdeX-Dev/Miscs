WindUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/YirdeX-Dev/Miscs/refs/heads/main/YX-WindUI库.lua"))()
WindUI:SetFont("rbxassetid://12187369639")

local function gradient(text, startColor, endColor)
    local result = ""
    for i = 1, #text do
        local t = (i - 1) / (#text - 1)
        local r = math.floor((startColor.R + (endColor.R - startColor.R) * t) * 255)
        local g = math.floor((startColor.G + (endColor.G - startColor.G) * t) * 255)
        local b = math.floor((startColor.B + (endColor.B - startColor.B) * t) * 255)
        result = result .. string.format('<font color="rgb(%d,%d,%d)">%s</font>', r, g, b, text:sub(i, i))
    end
    return result
end

local Window = WindUI:CreateWindow({
    Title = "YX-XXX",
    Icon = "crown",
    Author = "QQ群:938714427",
    Folder = "YX-中文",
    IconSize = 27,
    Size = UDim2.fromOffset(600, 400),
    MinSize = Vector2.new(460, 340),
    MaxSize = Vector2.new(850, 560),
    Transparent = true,
    Resizable = true,
    AutoScale = false,
    SideBarWidth = 170,
    HideSearchBar = false,
    ScrollBarEnabled = true,
    BackgroundImageTransparency = 0.3,
    Background = "https://raw.githubusercontent.com/YirdeX-Dev/Miscs/refs/heads/main/【哲风壁纸】五条悟-剪影.jpg",
})

Window:EditOpenButton({
    Title = "YX-XXX",
    Icon = "crown",
    OnlyIcon = false,
    CornerRadius = UDim.new(1, 0),
    StrokeThickness = 4,
    Color = ColorSequence.new(
        Color3.fromHex("#FFFFFF"),
        Color3.fromHex("#000000")
    ),
    OnlyMobile = false,
    Draggable = true,
})

Window:Tag({
    Title = "v" .. WindUI.Version,
    Icon = "github",
    Color = Color3.fromHex("#1c1c1c"),
    Border = true,
})
_G.Window = Window
_G.WindUI = WindUI

loadstring(game:HttpGet("https://raw.githubusercontent.com/YirdeX-Dev/Miscs/refs/heads/main/YX-Wind_UI模块.lua"))()

local savedTheme        = _G.savedTheme
local ALLOWED_THEMES    = _G.ALLOWED_THEMES
local isAllowedTheme    = _G.isAllowedTheme
local ThemeMemory       = _G.ThemeMemory
local THEME_BACKGROUNDS = _G.THEME_BACKGROUNDS
local wallpaperFor      = _G.wallpaperFor
local onEnterTheme      = _G.onEnterTheme
local YXTheme           = _G.YXTheme
local addGradientBorder = _G.addGradientBorder
-- ============================================================
-- 5. 组件示例
-- ============================================================
local Colors = {
    Purple = Color3.fromHex("#7775F2"),
    Yellow = Color3.fromHex("#ECA201"),
    Green  = Color3.fromHex("#10C550"),
    Grey   = Color3.fromHex("#83889E"),
    Blue   = Color3.fromHex("#257AF7"),
    Red    = Color3.fromHex("#EF4F1D"),
}

-- ---------- 标签页：基础组件 ----------
-- ---------- 标签页：基础组件 ----------
local BasicTab = Window:Tab({
    Title = "基础组件",
    Icon = "lucide:component",
    IconColor = Colors.Grey,
    IconShape = "Square",
    Border = true,
})

-- ---------- 标签页：特殊组件 ----------
local SpecialTab = Window:Tab({
    Title = "特殊组件",
    Icon = "lucide:sparkles",
    IconColor = Colors.Yellow,
    IconShape = "Square",
    Border = true,
})

-- ---------- 标签页：弹窗与通知 ----------
local UITab = Window:Tab({
    Title = "弹窗 / 通知",
    Icon = "lucide:bell",
    IconColor = Colors.Purple,
    IconShape = "Square",
    Border = true,
})

-- ---------- 标签页：样式示例 ----------
local LockedTab = Window:Tab({
    Title = "样式示例",
    Icon = "lucide:palette",
    IconColor = Colors.Blue,
    IconShape = "Square",
    Border = true,
})
-- 段落说明
BasicTab:Paragraph({
    Title = "基础组件演示",
    Desc = "下面是 WindUI 的常用基础组件：按钮、开关、输入框、滑块。",
    Image = "solar:info-circle-bold",
    ImageSize = 40,
    Justify = "Center",
    Color = "Blue",
})

BasicTab:Section({ Title = "按钮 Button" })

BasicTab:Button({
    Title = "普通按钮",
    Desc = "点击触发回调",
    Icon = "mouse-pointer-click",
    Justify = "Center",
    Callback = function()
        print("普通按钮被点击")
    end,
})

BasicTab:Space()

local HighlightButton
HighlightButton = BasicTab:Button({
    Title = "高亮按钮",
    Icon = "sparkles",
    Justify = "Center",
    Callback = function()
        HighlightButton:Highlight()
        WindUI:Notify({ Title = "高亮", Content = "按钮闪光效果", Icon = "sparkles" })
    end,
})

BasicTab:Divider()

BasicTab:Section({ Title = "开关 Toggle" })

BasicTab:Toggle({
    Title = "普通开关",
    Desc = "开 / 关",
    Value = false,
    Callback = function(state)
        print("开关状态：", state)
    end,
})

BasicTab:Space()

BasicTab:Toggle({
    Title = "复选框",
    Desc = "Checkbox 样式",
    Type = "Checkbox",
    Value = true,
    Callback = function(state)
        print("复选框：", state)
    end,
})

BasicTab:Section({ Title = "输入框 Input" })

BasicTab:Input({
    Title = "文本输入",
    Placeholder = "请输入内容...",
    InputIcon = "pencil",
    Callback = function(text)
        print("输入：", text)
    end,
})

BasicTab:Space()

BasicTab:Input({
    Title = "多行文本域",
    Type = "Textarea",
    Placeholder = "多行输入...",
    Callback = function(text)
        print("文本域：", text)
    end,
})

BasicTab:Section({ Title = "滑块 Slider" })

BasicTab:Slider({
    Title = "数值滑块",
    Desc = "拖动调整数值",
    IsTooltip = true,
    IsTextbox = true,
    Width = 200,
    Step = 1,
    Value = { Min = 0, Max = 100, Default = 50 },
    Callback = function(value)
        print("滑块值：", value)
    end,
})

SpecialTab:Section({ Title = "下拉菜单 Dropdown" })

SpecialTab:Dropdown({
    Title = "单选下拉",
    Desc = "选择一个选项",
    Values = { "选项 A", "选项 B", "选项 C" },
    Value = "选项 A",
    Callback = function(value)
        print("单选：", value)
    end,
})

SpecialTab:Space()

SpecialTab:Dropdown({
    Title = "多选下拉",
    Desc = "可多选",
    Values = { "苹果", "香蕉", "橘子", "葡萄" },
    Multi = true,
    AllowNone = true,
    Value = { "苹果" },
    Callback = function(values)
        print("多选：", table.concat(values, ", "))
    end,
})

SpecialTab:Space()

SpecialTab:Dropdown({
    Title = "高级下拉（带图标/描述）",
    Values = {
        { Title = "新建文件", Desc = "创建一个新文件", Icon = "file-plus", Callback = function() print("新建") end },
        { Title = "复制链接", Desc = "复制文件链接", Icon = "copy", Callback = function() print("复制") end },
        { Type = "Divider" },
        { Title = "删除文件", Desc = "永久删除", Icon = "trash", Callback = function() print("删除") end },
    },
})

SpecialTab:Section({ Title = "取色器 Colorpicker" })

SpecialTab:Colorpicker({
    Title = "颜色选择",
    Desc = "选择颜色",
    Default = Color3.fromHex("#30ff6a"),
    Transparency = 0,
    Callback = function(color)
        print("颜色：", color)
    end,
})

SpecialTab:Section({ Title = "按键绑定 Keybind" })

SpecialTab:Keybind({
    Title = "快捷键",
    Desc = "设置打开面板的快捷键",
    Value = "G",
    Callback = function(key)
        local k = Enum.KeyCode[key]
        if k then Window:SetToggleKey(k) end
    end,
})

SpecialTab:Section({ Title = "图片 Image" })

SpecialTab:Image({
    Image = "https://repository-images.githubusercontent.com/880118829/22c020eb-d1b1-4b34-ac4d-e33fd88db38d",
    AspectRatio = "16:9",
    Radius = 9,
})

SpecialTab:Section({ Title = "分组 Group" })

local Grp = SpecialTab:Group({})
Grp:Button({ Title = "分组按钮 1", Justify = "Center", Callback = function() print("分组1") end })
Grp:Space()
Grp:Toggle({ Title = "分组开关", Callback = function(v) print("分组开关", v) end })

UITab:Button({
    Title = "弹出通知 Notify",
    Icon = "bell",
    Justify = "Center",
    Callback = function()
        WindUI:Notify({
            Title = "通知标题",
            Content = "这是一条通知内容",
            Icon = "solar:bell-bold",
            Duration = 5,
            CanClose = true,
        })
    end,
})

UITab:Space()

UITab:Button({
    Title = "弹出对话框 Popup",
    Icon = "message-square",
    Justify = "Center",
    Callback = function()
        WindUI:Popup({
            Title = "欢迎",
            Icon = "bird",
            Content = "这是一个弹窗对话框",
            Buttons = {
                { Title = "确定", Variant = "Primary", Callback = function() print("确定") end },
                { Title = "取消", Variant = "Tertiary", Callback = function() print("取消") end },
            },
        })
    end,
})

UITab:Space()

UITab:Paragraph({
    Title = "段落组件 Paragraph",
    Desc = "带有标题、描述、缩略图与按钮的富文本组件。",
    Image = "solar:info-circle-bold",
    ImageSize = 48,
    Justify = "Center",
    Color = "Green",
    Buttons = {
        { Title = "了解更多", Icon = "link", Callback = function() print("了解更多") end },
    },
})

LockedTab:Section({ Title = "下深上浅 / 主题适配" })

LockedTab:Button({
    Title = "彩色按钮",
    Desc = "使用主题色",
    Color = Color3.fromHex("#305dff"),
    Justify = "Center",
    Callback = function() end,
})

LockedTab:Space()

LockedTab:Toggle({
    Title = "开关（主题渐变底）",
    Desc = "开关底色跟随主题上深下浅",
    Callback = function(v) print("主题开关", v) end,
})

LockedTab:Space()

LockedTab:Colorpicker({
    Title = "主题取色",
    Default = Color3.fromHex("#7775F2"),
    Callback = function(c) print(c) end,
})

-- 窗口尺寸缩放（可选）
-- Window:SetUIScale(0.9)

print("[YX] WindUI 示例已加载，组件齐全。")
local settings = Window:Tab({
    Title = "设置",
    Desc = "UI设置",
    Icon = "settings",
    IconThemed = true,
    ShowTabTitle = false,
    Border = true,
})

local Keybind = settings:Keybind({
    Title = "PC窗口切换",
    Value = "V",
    Locked = false,
    Callback = function(key)
        Window:Toggle()
    end
})

local function currentThemeName()
    local ok, name = pcall(function()
        local creator = WindUI.Creator
        if creator and type(creator.Theme) == "table" and type(creator.Theme.Name) == "string" then
            return creator.Theme.Name
        end
        if type(WindUI.Theme) == "table" and type(WindUI.Theme.Name) == "string" then
            return WindUI.Theme.Name
        end
        return WindUI:GetCurrentTheme()
    end)
    if ok and isAllowedTheme(name) then
        return name
    end
    return ALLOWED_THEMES[1] or "芙宁娜"
end

local initialTheme = currentThemeName()

local themeDropdown = settings:Dropdown({
    Title = "选择主题",
    Values = ALLOWED_THEMES,
    Value = table.find(ALLOWED_THEMES, initialTheme) or 1,
    Flag = "ui_theme",
    Callback = function(themeName)
        if not isAllowedTheme(themeName) then
            return
        end
        WindUI:SetTheme(themeName)
        ThemeMemory.save(themeName)
        WindUI:Notify({
            Title = "主题已切换",
            Content = "当前主题: " .. themeName,
            Duration = 2,
        })
    end,
})

task.spawn(function()
    task.wait(0.35)
    local ok, saved = pcall(function()
        return themeDropdown.Value
    end)
    local value = (ok and type(saved) == "string") and saved or ""
    if not isAllowedTheme(value) then
        value = initialTheme
        pcall(function() themeDropdown:Select(value) end)
    end
    task.wait(0.1)
    if currentThemeName() ~= value then
        WindUI:SetTheme(value)
    end
end)

local ConfigManager = Window.ConfigManager

do
    local CFG_FOLDER    = "YX-中文"
    local AUTOLOAD_FILE = CFG_FOLDER .. "/yx_autoload_config.txt"

    local function readAutoLoad()
        if not (isfile and readfile and isfile(AUTOLOAD_FILE)) then return nil end
        local ok, v = pcall(function() return readfile(AUTOLOAD_FILE) end)
        if ok and type(v) == "string" and v ~= "" then return v end
        return nil
    end

    local function writeAutoLoad(name)
        if not writefile then return end
        pcall(function()
            if isfolder and makefolder and not isfolder(CFG_FOLDER) then
                makefolder(CFG_FOLDER)
            end
            if name then
                writefile(AUTOLOAD_FILE, name)
            elseif delfile and isfile(AUTOLOAD_FILE) then
                delfile(AUTOLOAD_FILE)
            end
        end)
    end

    local function listNames()
        local names = {}
        if ConfigManager and type(ConfigManager.AllConfigs) == "function" then
            pcall(function() names = ConfigManager:AllConfigs() or {} end)
        end
        table.sort(names)
        return names
    end

    local function findConfig(name)
        if not ConfigManager then return nil end
        local cfg = nil
        pcall(function()
            cfg = ConfigManager.Configs and ConfigManager.Configs[name] or nil
            if not cfg then cfg = ConfigManager:Config(name, false) end
        end)
        return cfg
    end

    local cfgSection = settings:Section({
        Title = "配置管理",
        Icon   = "settings",
        Opened = true,
        TextXAlignment = "Left",
        Box = true,
        BoxBorder = true,
    })

    local nameInput = cfgSection:Input({
        Title       = "配置名",
        Placeholder = "输入你的配置名",
    })

    local function fullName()
        local n = tostring(nameInput.Value or "")
        n = n:gsub("^%s+", ""):gsub("%s+$", "")
        if n == "" then return nil end
        return n
    end

    local cfgDropdown = cfgSection:Dropdown({
        Title    = "选择配置",
        Values   = listNames(),
        Callback = function() end,
    })

    cfgSection:Button({
        Title = "创建配置",
        Icon  = "plus",
        Callback = function()
            local fn = fullName()
            if not fn then
                WindUI:Notify({ Title = "配置", Content = "请先输入配置名", Duration = 2 })
                return
            end
            local ok, err = pcall(function()
                local cfg = ConfigManager:Config(fn, false)
                cfg:Save()
            end)
            if ok then
                pcall(function() cfgDropdown:Refresh(listNames()) end)
                WindUI:Notify({ Title = "配置已创建", Content = fn, Duration = 2 })
            else
                WindUI:Notify({ Title = "创建失败", Content = tostring(err), Duration = 3 })
            end
        end,
    })

    cfgSection:Button({
        Title = "应用当前配置",
        Icon  = "check",
        Callback = function()
            local fn = cfgDropdown.Value
            if type(fn) ~= "string" or fn == "" then
                WindUI:Notify({ Title = "配置", Content = "请先选择配置", Duration = 2 })
                return
            end
            local cfg = findConfig(fn)
            local ok, err = pcall(function() return cfg and cfg:Load() end)
            if ok and cfg then
                WindUI:Notify({ Title = "配置已应用", Content = fn, Duration = 2 })
            else
                WindUI:Notify({ Title = "应用失败", Content = tostring(err), Duration = 3 })
            end
        end,
    })

    cfgSection:Button({
        Title = "删除当前配置",
        Icon  = "trash-2",
        Callback = function()
            local fn = cfgDropdown.Value
            if type(fn) ~= "string" or fn == "" then
                WindUI:Notify({ Title = "配置", Content = "请先选择配置", Duration = 2 })
                return
            end
            local cfg = findConfig(fn)
            local ok, err = pcall(function() return cfg and cfg:Delete() end)
            if readAutoLoad() == fn then writeAutoLoad(nil) end
            pcall(function() cfgDropdown:Refresh(listNames()) end)
            if ok and cfg then
                WindUI:Notify({ Title = "配置已删除", Content = fn, Duration = 2 })
            else
                WindUI:Notify({ Title = "删除失败", Content = tostring(err), Duration = 3 })
            end
        end,
    })

    local autoToggle = cfgSection:Toggle({
        Title = "自动加载当前配置",
        Icon  = "rotate-cw",
        Value = (readAutoLoad() ~= nil),
        Callback = function(state)
            if state then
                local fn = cfgDropdown.Value
                if type(fn) == "string" and fn ~= "" then
                    writeAutoLoad(fn)
                    WindUI:Notify({ Title = "自动加载", Content = "已记住：" .. fn, Duration = 2 })
                else
                    writeAutoLoad(nil)
                end
            else
                writeAutoLoad(nil)
            end
        end,
    })

    task.spawn(function()
        task.wait(0.8)
        local fn = readAutoLoad()
        if not fn then return end
        local exists = false
        for _, n in ipairs(listNames()) do
            if n == fn then exists = true break end
        end
        if not exists then return end
        local cfg = findConfig(fn)
        pcall(function() return cfg and cfg:Load() end)
        WindUI:Notify({ Title = "自动加载配置", Content = fn, Duration = 3 })
    end)
end
