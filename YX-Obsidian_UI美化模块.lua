local cloneref = (cloneref or clonereference or function(instance: any) return instance end)
local clonefunction = (clonefunction or copyfunction or function(func) return func end)

local HttpService: HttpService = cloneref(game:GetService("HttpService"))

local isfolder, isfile, listfiles = isfolder, isfile, listfiles
local isfolder_copy, isfile_copy, listfiles_copy = clonefunction(isfolder), clonefunction(isfile), clonefunction(listfiles)

local isfolder_success, isfolder_error = pcall(function()
        return isfolder_copy("test" .. tostring(math.random(1000000, 9999999)))
end)

if isfolder_success == false or typeof(isfolder_error) ~= "boolean" then
        isfolder = function(folder)
                local success, data = pcall(isfolder_copy, folder)
                return (if success then data else false)
        end

        isfile = function(file)
                local success, data = pcall(isfile_copy, file)
                return (if success then data else false)
        end

        listfiles = function(folder)
                local success, data = pcall(listfiles_copy, folder)
                return (if success then data else {})
        end
end

local ContrastWarnThreshold = 4.5
local SrgbLinearThreshold = 0.03928
local SrgbLinearDivisor = 12.92
local SrgbGammaOffset = 0.055
local SrgbGammaScale = 1.055
local SrgbGammaExponent = 2.4
local LuminanceRedWeight, LuminanceGreenWeight, LuminanceBlueWeight = 0.2126, 0.7152, 0.0722
local ContrastRatioOffset = 0.05

local SchemeIndexes = { "FontColor", "MainColor", "AccentColor", "BackgroundColor", "OutlineColor" }

local ThemeManager = {
        Library = nil,
        Folder = "ObsidianLibSettings",
        AppliedToTab = false,
        DefaultThemeName = nil,
        ContrastLabel = nil,
        ContrastWasPoor = false,

        BuiltInThemes = {
                ["默认"] = {
                        1,
                        {
                                FontColor = "ffffff",
                                MainColor = "1a1a1a",
                                AccentColor = "ffffff",
                                BackgroundColor = "000000",
                                OutlineColor = "333333",
                                BackgroundImage = "https://raw.githubusercontent.com/YirdeX-Dev/Miscs/refs/heads/main/%E3%80%90%E5%93%B2%E9%A3%8E%E5%A3%81%E7%BA%B8%E3%80%91%E4%BA%94%E6%9D%A1%E6%82%9F-%E5%92%92%E6%9C%AF%E5%9B%9E%E6%88%98.jpg",
                        },
                },

                ["芙宁娜"] = {
                        2,
                        {
                                FontColor = "f2faff",
                                MainColor = "3f68cf",
                                AccentColor = "72c5fb",
                                BackgroundColor = "1d3570",
                                OutlineColor = "b8dcfb",
                                BackgroundImage = "https://raw.githubusercontent.com/YirdeX-Dev/Miscs/refs/heads/main/_%E5%93%B2%E9%A3%8E%E5%A3%81%E7%BA%B8_%E4%BA%8C%E6%AC%A1%E5%85%83-%E5%8E%9F%E7%A5%9E-%E6%B0%B4%E5%85%83%E7%B4%A0.jpg",
                                FontFace = "BuilderSans",
                        },
                },
        },
}

local function NormalizeThemeName(Name: any): any
        if Name == "Default" or Name == "default" then
                return "默认"
        end
        return Name
end

function ThemeManager:SetLibrary(Library)
        ThemeManager.Library = Library
end

local function Trim(Text: string)
        return Text:match("^%s*(.-)%s*$")
end

local function IsStringEmpty(String: string): boolean
        return if typeof(String) == "string" then Trim(String) == "" else true
end

local function IsValidFolderPath(Name: string): boolean
        return typeof(Name) == "string"
                and (
                        Trim(Name) ~= ""
                        and not Name:match("^%s*$")
                        and not Name:find('[<>:"|%?%*%z]')
                )
end

local function LinearizeChannel(Channel: number): number
        if Channel <= SrgbLinearThreshold then
                return Channel / SrgbLinearDivisor
        end
        return ((Channel + SrgbGammaOffset) / SrgbGammaScale) ^ SrgbGammaExponent
end

local function GetRelativeLuminance(Color: Color3): number
        local R = LinearizeChannel(Color.R)
        local G = LinearizeChannel(Color.G)
        local B = LinearizeChannel(Color.B)

        return LuminanceRedWeight * R + LuminanceGreenWeight * G + LuminanceBlueWeight * B
