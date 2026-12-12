-- ================================================================
-- 组件底色渐变：开关 / 按钮 / 通知 / 下拉 / 章节  上深下浅，跟随主题
-- ================================================================
for _, theme in pairs(WindUI.Themes) do
    local bg = theme.Background
    if type(bg) == "table" and bg.Color then
        local kp = bg.Color.Keypoints
        bg = kp[math.ceil(#kp / 2)].Value
    end
    for _, key in ipairs({ "Toggle", "ElementBackground", "Notification", "DropdownBackground", "SectionBoxBackground" }) do
        local c = theme[key]
        if type(c) == "table" and c.Color then
            local kp = c.Color.Keypoints
            c = kp[math.ceil(#kp / 2)].Value
        end
        if c == nil then c = bg end
        if typeof(c) == "Color3" then
            theme[key] = WindUI:Gradient({
                ["0"]   = { Color = c:Lerp(Color3.new(0, 0, 0), 0.42), Transparency = 0 },
                ["100"] = { Color = c:Lerp(Color3.new(1, 1, 1), 0.40), Transparency = 0 },
            }, { Rotation = 90 })
        end
    end
end
WindUI:SetTheme(WindUI:GetCurrentTheme())