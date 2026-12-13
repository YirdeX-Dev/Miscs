--[[
    YX · 窗口边框渐变模块（链接接入版）
    功能：窗口圆角 19 + 黑白渐变边框（上黑/中白/下黑）
    接入：主脚本建好窗口后
        _G.Window = Window
        _G.WindUI = WindUI
        loadstring(game:HttpGet("本模块链接"))()
]]

local WindUI = _G.WindUI
if type(WindUI) ~= "table" then
    error("[YX边框] 缺失 _G.WindUI（主脚本须先写 _G.WindUI = WindUI）")
end

local Run = game:GetService("RunService")
local done = setmetatable({}, { __mode = "k" })

-- 黑白渐变色序：黑 -> 白 -> 白 -> 黑
local function borderColors()
    return ColorSequence.new({
        ColorSequenceKeypoint.new(0,    Color3.fromHex("#000000")),
        ColorSequenceKeypoint.new(0.35, Color3.fromHex("#FFFFFF")),
        ColorSequenceKeypoint.new(0.65, Color3.fromHex("#FFFFFF")),
        ColorSequenceKeypoint.new(1,    Color3.fromHex("#000000")),
    })
end

local function apply(mc)
    if typeof(mc) ~= "Instance" then return end
    if done[mc] then return end

    -- 圆角 19：覆盖已有 UICorner
    local corner = mc:FindFirstChildOfClass("UICorner")
    if not corner then
        corner = Instance.new("UICorner")
        corner.Parent = mc
    end
    corner.CornerRadius = UDim.new(0, 19)

    -- 边框渐变
    local stroke = mc:FindFirstChild("YX_WindowStroke")
    if not stroke then
        stroke = Instance.new("UIStroke")
        stroke.Name = "YX_WindowStroke"
        stroke.Thickness = 2
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke.Transparency = 0
        stroke.Parent = mc
    end
    stroke.Color = Color3.new(1, 1, 1)

    local grad = stroke:FindFirstChild("YX_WindowGrad")
    if not grad then
        grad = Instance.new("UIGradient")
        grad.Name = "YX_WindowGrad"
        grad.Parent = stroke
    end
    grad.Rotation = 90
    grad.Color = borderColors()

    done[mc] = true
end

local function scan()
    local gui = WindUI.ScreenGui
    if typeof(gui) ~= "Instance" then return end
    for _, d in ipairs(gui:GetDescendants()) do
        if d.Name == "MainContainer" then
            apply(d)
        end
    end
end

scan()

-- 持续监听新窗口/重绘
pcall(function()
    local gui = WindUI.ScreenGui
    if typeof(gui) == "Instance" then
        gui.DescendantAdded:Connect(function(inst)
            if inst.Name == "MainContainer" then
                task.defer(function() apply(inst) end)
            end
        end)
    end
end)

-- 心跳维持圆角与渐变，防止库刷新覆盖
Run.RenderStepped:Connect(function()
    for mc in pairs(done) do
        if mc.Parent then
            local corner = mc:FindFirstChildOfClass("UICorner")
            if corner and corner.CornerRadius.Offset ~= 19 then
                corner.CornerRadius = UDim.new(0, 19)
            end
        else
            done[mc] = nil
        end
    end
end)

return true