end

local function GetContrastRatio(ColorA: Color3, ColorB: Color3): number
        local LuminanceA = GetRelativeLuminance(ColorA)
        local LuminanceB = GetRelativeLuminance(ColorB)

        local Lighter = math.max(LuminanceA, LuminanceB)
        local Darker = math.min(LuminanceA, LuminanceB)

        return (Lighter + ContrastRatioOffset) / (Darker + ContrastRatioOffset)
end

local function IsValidThemeData(Data: any): boolean
        if typeof(Data) ~= "table" then
                return false
        end

        for _, SchemeIndex in SchemeIndexes do
                if typeof(Data[SchemeIndex]) ~= "string" then
                        return false
                end
        end

        return true
end

local function SplitPath(Path: string): { string }
        local Result = {}
        local Current = ""

        for Part in string.gmatch(Path, "[^/]+") do
                Current = if Current == "" then Part else (Current .. "/" .. Part)
                table.insert(Result, Current)
        end

        return Result
end

local function GetFolderPath(): false | string
        if IsStringEmpty(ThemeManager.Folder) then
                return false
        end
        return string.format("%s/themes", ThemeManager.Folder)
end

local GetCurrentThemesPath = GetFolderPath

local function GetThemePath(ThemeName: string): false | string
        local CurrentThemesPath = GetCurrentThemesPath()
        return if CurrentThemesPath == false then false else string.format("%s/%s.json", CurrentThemesPath, ThemeName)
end

local function DoesThemeExist(ThemeName: string, IncludeBuiltIn: boolean): boolean
        ThemeName = NormalizeThemeName(ThemeName)

        if ThemeManager.BuiltInThemes[ThemeName] then
                return true
        end

        local ThemePath = GetThemePath(ThemeName)
        return if ThemePath == false then false else isfile(ThemePath)
end

local function GetDefaultThemePath(): false | string
        local CurrentThemesPath = GetCurrentThemesPath()
        return if CurrentThemesPath == false then false else string.format("%s/default.txt", CurrentThemesPath)
end

function ThemeManager:GetPaths(): { string }
        local FolderPath = GetFolderPath()
        return if FolderPath == false then {} else SplitPath(FolderPath)
end

function ThemeManager:BuildFolderTree(SkipWhenCreated: boolean?)
        local Paths = ThemeManager:GetPaths()
        if #Paths == 0 then
                return false
        end

        if SkipWhenCreated == true then
                if isfolder(Paths[1]) then
                        return true
                end
        end

        for _, Path in Paths do
                if isfolder(Path) then
                        continue
                end
                makefolder(Path)
        end

        return true
end

function ThemeManager:CheckFolderTree()
        return ThemeManager:BuildFolderTree(true)
end

function ThemeManager:SetFolder(Folder: string)
        assert(IsValidFolderPath(Folder), "提供的路径无效")
        ThemeManager.Folder = Folder
        ThemeManager:BuildFolderTree()
end

function ThemeManager:ReloadCustomThemes()
        local SettingsPath = GetCurrentThemesPath()
        if SettingsPath == false then
                return {}
        end

        pcall(makefolder, SettingsPath)
        local SuccessList, Files = pcall(listfiles, SettingsPath)
        if not (SuccessList and typeof(Files) == "table") then
                ThemeManager.Library:Notify(string.format("加载主题列表失败：%s", tostring(Files)))
                return {}
        end

        local FileNames = {}
        for _, FilePath in Files do
                local RawFileName = FilePath:match("(.+)%..+$")
                if not RawFileName then
                        continue
                end

                local Position = RawFileName:gsub("\\", "/"):find("/[^/]*$")
                local FileName = Position and RawFileName:sub(Position + 1) or RawFileName
                if not FileName or FileName == "default" then
                        continue
                end

                table.insert(FileNames, FileName)
        end

        return FileNames
end

function ThemeManager:GetCustomTheme(ThemeName: string): any
        ThemeName = NormalizeThemeName(ThemeName)
        if IsStringEmpty(ThemeName) then
                return nil
        end

        local ThemePath = GetThemePath(ThemeName)
        if ThemePath == false or not isfile(ThemePath) then
                return nil
        end

        local SuccessRead, Content = pcall(readfile, ThemePath)
        if not SuccessRead then
                return nil
        end

        local SuccessDecode, Decoded = pcall(HttpService.JSONDecode, HttpService, Content)
        if not SuccessDecode or typeof(Decoded) ~= "table" then
                return nil
        end

        return Decoded
end

local function BuildCurrentThemeData(): { [string]: any }
        local Library = ThemeManager.Library
        local ThemeData = {
                FontFace = Library.Options.FontFace.Value,
                BackgroundImage = Library.Options.BackgroundImage.Value,
        }

        for _, SchemeIndex in SchemeIndexes do
                ThemeData[SchemeIndex] = Library.Options[SchemeIndex].Value:ToHex()
        end

        return ThemeData
end

function ThemeManager:SaveCustomTheme(ThemeName: string): any
        if IsStringEmpty(ThemeName) then
                return false, "提供的主题名无效"
        end
        if string.lower(ThemeName) == "default" then
                return false, "提供的主题名无效"
        end

        local ThemePath = GetThemePath(ThemeName)
        if ThemePath == false then
                return false, "提供的主题名无效"
        end

        ThemeManager:CheckFolderTree()

        local EncodedData, SuccessEncode, EncodeErrorMessage = ThemeManager:SaveJSON()
        if not SuccessEncode then
                return false, EncodeErrorMessage
        end

        local SuccessWrite, ErrorMessage = pcall(writefile, ThemePath, EncodedData)
        if not SuccessWrite then
                return false, "写入主题文件失败：" .. tostring(ErrorMessage)
        end

        return true
end

function ThemeManager:Delete(ThemeName: string): (boolean | string?)
        ThemeName = NormalizeThemeName(ThemeName)
        if IsStringEmpty(ThemeName) then
                return false, "未选择主题"
        end

        local ThemePath = GetThemePath(ThemeName)
        if ThemePath == false or not isfile(ThemePath) then
                return false, "主题文件不存在"
        end

        local SuccessDelete, ErrorMessage = pcall(delfile, ThemePath)
        if not SuccessDelete then
                return false, "删除主题文件失败：" .. tostring(ErrorMessage)
        end

        if ThemeName == ThemeManager.DefaultThemeName then
                ThemeManager:DeleteDefaultTheme()
        end

        return true
end

function ThemeManager:GetDefaultTheme(): (string, boolean, string?)
        ThemeManager:CheckFolderTree()

        local DefaultThemePath = GetDefaultThemePath()
        if DefaultThemePath == false then
                return "none", false, "提供的路径无效"
        end

        if not isfile(DefaultThemePath) then
                return "none", false, "未设置默认主题"
        end

        local SuccessRead, DefaultThemeName = pcall(readfile, DefaultThemePath)
        if not (SuccessRead and typeof(DefaultThemeName) == "string") then
                return "none", false, DefaultThemeName
        end

        DefaultThemeName = NormalizeThemeName(DefaultThemeName)

        local ConfigExists = DoesThemeExist(DefaultThemeName, true)
        if not ConfigExists then
                return "none", false, "未找到主题文件"
        end

        ThemeManager.DefaultThemeName = DefaultThemeName
        return DefaultThemeName, true
end

function ThemeManager:SetDefaultTheme(Theme: any)
        assert(ThemeManager.Library, "库未设置，请先调用 ThemeManager:SetLibrary(Library)。")
        assert(not ThemeManager.AppliedToTab, "将 ThemeManager 应用到标签页后，不能再设置默认主题！")

        local Library = ThemeManager.Library
        local DefaultThemeData = ThemeManager.BuiltInThemes["默认"][2]
        local LibraryScheme = {}
        local FinalTheme = {}

        for _, SchemeIndex in SchemeIndexes do
                local IndexData = Theme[SchemeIndex]
                local IndexType = typeof(IndexData)

                if IndexType == "Color3" then
                        LibraryScheme[SchemeIndex] = IndexData
                        FinalTheme[SchemeIndex] = string.format("#%s", IndexData:ToHex())
                elseif IndexType == "string" then
                        LibraryScheme[SchemeIndex] = Color3.fromHex(IndexData)
                        FinalTheme[SchemeIndex] = if IndexData:sub(1, 1) == "#" then IndexData else string.format("#%s", IndexData)
                else
                        local Value = DefaultThemeData[SchemeIndex]
                        LibraryScheme[SchemeIndex] = Color3.fromHex(Value)
                        FinalTheme[SchemeIndex] = Value
                end
        end

        local FontFace = Theme["FontFace"]
        local FontFaceType = typeof(FontFace)

        if FontFaceType == "EnumItem" then
                LibraryScheme.Font = Font.fromEnum(FontFace)
                FinalTheme.FontFace = FontFace.Name
        elseif FontFaceType == "string" then
                LibraryScheme.Font = Font.fromEnum(Enum.Font[FontFace] :: Enum.Font)
                FinalTheme.FontFace = FontFace
        else
                LibraryScheme.Font = Font.fromEnum(Enum.Font.Code)
                FinalTheme.FontFace = "Code"
        end

        for _, DefaultSchemeColor in { "RedColor", "DestructiveColor", "DarkColor", "WhiteColor" } do
                LibraryScheme[DefaultSchemeColor] = Library.Scheme[DefaultSchemeColor]
        end

        Library.Scheme = LibraryScheme
        ThemeManager.BuiltInThemes["默认"] = { 1, FinalTheme }
        Library:UpdateColorsUsingRegistry()
end

function ThemeManager:SaveDefault(ThemeName: string): (boolean, string?)
        ThemeName = NormalizeThemeName(ThemeName)
        if IsStringEmpty(ThemeName) then
                return false, "未选择主题"
        end

        ThemeManager:CheckFolderTree()

        local DefaultThemePath = GetDefaultThemePath()
        if DefaultThemePath == false then
                return false, "提供的路径无效"
        end

        if not DoesThemeExist(ThemeName, true) then
                return false, "主题不存在"
        end

        local SuccessWrite, ErrorMessage = pcall(writefile, DefaultThemePath, ThemeName)
        if not SuccessWrite then
                return false, ErrorMessage
        end

        ThemeManager.DefaultThemeName = ThemeName
        return true
end

function ThemeManager:LoadDefault()
        local ThemeName, Success, FetchErrorMessage = ThemeManager:GetDefaultTheme()
        if not Success or FetchErrorMessage then
                if FetchErrorMessage ~= "未设置默认主题" then
                        ThemeManager.Library:Notify(string.format("应用默认主题失败：%s", FetchErrorMessage))
                end
                return
        end

        if not ThemeManager:GetCustomTheme(ThemeName) then
                ThemeManager.Library.Options.ThemeManager_ThemeList:SetValue(ThemeName)
                return
        end

        local SuccessLoad, LoadErrorMessage = ThemeManager:ApplyTheme(ThemeName)
        if not SuccessLoad then
                ThemeManager.Library:Notify(string.format("应用默认主题失败：%s", LoadErrorMessage))
                return
        end

        ThemeManager.Library:Notify(string.format("已成功应用默认主题 %q", ThemeName))
end

function ThemeManager:DeleteDefaultTheme(): (boolean, string?)
        ThemeManager:CheckFolderTree()

        local DefaultThemePath = GetDefaultThemePath()
        if DefaultThemePath == false then
                return false, "提供的路径无效"
        end

        if not isfile(DefaultThemePath) then
                return false, "未设置默认主题"
        end

        local SuccessDelete, ErrorMessage = pcall(delfile, DefaultThemePath)
        if not SuccessDelete then
                return false, ErrorMessage
        end

        ThemeManager.DefaultThemeName = nil
        return true
end

function ThemeManager:GetContrastReport(): { Ratio: number, PairName: string, Passes: boolean }
        local Library = ThemeManager.Library
        local FontColorOption = Library.Options.FontColor
        local BackgroundColorOption = Library.Options.BackgroundColor
        local MainColorOption = Library.Options.MainColor

        if not (FontColorOption and BackgroundColorOption and MainColorOption) then
                return { Ratio = math.huge, PairName = "", Passes = true }
        end

        local FontColor = FontColorOption.Value
        local Surfaces = {
                { Name = "字体颜色与背景颜色", Color = BackgroundColorOption.Value },
                { Name = "字体颜色与主颜色", Color = MainColorOption.Value },
        }

        local WorstRatio, WorstName = math.huge, ""
        for _, Surface in Surfaces do
                local Ratio = GetContrastRatio(FontColor, Surface.Color)
                if Ratio < WorstRatio then
                        WorstRatio = Ratio
                        WorstName = Surface.Name
                end
        end

        return {
                Ratio = WorstRatio,
                PairName = WorstName,
                Passes = WorstRatio >= ContrastWarnThreshold,
        }
end

function ThemeManager:UpdateContrastWarning()
        local ContrastLabel = ThemeManager.ContrastLabel
        if not ContrastLabel or ContrastLabel.Destroyed then
                return
        end

        local Library = ThemeManager.Library
        local Report = ThemeManager:GetContrastReport()

        local TextLabel = ContrastLabel.TextLabel
        if not Library.Registry[TextLabel] then
                Library:AddToRegistry(TextLabel, {})
        end

        if Report.Passes then
                ContrastLabel:SetText(string.format("对比度检查：良好（%.1f:1）", Report.Ratio))
                TextLabel.TextColor3 = Library.Scheme.FontColor
                Library.Registry[TextLabel].TextColor3 = "FontColor"
        else
                ContrastLabel:SetText(string.format(
                        "对比度过低（%.1f:1）：%s。建议至少 %.1f:1 以保持文字可读。",
                        Report.Ratio,
                        Report.PairName,
                        ContrastWarnThreshold
                ))
                TextLabel.TextColor3 = Library.Scheme.RedColor
                Library.Registry[TextLabel].TextColor3 = "RedColor"

                if not ThemeManager.ContrastWasPoor then
                        Library:Notify({
                                Title = "低对比度主题",
                                Description = string.format(
                                        "你的 %s 对比度为 %.1f:1，低于建议的 %.1f:1，文字可能难以阅读。",
                                        Report.PairName,
                                        Report.Ratio,
                                        ContrastWarnThreshold
                                ),
                                Time = 10,
                        })
                end
        end

        ThemeManager.ContrastWasPoor = not Report.Passes
end

function ThemeManager:ThemeUpdate()
        local Library = ThemeManager.Library

        for _, SchemeIndex in SchemeIndexes do
                local Element = Library.Options[SchemeIndex]
                if not Element then
                        continue
                end
                Library.Scheme[SchemeIndex] = Element.Value
        end

        Library:UpdateColorsUsingRegistry()
        ThemeManager:UpdateContrastWarning()
end

function ThemeManager:ApplyThemeData(ThemeData: any): (boolean, string?)
        if typeof(ThemeData) ~= "table" then
                return false, "主题数据无效"
        end

        local Library = ThemeManager.Library

        for Index, Value in ThemeData do
                if Index == "VideoLink" then
                        continue
                end

                local Element = Library.Options[Index]
                local FinalValue = Value

                if Index == "FontFace" then
                        if typeof(Value) ~= "string" or not Enum.Font[Value] then
                                continue
                        end
                        ThemeManager.Library:SetFont(Enum.Font[Value])
                elseif Index == "BackgroundImage" then
                        if typeof(Value) ~= "string" then
                                continue
                        end
                        ThemeManager.Library:SetBackgroundImage(Value)
                elseif table.find(SchemeIndexes, Index) then
                        local SuccessColor, Color = pcall(Color3.fromHex, Value)
                        if not SuccessColor then
                                continue
                        end
                        FinalValue = Color
                        Library.Scheme[Index] = FinalValue
                else
                        continue
                end

                if Element then
                        Element:SetValue(FinalValue)
                end
        end

        ThemeManager:ThemeUpdate()
        return true
end

function ThemeManager:ApplyTheme(ThemeName: string)
        ThemeName = NormalizeThemeName(ThemeName)
        if IsStringEmpty(ThemeName) then
                return false, "未选择主题"
        end

        local CustomThemeData = ThemeManager:GetCustomTheme(ThemeName)
        local Data = CustomThemeData or ThemeManager.BuiltInThemes[ThemeName]
        if not Data then
                return false, "未找到主题"
        end

        local ThemeData = CustomThemeData or Data[2]
        return ThemeManager:ApplyThemeData(ThemeData)
end

function ThemeManager:SaveJSON(): (string, boolean, string?)
        local ThemeData = BuildCurrentThemeData()
        local SuccessEncode, EncodedData = pcall(HttpService.JSONEncode, HttpService, ThemeData)
        if not SuccessEncode then
                return "", false, "数据编码失败"
        end

        return EncodedData, true
end

function ThemeManager:LoadJSON(Content: string): (boolean, string?)
        if IsStringEmpty(Content) then
                return false, "未提供 JSON"
        end

        local SuccessDecode, Decoded = pcall(HttpService.JSONDecode, HttpService, Content)
        if not SuccessDecode or not IsValidThemeData(Decoded) then
                return false, "主题数据解码失败"
        end

        return ThemeManager:ApplyThemeData(Decoded)
end

local function ShowDialog(
        Condition: () -> boolean,
        Index: string,
        Title: string,
        Description: string,
        DestructiveText: string,
        DestructiveAction: () -> nil
)
        if Condition() == false then
                return DestructiveAction()
        end

        return ThemeManager.Library.Window:AddDialog(Index, {
                Title = Title,
                Description = Description,
                AutoDismiss = false,
                FooterButtons = {
                        Cancel = {
                                Title = "取消",
                                Variant = "Ghost",
                                Order = 1,
                                Callback = function(Dialog)
                                        Dialog:Dismiss()
                                end,
                        },
                        DestructiveAction = {
                                Title = DestructiveText,
                                Variant = "Destructive",
                                Order = 2,
                                Callback = function(Dialog)
                                        Dialog:Dismiss()
                                        DestructiveAction()
                                end,
                        },
                },
        })
end

function ThemeManager:CreateThemeManager(Themesbox: any)
        assert(ThemeManager.Library, "库未设置，请先调用 ThemeManager:SetLibrary(Library)。")

        local BuiltInThemesNames = {}
        for Name, _ThemeData in ThemeManager.BuiltInThemes do
                table.insert(BuiltInThemesNames, Name)
        end

        local CustomThemeList, CustomThemeName, ThemeList, FontFace, BackgroundImage, DefaultThemeLabel, ThemeJSONInput

        local function RefreshList()
                CustomThemeList:SetValues(ThemeManager:ReloadCustomThemes())
                CustomThemeList:SetValue(nil)
                ThemeList:SetValues(BuiltInThemesNames)
        end

        local function RefreshDefaultThemeLabel()
                local DefaultThemeName, _Success, _ErrorMessage = ThemeManager:GetDefaultTheme()
                DefaultThemeLabel:SetText(string.format("当前默认主题：%s", DefaultThemeName))
                if CustomThemeList then
                        RefreshList()
                end
        end

        table.sort(BuiltInThemesNames, function(IndexA, IndexB)
                return ThemeManager.BuiltInThemes[IndexA][1] < ThemeManager.BuiltInThemes[IndexB][1]
        end)

        local function CreateColorOption(Text, SchemeIndex)
                Themesbox:AddLabel(Text):AddColorPicker(SchemeIndex, {
                        Default = ThemeManager.Library.Scheme[SchemeIndex],
                })
                return ThemeManager.Library.Options[SchemeIndex]
        end

        local BackgroundColor = CreateColorOption("Background color", "BackgroundColor")
        local MainColor = CreateColorOption("Main color", "MainColor")
        local AccentColor = CreateColorOption("Accent color", "AccentColor")
        local OutlineColor = CreateColorOption("Outline color", "OutlineColor")
        local FontColor = CreateColorOption("Font color", "FontColor")

        ThemeManager.ContrastLabel = Themesbox:AddLabel({
                Text = "对比度检查：不适用",
                DoesWrap = true,
        })

        Themesbox:AddDropdown("FontFace", {
                Text = "字体",
                Default = "Code",
                Values = {
                        "BuilderSans",
                        "Code",
                        "Fantasy",
                        "Gotham",
                        "Jura",
                        "Roboto",
                        "RobotoMono",
                        "SourceSans",
                },
                AllowNull = false,
                Multi = false,
        })

        Themesbox:AddInput("BackgroundImage", {
                Text = "背景图片",
                Default = "",
                Finished = true,
                ClearTextOnFocus = false,
                ClearTextOnBlur = false,
        })

        Themesbox:AddDivider()

        Themesbox:AddDropdown("ThemeManager_ThemeList", {
                Text = "主题列表",
                Values = BuiltInThemesNames,
                AllowNull = true,
                Multi = false,
                FormatDisplayValue = function(Value: any)
                        if Value ~= "默认" and Value == ThemeManager.DefaultThemeName then
                                return string.format("%s（默认）", Value)
                        end
                        return Value
                end,
                FormatListValue = function(Value: any)
                        if Value ~= "默认" and Value == ThemeManager.DefaultThemeName then
                                return string.format("%s（默认）", Value)
                        end
                        return Value
                end,
        })

        Themesbox:AddButton("设为默认", function()
                local ThemeName = ThemeList.Value
                ThemeManager:SaveDefault(ThemeName)
                ThemeManager.Library:Notify(string.format("已成功将默认主题设为 %q", ThemeName))
                RefreshDefaultThemeLabel()
        end)

        Themesbox:AddDivider()

        CustomThemeName = Themesbox:AddInput("ThemeManager_CustomThemeName", {
                Text = "自定义主题名称",
        })

        local function SaveThemeWithContrastCheck(Name: string, SuccessMessage: string, OnSaved: (() -> nil)?)
                local function DoSave()
                        local Success, ErrorMessage = ThemeManager:SaveCustomTheme(Name)
                        if not Success then
                                ThemeManager.Library:Notify(string.format("保存主题 %q 失败：%s", Name, ErrorMessage))
                                return
                        end

                        ThemeManager.Library:Notify(string.format(SuccessMessage, Name))
                        if OnSaved then
                                OnSaved()
                        end
                end

                local Report = ThemeManager:GetContrastReport()
                if Report.Passes then
                        DoSave()
                        return
                end

                ShowDialog(
                        function(): boolean
                                return true
                        end,
                        "ThemeManager_LowContrastSave",
                        "低对比度主题",
                        string.format(
                                "该主题的对比度为 %.1f:1（%s），低于建议的 %.1f:1，文字可能难以阅读。仍要保存吗？",
                                Report.Ratio,
                                Report.PairName,
                                ContrastWarnThreshold
                        ),
                        "仍要保存",
                        DoSave
                )
        end

        Themesbox:AddButton("创建主题", function()
                local Name = CustomThemeName.Value
                if IsStringEmpty(Name) then
                        ThemeManager.Library:Notify("主题名不能为空。")
                        return
                end
                if string.lower(Name) == "default" then
                        ThemeManager.Library:Notify("提供的主题名无效。")
                        return
                end

                ShowDialog(
                        function(): boolean
                                return ThemeManager:GetCustomTheme(Name) ~= nil
                        end,
                        "ThemeManager_CreateTheme",
                        "主题已存在",
                        string.format("名为 %q 的自定义主题已存在。覆盖将用当前颜色替换它。", Name),
                        "覆盖",
                        function()
                                SaveThemeWithContrastCheck(Name, "已成功创建主题 %q", RefreshList)
                        end
                )
        end)

        Themesbox:AddDivider()

        CustomThemeList = Themesbox:AddDropdown("ThemeManager_CustomThemeList", {
                Text = "自定义主题",
                Values = ThemeManager:ReloadCustomThemes(),
                AllowNull = true,
                Multi = false,
                FormatDisplayValue = function(Value: any)
                        if Value == ThemeManager.DefaultThemeName then
                                return string.format("%s（默认）", Value)
                        end
                        return Value
                end,
                FormatListValue = function(Value: any)
                        if Value == ThemeManager.DefaultThemeName then
                                return string.format("%s（默认）", Value)
                        end
                        return Value
                end,
        })

        Themesbox:AddButton("加载主题", function()
                local Name = CustomThemeList.Value
                if IsStringEmpty(Name) then
                        ThemeManager.Library:Notify("请先选择一个主题。")
                        return
                end

                ThemeManager:ApplyTheme(Name)
                ThemeManager.Library:Notify(string.format("已成功加载主题 %q", Name))
        end)

        Themesbox:AddButton("覆盖主题", function()
                local Name = CustomThemeList.Value
                if IsStringEmpty(Name) then
                        ThemeManager.Library:Notify("请先选择一个主题。")
                        return
                end

                ShowDialog(
                        function(): boolean
                                return true
                        end,
                        "ThemeManager_OverwriteTheme",
                        "覆盖主题",
                        string.format("确定要用当前颜色覆盖 %q 吗？此操作无法撤销。", Name),
                        "覆盖",
                        function()
                                SaveThemeWithContrastCheck(Name, "已成功覆盖主题 %q")
                        end
                )
        end)

        Themesbox:AddButton("删除主题", function()
                local Name = CustomThemeList.Value
                if IsStringEmpty(Name) then
                        ThemeManager.Library:Notify("请先选择一个主题。")
                        return
                end

                ShowDialog(
                        function(): boolean
                                return true
                        end,
                        "ThemeManager_DeleteTheme",
                        "删除主题",
                        string.format("确定要删除 %q 吗？此操作无法撤销。", Name),
                        "删除",
                        function()
                                local Success, ErrorMessage = ThemeManager:Delete(Name)
                                if not Success then
                                        ThemeManager.Library:Notify(string.format("删除主题失败：%s", ErrorMessage))
                                        return
                                end

                                ThemeManager.Library:Notify(string.format("已成功删除主题 %q", Name))
                                RefreshDefaultThemeLabel()
                        end
                )
        end)

        Themesbox:AddButton("刷新列表", RefreshList)

        Themesbox:AddButton("设为默认", function()
                local Name = CustomThemeList.Value
                if IsStringEmpty(Name) then
                        ThemeManager.Library:Notify("请先选择一个主题。")
                        return
                end

                ThemeManager:SaveDefault(Name)
                ThemeManager.Library:Notify(string.format("已成功将默认主题设为 %q", Name))
                RefreshDefaultThemeLabel()
        end)

        Themesbox:AddButton("重置默认", function()
                ShowDialog(
                        function(): boolean
                                return true
                        end,
                        "ThemeManager_ResetDefault",
                        "重置默认主题",
                        "确定要清除默认主题吗？下次加载时库将恢复为内置默认主题。",
                        "重置",
                        function()
                                local Success, ErrorMessage = ThemeManager:DeleteDefaultTheme()
                                if not Success then
                                        ThemeManager.Library:Notify(string.format("重置默认主题失败：%s", ErrorMessage))
                                        return
                                end

                                ThemeManager.Library:Notify("已成功重置默认主题。")
                                RefreshDefaultThemeLabel()
                        end
                )
        end)

        DefaultThemeLabel = Themesbox:AddLabel("当前默认主题：...", true)

        Themesbox:AddDivider()

        Themesbox:AddInput("ThemeManager_ThemeJSON", {
                Text = "主题 JSON",
        })

        Themesbox:AddButton("导入主题", function()
                local ThemeJSON = ThemeJSONInput.Value
                if IsStringEmpty(ThemeJSON) then
                        ThemeManager.Library:Notify("主题 JSON 不能为空")
                        return
                end

                ShowDialog(
                        function(): boolean
                                return true
                        end,
                        "ThemeManager_ImportTheme",
                        "导入主题",
                        "确定要导入此主题吗？当前颜色将被覆盖。",
                        "导入",
                        function()
                                local Success, ErrorMessage = ThemeManager:LoadJSON(ThemeJSON)
                                if not Success then
                                        ThemeManager.Library:Notify(string.format("导入主题失败：%s", ErrorMessage))
                                        return
                                end

                                ThemeManager.Library:Notify("已成功导入主题")
                        end
                )
        end)

        Themesbox:AddButton("导出当前主题", function()
                local EncodedData, Success, ErrorMessage = ThemeManager:SaveJSON()
                if not Success then
                        ThemeManager.Library:Notify(ErrorMessage)
                        return
                end

                ThemeJSONInput:SetValue(EncodedData)
                if setclipboard then
                        setclipboard(EncodedData)
                        ThemeManager.Library:Notify("已将主题复制到剪贴板")
                end
        end)

        CustomThemeList, CustomThemeName, ThemeList, FontFace, BackgroundImage, ThemeJSONInput =
                ThemeManager.Library.Options.ThemeManager_CustomThemeList,
                ThemeManager.Library.Options.ThemeManager_CustomThemeName,
                ThemeManager.Library.Options.ThemeManager_ThemeList,
                ThemeManager.Library.Options.FontFace,
                ThemeManager.Library.Options.BackgroundImage,
                ThemeManager.Library.Options.ThemeManager_ThemeJSON

        ThemeList:OnChanged(function()
                ThemeManager:ApplyTheme(ThemeList.Value)
        end)

        local function UpdateTheme()
                ThemeManager:ThemeUpdate()
        end

        BackgroundColor:OnChanged(UpdateTheme)
        MainColor:OnChanged(UpdateTheme)
        AccentColor:OnChanged(UpdateTheme)
        OutlineColor:OnChanged(UpdateTheme)
        FontColor:OnChanged(UpdateTheme)

        FontFace:OnChanged(function(Value)
                ThemeManager.Library:SetFont(Enum.Font[Value])
        end)

        BackgroundImage:OnChanged(function(Value)
                ThemeManager.Library:SetBackgroundImage(Value)
        end)

        ThemeManager:LoadDefault()
        ThemeManager:UpdateContrastWarning()
        ThemeManager.AppliedToTab = true
        RefreshDefaultThemeLabel()

        return Themesbox
end

function ThemeManager:CreateGroupBox(Tab: any, IconName: string)
        return Tab:AddGroupbox({
                Side = "Left",
                Name = "主题",
                IconName = IconName or "paintbrush",
        })
end

function ThemeManager:ApplyToTab(Tab: any, IconName: string)
        local Groupbox = ThemeManager:CreateGroupBox(Tab, IconName)
        return ThemeManager:CreateThemeManager(Groupbox)
end

function ThemeManager:ApplyToGroupbox(Groupbox: any)
        return ThemeManager:CreateThemeManager(Groupbox)
end

getgenv().ObsidianThemeManager = ThemeManager

return ThemeManager