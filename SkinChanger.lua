local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local ContentProvider = game:GetService("ContentProvider")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local Actors_m = require(ReplicatedStorage.Modules.Gameplay.Actors)

local SkinChangerCore = {
    Enabled = false,
    EnabledSurvivors = true,
    EnabledKillers = true,
    UseCustomAnimations = true,
    UseCustomSounds = true,
    SelectedSkins = { Killers = {}, Survivors = {} },
    Skins = { Killers = {}, Survivors = {} },
    AttachedRig = nil,
    AttachedWeld = nil,
    AttachedRigKey = nil,
    SyncConnection = nil,
    LifeAppConnection = nil,
    VisibilityConnections = {},
    OriginalTransparency = {},
    OriginalLocalTransparency = {},
    OriginalEnabled = {},
    OriginalCanCollide = {},
    OriginalMassless = {},
    LastAppliedSkin = nil,
    AnimationSkinKey = nil,
    ExecutionAnimationSkinKey = nil,
    ExecutionAnimationOverrides = {},
    SoundIdOverrides = {},
    VoiceLineIdOverrides = {},
    PendingSoundIdOverrides = setmetatable({}, { __mode = "k" }),
    WatchedSounds = setmetatable({}, { __mode = "k" }),
    OriginalSoundIds = setmetatable({}, { __mode = "k" }),
    SoundSkinKey = nil,
    WorkspaceSoundConnection = nil,
    ActorAnimationState = nil,
    WarnedNoRig = {},
    RemoteRigLoading = {},
    RemoteRigFailed = {},
    RemoteRigFailedTime = {},
    RemoteRigs = {},
}

local applySkin

local function scanSkins()
    local result = { Killers = {}, Survivors = {} }
    local assets = ReplicatedStorage:FindFirstChild("Assets")
    if not assets then return result end
    local skins = assets:FindFirstChild("Skins")
    if not skins then return result end

    local isJason = Workspace:GetAttribute("JasonSpecialDay")

    for _, cat in ipairs({ "Killers", "Survivors" }) do
        local cf = skins:FindFirstChild(cat)
        if cf then
            for _, charFolder in ipairs(cf:GetChildren()) do
                if charFolder:IsA("Folder") then
                    if charFolder.Name == "Slasher" and isJason then
                    else
                        for _, skinFolder in ipairs(charFolder:GetChildren()) do
                            if skinFolder:IsA("Folder") then
                                local cfg = skinFolder:FindFirstChild("Config")
                                if cfg and cfg:IsA("ModuleScript") then
                                    local ok, data = pcall(require, cfg)
                                    if ok and type(data) == "table" then
                                        table.insert(result[cat], {
                                            Category      = cat,
                                            CharacterName = charFolder.Name,
                                            SkinName      = skinFolder.Name,
                                            DisplayName   = data.DisplayName or skinFolder.Name,
                                            RenderImage   = data.RenderImage,
                                            Description   = data.Description,
                                            Config        = data,
                                            Folder        = skinFolder,
                                        })
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return result
end

local function detectCharacter()
    local char = Players.LocalPlayer.Character
    if not char then return nil end
    local assets = ReplicatedStorage:FindFirstChild("Assets")
    if not assets then return nil end
    local killers   = assets:FindFirstChild("Killers")
    local survivors = assets:FindFirstChild("Survivors")

    if killers and killers:FindFirstChild(char.Name)     then return "Killers",   char.Name end
    if survivors and survivors:FindFirstChild(char.Name) then return "Survivors", char.Name end

    for _, a in ipairs({ "KillerName","SurvivorName","CharacterName","Character","Killer","Survivor" }) do
        local v = char:GetAttribute(a)
        if type(v) == "string" then
            if killers and killers:FindFirstChild(v)     then return "Killers",   v end
            if survivors and survivors:FindFirstChild(v) then return "Survivors", v end
        end
    end
    return nil
end

local function normSoundValue(v)
    if type(v) == "string" then
        if v == "" or v == "rbxassetid://0" or v == "rbxasset://0" then return nil end
        return v
    end
    if type(v) == "number" then
        if v > 0 then return "rbxassetid://" .. tostring(math.floor(v)) end
        return nil
    end
    if type(v) == "table" then
        for _, key in ipairs({ "SoundId", "ID", "Id" }) do
            local value = v[key]
            if type(value) == "string" and value ~= "" and value ~= "rbxassetid://0" and value ~= "rbxasset://0" then
                return value
            end
            if type(value) == "number" and value > 0 then
                return "rbxassetid://" .. tostring(math.floor(value))
            end
        end
        for _, value in ipairs(v) do
            local normalized = normSoundValue(value)
            if normalized then return normalized end
        end
    end
    return nil
end

local function isValidAssetId(value)
    if type(value) ~= "string" then return false end
    return value:match("^rbxassetid://") ~= nil or value:match("^rbxasset://") ~= nil
end

local function resolveSoundReplacement(sound, requestedId)
    if not sound or sound.ClassName ~= "Sound" then return nil end
    local replacement = type(requestedId) == "string"
        and (SkinChangerCore.VoiceLineIdOverrides[requestedId] or SkinChangerCore.SoundIdOverrides[requestedId])
        or nil
    if replacement then return replacement end

    local sounds = SkinChangerCore.UseCustomSounds and SkinChangerCore.MergedCache and SkinChangerCore.MergedCache.Sounds
    if type(sounds) == "table" then
        local replacementByName = normSoundValue(sounds[sound.Name])
        if replacementByName then return replacementByName end
    end
    local voicelines = SkinChangerCore.UseCustomSounds and SkinChangerCore.MergedCache and SkinChangerCore.MergedCache.Voicelines
    if type(voicelines) == "table" then
        return normSoundValue(voicelines[sound.Name])
    end
    return nil
end

local function copyTable(value, seen)
    if type(value) ~= "table" then return value end
    seen = seen or {}
    if seen[value] then return seen[value] end

    local copy = {}
    seen[value] = copy
    for key, entry in pairs(value) do
        copy[key] = copyTable(entry, seen)
    end
    return copy
end

local function isArrayTable(value)
    if type(value) ~= "table" then return false end
    local count = 0
    local maximum = 0
    for key in pairs(value) do
        if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
            return false
        end
        count += 1
        if key > maximum then maximum = key end
    end
    return count > 0 and maximum == count
end

local function hasUsableVoiceId(value, seen)
    if type(value) == "string" then
        return isValidAssetId(value) and value ~= "rbxassetid://0" and value ~= "rbxasset://0"
    end
    if type(value) ~= "table" then return false end
    seen = seen or {}
    if seen[value] then return false end
    seen[value] = true
    for key, entry in pairs(value) do
        if (key == "SoundId" or key == "ID" or key == "Id") and type(entry) == "number" and entry > 0 then
            return true
        end
        if hasUsableVoiceId(entry, seen) then return true end
    end
    return false
end

local function mergeVoiceLineTables(baseValue, skinValue, parentKey)
    if skinValue == nil then
        return copyTable(baseValue)
    end

    if type(skinValue) == "string" then
        if hasUsableVoiceId(skinValue) then return skinValue end
        return copyTable(baseValue)
    end
    if type(skinValue) == "number" then
        if (parentKey == "SoundId" or parentKey == "ID" or parentKey == "Id") and skinValue > 0 then
            return skinValue
        end
        return copyTable(baseValue)
    end
    if type(skinValue) ~= "table" then
        return copyTable(baseValue)
    end

    if isArrayTable(skinValue) then
        if not hasUsableVoiceId(skinValue) then
            return copyTable(baseValue)
        end

        local result = {}
        local baseArray = type(baseValue) == "table" and baseValue or {}
        for index, entry in ipairs(skinValue) do
            if hasUsableVoiceId(entry) then
                table.insert(result, copyTable(entry))
            elseif baseArray[index] ~= nil and hasUsableVoiceId(baseArray[index]) then
                table.insert(result, copyTable(baseArray[index]))
            end
        end
        if #result > 0 then return result end
        return copyTable(baseValue)
    end

    local result = type(baseValue) == "table" and not isArrayTable(baseValue) and copyTable(baseValue) or {}
    for key, entry in pairs(skinValue) do
        result[key] = mergeVoiceLineTables(result[key], entry, key)
    end
    return result
end

local function collectAnimationTracks(value, result, seen)
    if typeof(value) == "Instance" then
        if value:IsA("AnimationTrack") then result[value] = true end
        return
    end
    if type(value) ~= "table" then return end

    seen = seen or {}
    if seen[value] then return end
    seen[value] = true
    for key, entry in pairs(value) do
        if typeof(key) == "Instance" and key:IsA("AnimationTrack") then
            result[key] = true
        end
        collectAnimationTracks(entry, result, seen)
    end
end

local function stopTracksMissingFrom(previous, current)
    local currentTracks = {}
    local previousTracks = {}
    collectAnimationTracks(current, currentTracks)
    collectAnimationTracks(previous, previousTracks)

    for track in pairs(previousTracks) do
        if not currentTracks[track] then
            pcall(function()
                if track.IsPlaying then track:Stop(0.1) end
            end)
        end
    end
end

local function collectSoundIdOverrides(baseValue, skinValue, result, seen)
    local baseId = normSoundValue(baseValue)
    local skinId = normSoundValue(skinValue)
    if baseId and skinId and baseId ~= skinId and isValidAssetId(skinId)
        and skinId ~= "rbxassetid://0" and skinId ~= "rbxasset://0" then
        result[baseId] = skinId
    end

    if type(baseValue) ~= "table" or type(skinValue) ~= "table" then return end

    seen = seen or {}
    local paired = seen[baseValue]
    if not paired then
        paired = {}
        seen[baseValue] = paired
    end
    if paired[skinValue] then return end
    paired[skinValue] = true

    for key, baseEntry in pairs(baseValue) do
        local skinEntry = skinValue[key]
        if skinEntry ~= nil then
            collectSoundIdOverrides(baseEntry, skinEntry, result, seen)
        end
    end
end

local function forEachExecutionAnimation(animations, callback)
    if type(animations) ~= "table" then return end
    for key, entry in pairs(animations) do
        if tostring(key):find("Execution") and type(entry) == "table" then
            local variants = entry.Variants or (type(entry[1]) == "table" and entry or nil)
            if type(variants) == "table" then
                for index, variant in ipairs(variants) do
                    if type(variant) == "table" and type(variant.KillerRig) == "string" then
                        callback(tostring(key) .. tostring(index) .. "Anim", variant.KillerRig)
                    end
                end
            elseif type(entry.KillerRig) == "string" then
                callback(tostring(key) .. "Anim", entry.KillerRig)
            end
        end
    end
end

local function collectExecutionIdOverrides(baseAnimations, skinAnimations, result)
    if type(baseAnimations) ~= "table" or type(skinAnimations) ~= "table" then return end
    for key, baseEntry in pairs(baseAnimations) do
        local skinEntry = skinAnimations[key]
        if tostring(key):find("Execution") and type(baseEntry) == "table" and type(skinEntry) == "table" then
            local baseVariants = baseEntry.Variants or (type(baseEntry[1]) == "table" and baseEntry or nil)
            local skinVariants = skinEntry.Variants or (type(skinEntry[1]) == "table" and skinEntry or nil)
            if type(baseVariants) == "table" and type(skinVariants) == "table" then
                for index, baseVariant in ipairs(baseVariants) do
                    local skinVariant = skinVariants[index]
                    if type(baseVariant) == "table" and type(skinVariant) == "table"
                        and type(baseVariant.KillerRig) == "string" and type(skinVariant.KillerRig) == "string" then
                        result[baseVariant.KillerRig] = skinVariant.KillerRig
                    end
                end
            elseif type(baseEntry.KillerRig) == "string" and type(skinEntry.KillerRig) == "string" then
                result[baseEntry.KillerRig] = skinEntry.KillerRig
            end
        end
    end
end

local function redirectSoundInstance(sound)
    if not SkinChangerCore.Enabled or not SkinChangerCore.UseCustomSounds or not sound or not sound:IsA("Sound") then return end
    local originalId = sound.SoundId
    local replacement = resolveSoundReplacement(sound, originalId)
    if not replacement or replacement == originalId then
        SkinChangerCore.PendingSoundIdOverrides[sound] = nil
        return
    end
    if not isValidAssetId(replacement) then
        SkinChangerCore.PendingSoundIdOverrides[sound] = nil
        return
    end

    local ok, wasPlaying = pcall(function() return sound.IsPlaying end)
    if ok and wasPlaying then
        pcall(function() sound:Stop() end)
    end

    SkinChangerCore.PendingSoundIdOverrides[sound] = replacement
    local swapped = pcall(function() sound.SoundId = replacement end)

    if ok and wasPlaying and swapped then
        task.defer(function()
            pcall(function()
                if sound.Parent and sound.SoundId == replacement then
                    sound:Play()
                end
            end)
        end)
    end
end

local function remapVoiceLinePayload(value, seen, parentKey)
    if type(value) == "string" then
        return SkinChangerCore.VoiceLineIdOverrides[value] or value
    end
    if type(value) == "number" and (parentKey == "SoundId" or parentKey == "ID" or parentKey == "Id") then
        local normalized = normSoundValue(value)
        return normalized and SkinChangerCore.VoiceLineIdOverrides[normalized] or value
    end
    if typeof(value) == "Instance" then
        if value:IsA("Sound") then
            redirectSoundInstance(value)
        end
        return value
    end
    if type(value) ~= "table" then return value end

    seen = seen or {}
    if seen[value] then return seen[value] end
    local copy = {}
    seen[value] = copy
    for key, entry in pairs(value) do
        local mappedKey = type(key) == "string" and (SkinChangerCore.VoiceLineIdOverrides[key] or key) or key
        copy[mappedKey] = remapVoiceLinePayload(entry, seen, key)
    end
    return copy
end

local function watchSoundInstance(sound)
    if not sound or not sound:IsA("Sound") or SkinChangerCore.WatchedSounds[sound] then return end
    if SkinChangerCore.OriginalSoundIds[sound] == nil then
        SkinChangerCore.OriginalSoundIds[sound] = sound.SoundId
    end
    SkinChangerCore.WatchedSounds[sound] = sound:GetPropertyChangedSignal("SoundId"):Connect(function()
        redirectSoundInstance(sound)
    end)
    redirectSoundInstance(sound)
end

local function restoreSoundInstances()
    local useCustomSounds = SkinChangerCore.UseCustomSounds
    SkinChangerCore.UseCustomSounds = false

    for _, connection in pairs(SkinChangerCore.WatchedSounds) do
        pcall(function() connection:Disconnect() end)
    end
    for sound, originalId in pairs(SkinChangerCore.OriginalSoundIds) do
        pcall(function()
            if sound.Parent and sound.SoundId ~= originalId then
                sound.SoundId = originalId
            end
        end)
    end

    SkinChangerCore.WatchedSounds = setmetatable({}, { __mode = "k" })
    SkinChangerCore.OriginalSoundIds = setmetatable({}, { __mode = "k" })
    SkinChangerCore.UseCustomSounds = useCustomSounds
end

local function refreshSoundInstances()
    local roots = { Workspace }
    local assets = ReplicatedStorage:FindFirstChild("Assets")
    local soundAssets = assets and assets:FindFirstChild("Sounds")
    if soundAssets then table.insert(roots, soundAssets) end
    for _, root in ipairs(roots) do
        if root:IsA("Sound") then watchSoundInstance(root) end
        for _, instance in ipairs(root:GetDescendants()) do
            if instance:IsA("Sound") then watchSoundInstance(instance) end
        end
    end
end

local function restoreExecutionAnimationCache(actor, animationState)
    if not actor or type(actor.Cache) ~= "table" then return end
    for key, track in pairs(animationState.ManagedExecutionTracks or {}) do
        pcall(function()
            if track.IsPlaying then track:Stop(0.1) end
        end)
        if animationState.OriginalExecutionCachePresent[key] then
            actor.Cache[key] = animationState.OriginalExecutionCache[key]
        else
            actor.Cache[key] = nil
        end
    end
    animationState.ManagedExecutionTracks = {}
    animationState.ExecutionCacheKey = nil
end

local function snapshotExecutionCacheEntry(actor, animationState, key)
    if animationState.OriginalExecutionCachePresent[key] then return end
    local track = actor.Cache and actor.Cache[key]
    if track then
        animationState.OriginalExecutionCache[key] = track
        animationState.OriginalExecutionCachePresent[key] = true
    end
end

local function ensureOriginalExecutionCacheTrack(actor, animationState, key, util)
    if animationState.OriginalExecutionCachePresent[key] then return end
    snapshotExecutionCacheEntry(actor, animationState, key)
    if animationState.OriginalExecutionCachePresent[key] then return end

    local baseId
    forEachExecutionAnimation(animationState.OriginalConfigAnimations, function(cacheName, animationId)
        if cacheName == key then baseId = animationId end
    end)
    if not baseId then return end

    local loader = util.__SkinChangerOriginalLoadAnimationFromID or util.LoadAnimationFromID
    local ok, track = pcall(function()
        return loader(util, actor.Rig, baseId, true)
    end)
    if ok and track then
        animationState.OriginalExecutionCache[key] = track
        animationState.OriginalExecutionCachePresent[key] = true
        if actor.Cache[key] == nil then actor.Cache[key] = track end
    end
end

local function updateExecutionAnimationCache(actor, animationState, skinAnimations, useCustom, util, currentSkin)
    if not actor or type(actor.Cache) ~= "table" then return end
    local skinName = currentSkin and currentSkin.Folder and currentSkin.Folder:GetFullName() or "default"
    local cacheKey = tostring(skinName) .. ":execution=" .. tostring(useCustom)

    if animationState.ExecutionCacheKey == cacheKey then
        for key, track in pairs(animationState.ManagedExecutionTracks or {}) do
            if actor.Cache[key] ~= track then actor.Cache[key] = track end
        end
        return
    end

    restoreExecutionAnimationCache(actor, animationState)
    if useCustom then
        forEachExecutionAnimation(skinAnimations, function(cacheName, animationId)
            ensureOriginalExecutionCacheTrack(actor, animationState, cacheName, util)
            local ok, track = pcall(function()
                return util:LoadAnimationFromID(actor.Rig, animationId, true)
            end)
            if ok and track then
                actor.Cache[cacheName] = track
                animationState.ManagedExecutionTracks[cacheName] = track
            end
        end)
    end
    animationState.ExecutionCacheKey = cacheKey
end

local function restoreActorAnimations()
    restoreSoundInstances()
    local animationState = SkinChangerCore.ActorAnimationState
    if not animationState then return end

    local actor = animationState.Actor
    if actor then
        if animationState.ExecutionPlaybackConnection then
            animationState.ExecutionPlaybackConnection:Disconnect()
            animationState.ExecutionPlaybackConnection = nil
        end
        restoreExecutionAnimationCache(actor, animationState)
        
        if actor.Animations then
            stopTracksMissingFrom(actor.Animations, animationState.BaseAnimations)
        end
        if animationState.ManagedTracks then
            stopTracksMissingFrom(animationState.ManagedTracks, animationState.BaseAnimations)
        end
        if animationState.OriginalAnimations then
            actor.Animations = animationState.OriginalAnimations
        end
        
        if actor.Config then
            actor.Config.Animations = animationState.OriginalConfigAnimations
            actor.Config.Sounds = animationState.BaseConfigSounds or animationState.OriginalConfigSounds
            actor.Config.Voicelines = animationState.BaseConfigVoicelines or animationState.OriginalConfigVoicelines
        end
    end

    SkinChangerCore.SoundIdOverrides = {}
    SkinChangerCore.VoiceLineIdOverrides = {}
    SkinChangerCore.PendingSoundIdOverrides = setmetatable({}, { __mode = "k" })
    SkinChangerCore.SoundSkinKey = nil
    SkinChangerCore.ExecutionAnimationOverrides = {}
    SkinChangerCore.ExecutionAnimationSkinKey = nil
    SkinChangerCore.ActorAnimationState = nil
    SkinChangerCore.AnimationSkinKey = nil
end

local function loadAnimationOverrides(base, overrides, character, util, managedTracks)
    local result = copyTable(base or {})
    if type(overrides) ~= "table" then return result end

    for key, value in pairs(overrides) do
        if type(value) == "string" then
            local isRigAssetKey = key == "KillerRig"
                or key == "PlayerRig"
                or key == "CameraRig"
            if isRigAssetKey or not isValidAssetId(value) then
                result[key] = value
            else
                local ok, track = pcall(function()
                    return util:LoadAnimationFromID(character, value)
                end)
                if ok and track then
                    result[key] = track
                    managedTracks[track] = true
                else
                    result[key] = value
                end
            end
        elseif type(value) == "table" then
            result[key] = loadAnimationOverrides(result[key], value, character, util, managedTracks)
        else
            result[key] = value
        end
    end

    return result
end

local function ensureActorAnimationState(actor)
    if SkinChangerCore.ActorAnimationState and SkinChangerCore.ActorAnimationState.Actor == actor then
        return SkinChangerCore.ActorAnimationState
    end

    restoreActorAnimations()
    if not actor then return nil end

    local config = actor.Config
    local state = {
        Actor = actor,
        OriginalAnimations = actor.Animations, 
        BaseAnimations = copyTable(actor.Animations or {}),
        OriginalConfigAnimations = config and config.Animations,
        OriginalConfigSounds = config and config.Sounds,
        OriginalConfigVoicelines = config and config.Voicelines,
        OriginalExecutionCache = {},
        OriginalExecutionCachePresent = {},
        ManagedExecutionTracks = {},
        ManagedTracks = {},
        ExecutionPlaybackConnection = nil,
    }
    SkinChangerCore.ActorAnimationState = state

    local humanoid = actor.Rig and actor.Rig:FindFirstChildWhichIsA("Humanoid")
    local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
    if animator then
        state.ExecutionPlaybackConnection = animator.AnimationPlayed:Connect(function(playedTrack)
            if not SkinChangerCore.Enabled or not SkinChangerCore.UseCustomAnimations or not playedTrack.Animation then return end
            local customId = SkinChangerCore.ExecutionAnimationOverrides[playedTrack.Animation.AnimationId]
            if not customId then return end

            local replacement
            for _, track in pairs(actor.Cache or {}) do
                if typeof(track) == "Instance" and track:IsA("AnimationTrack")
                    and track.Animation and track.Animation.AnimationId == customId then
                    replacement = track
                    break
                end
            end
            if not replacement or replacement == playedTrack then return end

            local position = playedTrack.TimePosition
            local weight = playedTrack.WeightTarget
            if weight <= 0 then weight = 1 end
            local speed = playedTrack.Speed
            local priority = playedTrack.Priority
            local looped = playedTrack.Looped
            pcall(function()
                replacement.Priority = priority
                replacement.Looped = looped
                if replacement.IsPlaying then replacement:Stop(0) end
                playedTrack:Stop(0)
                replacement:Play(0.05, weight, speed)
                replacement.TimePosition = position
            end)
        end)
    end
    return state
end

local function isSkinChangerVisual(instance, character)
    local ancestor = instance
    while ancestor and ancestor ~= character do
        if ancestor:GetAttribute("SkinChangerVisual") then return true end
        ancestor = ancestor.Parent
    end
    return false
end

local function isRigHitboxPart(part)
    if not part or not part:IsA("BasePart") then return false end
    if part:GetAttribute("Hitbox") then return true end

    local lowerName = part.Name:lower()
    return lowerName:find("hitbox", 1, true) ~= nil
        or lowerName:find("collision", 1, true) ~= nil
        or lowerName:find("query", 1, true) ~= nil
end

local function hideStandardCharacterVisual(instance, character, preserveDynamicProperties)
    if not instance or isSkinChangerVisual(instance, character) then return end
    if isRigHitboxPart(instance) or isRigHitboxPart(instance.Parent) then return end

    local property, hiddenValue, originals
    if instance:IsA("BasePart") then
        if instance == character:FindFirstChild("HumanoidRootPart") then return end
        if preserveDynamicProperties then
            property, hiddenValue, originals = "LocalTransparencyModifier", 1, SkinChangerCore.OriginalLocalTransparency
        else
            property, hiddenValue, originals = "Transparency", 1, SkinChangerCore.OriginalTransparency
        end
    elseif instance:IsA("Decal") or instance:IsA("Texture") then
        property, hiddenValue, originals = "Transparency", 1, SkinChangerCore.OriginalTransparency
    elseif instance:IsA("ParticleEmitter") or instance:IsA("Trail") or instance:IsA("Beam")
        or instance:IsA("Fire") or instance:IsA("Smoke") or instance:IsA("Sparkles")
        or instance:IsA("PointLight") or instance:IsA("SpotLight") or instance:IsA("SurfaceLight")
        or instance:IsA("Highlight") then
        property, hiddenValue, originals = "Enabled", false, SkinChangerCore.OriginalEnabled
    else
        return
    end

    if originals[instance] == nil then originals[instance] = instance[property] end
    if instance[property] ~= hiddenValue then instance[property] = hiddenValue end
    SkinChangerCore.VisibilityConnections[#SkinChangerCore.VisibilityConnections + 1] =
        instance:GetPropertyChangedSignal(property):Connect(function()
            if instance.Parent and instance[property] ~= hiddenValue then
                instance[property] = hiddenValue
            end
        end)
end

local function hideStandardCharacterVisuals(character, preserveDynamicProperties)
    for _, instance in ipairs(character:GetDescendants()) do
        hideStandardCharacterVisual(instance, character, preserveDynamicProperties)
    end
    SkinChangerCore.VisibilityConnections[#SkinChangerCore.VisibilityConnections + 1] =
        character.DescendantAdded:Connect(function(instance)
            hideStandardCharacterVisual(instance, character, preserveDynamicProperties)
        end)
end

local function disconnectVisibilityConnections()
    for _, connection in ipairs(SkinChangerCore.VisibilityConnections) do
        connection:Disconnect()
    end
    SkinChangerCore.VisibilityConnections = {}
end

local function getMergedConfig(skin)
    if skin._merged then return skin._merged end
    local merged = {}
    local assets = ReplicatedStorage:FindFirstChild("Assets")
    local baseFolder = assets and assets:FindFirstChild(skin.Category)
                       and assets[skin.Category]:FindFirstChild(skin.CharacterName)
    local baseCfg = baseFolder and baseFolder:FindFirstChild("Config")
    if baseCfg then
        local ok, data = pcall(require, baseCfg)
        if ok and type(data) == "table" then
            for k, v in pairs(data) do
                if type(v) == "table" then
                    merged[k] = {}
                    for k2, v2 in pairs(v) do merged[k][k2] = v2 end
                else
                    merged[k] = v
                end
            end
        end
    end
    for k, v in pairs(skin.Config) do
        if type(v) == "table" and type(merged[k]) == "table" then
            for k2, v2 in pairs(v) do merged[k][k2] = v2 end
        else
            merged[k] = v
        end
    end
    skin._merged = merged
    return merged
end

local function getMergedBehavior(skin)
    if skin._mergedBehavior then return skin._mergedBehavior end
    local merged = {}
    local assets = ReplicatedStorage:FindFirstChild("Assets")
    local baseFolder = assets and assets:FindFirstChild(skin.Category)
                       and assets[skin.Category]:FindFirstChild(skin.CharacterName)
    local baseBehavior = baseFolder and baseFolder:FindFirstChild("Behavior")
    if baseBehavior and baseBehavior:IsA("ModuleScript") then
        local ok, data = pcall(require, baseBehavior)
        if ok and type(data) == "table" then
            for k, v in pairs(data) do
                if type(v) == "table" then
                    merged[k] = {}
                    for k2, v2 in pairs(v) do merged[k][k2] = v2 end
                else
                    merged[k] = v
                end
            end
        end
    end
    local skinBehavior = skin.Folder:FindFirstChild("Behavior")
    if skinBehavior and skinBehavior:IsA("ModuleScript") then
        local ok, data = pcall(require, skinBehavior)
        if ok and type(data) == "table" then
            for k, v in pairs(data) do
                if type(v) == "table" and type(merged[k]) == "table" then
                    for k2, v2 in pairs(v) do merged[k][k2] = v2 end
                else
                    merged[k] = v
                end
            end
        end
    end
    skin._mergedBehavior = merged
    return merged
end

local function getBaseCharacterConfig(skin)
    if not skin then return nil end
    local assets = ReplicatedStorage:FindFirstChild("Assets")
    local category = assets and assets:FindFirstChild(skin.Category)
    local character = category and category:FindFirstChild(skin.CharacterName)
    local configModule = character and character:FindFirstChild("Config")
    if not configModule or not configModule:IsA("ModuleScript") then return nil end

    local ok, config = pcall(require, configModule)
    return ok and type(config) == "table" and config or nil
end


local function isInsideRigAccessory(part, rig)
    local ancestor = part and part.Parent
    while ancestor and ancestor ~= rig do
        if ancestor:IsA("Accessory") then
            return true
        end
        ancestor = ancestor.Parent
    end
    return false
end

local function getRigRootPart(rig)
    if not rig or not rig:IsA("Model") then return nil end

    local humanoidRoot = rig:FindFirstChild("HumanoidRootPart")
    if humanoidRoot and humanoidRoot:IsA("BasePart") then
        return humanoidRoot
    end

    local primaryPart = rig.PrimaryPart
    if primaryPart and primaryPart:IsA("BasePart") then
        return primaryPart
    end

    for _, partName in ipairs({
        "Torso", "UpperTorso", "LowerTorso", "Root", "RootPart", "Main", "Body", "Head"
    }) do
        local part = rig:FindFirstChild(partName) or rig:FindFirstChild(partName, true)
        if part and part:IsA("BasePart") then
            return part
        end
    end

    local ok, boxCFrame = pcall(function()
        return rig:GetBoundingBox()
    end)
    local pivotOk, pivot = pcall(function()
        return rig:GetPivot()
    end)
    local center = ok and boxCFrame.Position
        or (pivotOk and pivot.Position or Vector3.new(0, 0, 0))
    local bestPart, bestDistance

    for _, part in ipairs(rig:GetDescendants()) do
        if part:IsA("BasePart") and not isRigHitboxPart(part)
            and not isInsideRigAccessory(part, rig) then
            local distance = (part.Position - center).Magnitude
            if not bestDistance or distance < bestDistance then
                bestPart = part
                bestDistance = distance
            end
        end
    end

    if bestPart then return bestPart end

    for _, part in ipairs(rig:GetDescendants()) do
        if part:IsA("BasePart") then
            return part
        end
    end

    return nil
end

local function waitForPreviewRigReady(rig)
    if not rig or not rig:IsA("Model") then return false end

    local expectedDescendants = rig:GetAttribute("PreviewDescendants")
    local deadline = os.clock() + 12
    local previousCount = -1
    local stableSince = os.clock()

    repeat
        local descendants = rig:GetDescendants()
        local descendantCount = #descendants

        if descendantCount ~= previousCount then
            previousCount = descendantCount
            stableSince = os.clock()
        end

        local root = getRigRootPart(rig)
        local hasVisualPart = false
        for _, descendant in ipairs(descendants) do
            if descendant:IsA("BasePart") and not isRigHitboxPart(descendant)
                and not isInsideRigAccessory(descendant, rig) then
                hasVisualPart = true
                break
            end
        end

        local descendantCountReached = typeof(expectedDescendants) ~= "number"
            or descendantCount >= expectedDescendants
        local hierarchyStable = (os.clock() - stableSince) >= 0.35

        if root and hasVisualPart and descendantCountReached and hierarchyStable then
            return true
        end

        task.wait(0.1)
    until os.clock() >= deadline

    local finalDescendants = rig:GetDescendants()
    local finalCountReached = typeof(expectedDescendants) ~= "number"
        or #finalDescendants >= expectedDescendants
    if not finalCountReached or not getRigRootPart(rig) then
        return false
    end

    for _, descendant in ipairs(finalDescendants) do
        if descendant:IsA("BasePart") and not isRigHitboxPart(descendant)
            and not isInsideRigAccessory(descendant, rig) then
            return true
        end
    end

    return false
end

local function preloadRigAssets(rig)
    if not rig or not rig:IsA("Model") then return end

    local preloadItems = { rig }
    for _, descendant in ipairs(rig:GetDescendants()) do
        if descendant:IsA("MeshPart")
            or descendant:IsA("SpecialMesh")
            or descendant:IsA("SurfaceAppearance")
            or descendant:IsA("Decal")
            or descendant:IsA("Texture")
            or descendant:IsA("Shirt")
            or descendant:IsA("Pants")
            or descendant:IsA("ShirtGraphic")
            or descendant:IsA("ImageHandleAdornment") then
            table.insert(preloadItems, descendant)
        end
    end

    pcall(function()
        ContentProvider:PreloadAsync(preloadItems)
    end)
end

local function findRig(skin)
    if not skin or not skin.Folder then return nil, false end

    local cachedRig = SkinChangerCore.RemoteRigs[skin.Folder]
    if cachedRig then
        if cachedRig:IsA("Model") and getRigRootPart(cachedRig) then
            return cachedRig, false
        end
        pcall(function() cachedRig:Destroy() end)
        SkinChangerCore.RemoteRigs[skin.Folder] = nil
    end

    local merged = getMergedConfig(skin)
    local mergedBehavior = getMergedBehavior(skin)
    local okBuilder, RigBuilder_m = pcall(require,
        ReplicatedStorage.Systems.Player.UI.Menus.Shop.Classes.RigBuilder)

    local function sanitize(rig)
        if not rig or not rig:IsA("Model") then return rig end
        if okBuilder and RigBuilder_m then
            pcall(RigBuilder_m.SanitizeRig, rig)
            pcall(RigBuilder_m.ApplyExpression, rig, merged)
        end
        return rig
    end

    local assets = ReplicatedStorage:FindFirstChild("Assets")
    local categoryFolder = assets and assets:FindFirstChild(skin.Category)
    local actorFolder = categoryFolder and categoryFolder:FindFirstChild(skin.CharacterName)

    if not actorFolder then
        return nil, false
    end

    if SkinChangerCore.RemoteRigFailed[skin.Folder] then
        local timeSinceFail = os.clock() - (SkinChangerCore.RemoteRigFailedTime[skin.Folder] or 0)
        if timeSinceFail < 5 then
            local baseRig = actorFolder:FindFirstChild("Rig")
            if baseRig and baseRig:IsA("Model") then
                return sanitize(baseRig), false
            end
            return nil, false
        end
        SkinChangerCore.RemoteRigFailed[skin.Folder] = nil
    end

    if not SkinChangerCore.RemoteRigLoading[skin.Folder] then
        SkinChangerCore.RemoteRigLoading[skin.Folder] = true

        task.spawn(function()
            local loadedRig
            local loadError

            local resolveData = {
                ActorFolder = actorFolder,
                SkinFolder = skin.Folder,
                ActorName = skin.CharacterName,
                SkinName = skin.SkinName,
            }
            local shopBehavior = mergedBehavior

            if okBuilder and RigBuilder_m then
                if type(RigBuilder_m.ResolveSkin) == "function" then
                    local okResolve, resolved = pcall(RigBuilder_m.ResolveSkin, skin.Folder)
                    if okResolve and type(resolved) == "table" then
                        resolveData = resolved
                    end
                end
                if type(RigBuilder_m.GetMergedBehavior) == "function" then
                    local okMerge, resolvedBehavior = pcall(RigBuilder_m.GetMergedBehavior, resolveData)
                    if okMerge and type(resolvedBehavior) == "table" then
                        shopBehavior = resolvedBehavior
                    end
                end
            end

            if okBuilder and RigBuilder_m and type(RigBuilder_m.GetRig) == "function" then
                local okGet, result = pcall(RigBuilder_m.GetRig, resolveData, merged, shopBehavior)
                if okGet and typeof(result) == "Instance" and result:IsA("Model") then
                    loadedRig = result
                elseif not okGet then
                    loadError = tostring(result)
                end
            else
                if mergedBehavior and type(mergedBehavior.GetRig) == "function" then
                    local args = {
                        ActorSkin = skin.SkinName,
                        Config = merged,
                        Behavior = mergedBehavior,
                        Folder = actorFolder,
                        SkinFolder = skin.Folder,
                        ActorName = skin.CharacterName,
                    }
                    local okGet, result = pcall(mergedBehavior.GetRig, mergedBehavior, args)
                    if okGet and typeof(result) == "Instance" and result:IsA("Model") then
                        loadedRig = result
                    elseif not okGet then
                        loadError = tostring(result)
                    end
                end

                if not loadedRig then
                    local okPreview, PreviewRigs_m = pcall(require,
                        ReplicatedStorage.Systems.Player.UI.Menus.Shop.Classes.PreviewRigs)
                    if okPreview and PreviewRigs_m and type(PreviewRigs_m.Get) == "function" then
                        local okGet, result = pcall(PreviewRigs_m.Get, skin.Folder, actorFolder)
                        if okGet and typeof(result) == "Instance" and result:IsA("Model") then
                            loadedRig = result
                        elseif not okGet then
                            loadError = tostring(result)
                        end
                    end
                end
            end

            if not loadedRig and okBuilder and RigBuilder_m then
                local okPreview, PreviewRigs_m = pcall(require,
                    ReplicatedStorage.Systems.Player.UI.Menus.Shop.Classes.PreviewRigs)
                if okPreview and PreviewRigs_m and type(PreviewRigs_m.Get) == "function" then
                    local okGet, result = pcall(PreviewRigs_m.Get, skin.Folder, actorFolder)
                    if okGet and typeof(result) == "Instance" and result:IsA("Model") then
                        loadedRig = result
                    elseif not okGet then
                        loadError = tostring(result)
                    end
                end
            end

            if not loadedRig then
                local directRig = skin.Folder:FindFirstChild("Rig")
                if directRig and directRig:IsA("Model") then
                    loadedRig = directRig:Clone()
                end
            end

            if not loadedRig and type(skin.Config.Instances) == "table" then
                local instanceRig = skin.Config.Instances.Rig
                if typeof(instanceRig) == "Instance" and instanceRig:IsA("Model") then
                    loadedRig = instanceRig:Clone()
                elseif skin.Config.Instances.CosplayRigs then
                    local rigs = skin.Config.Instances.CosplayRigs:GetChildren()
                    local candidates = {}
                    for _, candidate in ipairs(rigs) do
                        if candidate:IsA("Model") then
                            table.insert(candidates, candidate)
                        end
                    end
                    if #candidates > 0 then
                        loadedRig = candidates[math.random(1, #candidates)]:Clone()
                    end
                end
            end

            if not loadedRig then
                for _, modelName in ipairs({ "R15", "R6", "Character" }) do
                    local candidate = skin.Folder:FindFirstChild(modelName)
                    if candidate and candidate:IsA("Model") then
                        loadedRig = candidate:Clone()
                        break
                    end
                end
            end

            if loadedRig and waitForPreviewRigReady(loadedRig) then
                preloadRigAssets(loadedRig)
                sanitize(loadedRig)
                if getRigRootPart(loadedRig) then
                    SkinChangerCore.RemoteRigs[skin.Folder] = loadedRig
                    SkinChangerCore.RemoteRigFailed[skin.Folder] = nil
                    SkinChangerCore.RemoteRigFailedTime[skin.Folder] = nil
                else
                    pcall(function() loadedRig:Destroy() end)
                    loadedRig = nil
                    loadError = loadError or "preview rig has no usable BasePart"
                end
            else
                if loadedRig then
                    pcall(function() loadedRig:Destroy() end)
                    loadedRig = nil
                end
                loadError = loadError or "shop preview rig was incomplete or failed to load"
            end

            SkinChangerCore.RemoteRigLoading[skin.Folder] = nil

            if not loadedRig then
                SkinChangerCore.RemoteRigFailed[skin.Folder] = true
                SkinChangerCore.RemoteRigFailedTime[skin.Folder] = os.clock()
                if loadError then
                    warn(`[SkinChanger] Could not load shop preview for "{skin.SkinName}": {loadError}`)
                end
            end

            if SkinChangerCore.Enabled then
                task.defer(function()
                    if SkinChangerCore.Enabled then
                        applySkin()
                    end
                end)
            end
        end)
    end

    return nil, true
end

local function weldLooseRigComponents(rig, rootPart)
    if not rig or not rig:IsA("Model") or not rootPart or not rootPart:IsA("BasePart") then
        return
    end

    local parts = {}
    local partSet = {}
    for _, descendant in ipairs(rig:GetDescendants()) do
        if descendant:IsA("BasePart") then
            table.insert(parts, descendant)
            partSet[descendant] = true
        end
    end
    if #parts <= 1 then return end

    local adjacency = {}
    for _, part in ipairs(parts) do
        adjacency[part] = {}
    end

    local function connectParts(part0, part1)
        if part0 and part1 and part0 ~= part1 and partSet[part0] and partSet[part1] then
            adjacency[part0][part1] = true
            adjacency[part1][part0] = true
        end
    end

    for _, descendant in ipairs(rig:GetDescendants()) do
        if descendant:IsA("JointInstance") or descendant:IsA("WeldConstraint") then
            connectParts(descendant.Part0, descendant.Part1)
        elseif descendant:IsA("Constraint") and descendant.ClassName ~= "NoCollisionConstraint" then
            local attachment0, attachment1
            pcall(function()
                attachment0 = descendant.Attachment0
                attachment1 = descendant.Attachment1
            end)
            local part0 = attachment0 and attachment0.Parent
            local part1 = attachment1 and attachment1.Parent
            if part0 and part0:IsA("BasePart") and part1 and part1:IsA("BasePart") then
                connectParts(part0, part1)
            end
        end
    end

    local connected = {}
    local connectedParts = {}
    local queue = { rootPart }
    connected[rootPart] = true
    local readIndex = 1
    while readIndex <= #queue do
        local current = queue[readIndex]
        readIndex += 1
        table.insert(connectedParts, current)
        for neighbour in pairs(adjacency[current] or {}) do
            if not connected[neighbour] then
                connected[neighbour] = true
                table.insert(queue, neighbour)
            end
        end
    end

    local visited = {}
    for _, startPart in ipairs(parts) do
        if not connected[startPart] and not visited[startPart] then
            local component = {}
            local componentQueue = { startPart }
            visited[startPart] = true
            local componentIndex = 1

            while componentIndex <= #componentQueue do
                local current = componentQueue[componentIndex]
                componentIndex += 1
                table.insert(component, current)
                for neighbour in pairs(adjacency[current] or {}) do
                    if not connected[neighbour] and not visited[neighbour] then
                        visited[neighbour] = true
                        table.insert(componentQueue, neighbour)
                    end
                end
            end

            local bestAnchor, bestPart, bestDistance
            for _, componentPart in ipairs(component) do
                for _, anchorPart in ipairs(connectedParts) do
                    local distance = (componentPart.Position - anchorPart.Position).Magnitude
                    if not bestDistance or distance < bestDistance then
                        bestDistance = distance
                        bestAnchor = anchorPart
                        bestPart = componentPart
                    end
                end
            end

            if bestAnchor and bestPart then
                local weld = Instance.new("WeldConstraint")
                weld.Name = "SkinChangerComponentWeld"
                weld.Part0 = bestAnchor
                weld.Part1 = bestPart
                weld.Parent = bestPart

                for _, componentPart in ipairs(component) do
                    connected[componentPart] = true
                    table.insert(connectedParts, componentPart)
                end
            end
        end
    end

    for _, part in ipairs(parts) do
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.Massless = true
        part.Anchored = false
    end
end

local function cloneAndFixRig(rigTemplate, originalChar, copyOriginalAppearance, preserveHumanoid, skinFolder)
    local ok, rig = pcall(function() return rigTemplate:Clone() end)
    if not ok or not rig then return nil, ok and "clone returned nil" or tostring(rig) end

    rig.Name = "SkinChangerRig"
    local hum = rig:FindFirstChildOfClass("Humanoid")
    if hum then
        if preserveHumanoid then
            hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
            hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
            hum.NameDisplayDistance = 0
            hum.HealthDisplayDistance = 0
            hum.AutoRotate = false
            hum.BreakJointsOnDeath = false
            hum.RequiresNeck = false
            pcall(function() hum.EvaluateStateMachine = false end)
            local animator = hum:FindFirstChildOfClass("Animator")
            if animator then animator:Destroy() end
        else
            hum:Destroy()
        end
    end

    if originalChar and copyOriginalAppearance ~= false then
        local bodyColors = originalChar:FindFirstChild("BodyColors")
        if bodyColors and not rig:FindFirstChild("BodyColors") then
            bodyColors:Clone().Parent = rig
        end
        for _, v in ipairs(originalChar:GetChildren()) do
            if v:IsA("Shirt") then
                if not rig:FindFirstChildOfClass("Shirt") then
                    v:Clone().Parent = rig
                end
            elseif v:IsA("Pants") then
                if not rig:FindFirstChildOfClass("Pants") then
                    v:Clone().Parent = rig
                end
            elseif v:IsA("Accessory") and not v:GetAttribute("HairAccessory") then
                local existingAcc = rig:FindFirstChild(v.Name)
                if not existingAcc then v:Clone().Parent = rig end
            end
        end
    end

    if skinFolder then
        for _, v in ipairs(skinFolder:GetChildren()) do
            if v:IsA("Shirt") then
                local existing = rig:FindFirstChildOfClass("Shirt")
                if existing then existing:Destroy() end
                v:Clone().Parent = rig
            elseif v:IsA("Pants") then
                local existing = rig:FindFirstChildOfClass("Pants")
                if existing then existing:Destroy() end
                v:Clone().Parent = rig
            elseif v:IsA("BodyColors") then
                local existing = rig:FindFirstChild("BodyColors")
                if existing then existing:Destroy() end
                v:Clone().Parent = rig
            elseif v:IsA("Accessory") then
                local existing = rig:FindFirstChild(v.Name)
                if existing then existing:Destroy() end
                v:Clone().Parent = rig
            end
        end
    end

    local rigRoot = getRigRootPart(rig)
    if rigRoot then
        weldLooseRigComponents(rig, rigRoot)
    else
        for _, part in ipairs(rig:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanCollide = false
                part.CanTouch = false
                part.CanQuery = false
                part.Massless = true
                part.Anchored = false
            end
        end
    end
    return rig
end

local SURVIVOR_BODY_PARTS = {
    HumanoidRootPart = true,
    Head = true,
    Torso = true,
    UpperTorso = true,
    LowerTorso = true,
    ["Left Arm"] = true,
    ["Right Arm"] = true,
    ["Left Leg"] = true,
    ["Right Leg"] = true,
    LeftUpperArm = true,
    LeftLowerArm = true,
    LeftHand = true,
    RightUpperArm = true,
    RightLowerArm = true,
    RightHand = true,
    LeftUpperLeg = true,
    LeftLowerLeg = true,
    LeftFoot = true,
    RightUpperLeg = true,
    RightLowerLeg = true,
    RightFoot = true,
}

local function attachRigPartsToCharacter(rig, character)
    local matchedParts = {}
    local matchedCount = 0
    local chancePropOffsets = {}
    local chanceSourceOffsets = {}
    local initialRigRoot = rig:FindFirstChild("HumanoidRootPart")
    local characterRoot = character:FindFirstChild("HumanoidRootPart")
    if character.Name == "Chance" then
        for _, propName in ipairs({ "Coin", "Flintlock" }) do
            local visualProp = rig:FindFirstChild(propName, true)
            local sourceProp = character:FindFirstChild(propName)
            if initialRigRoot and visualProp and visualProp:IsA("BasePart") then
                chancePropOffsets[propName] = initialRigRoot.CFrame:ToObjectSpace(visualProp.CFrame)
            end
            if characterRoot and sourceProp and sourceProp:IsA("BasePart") then
                chanceSourceOffsets[propName] = characterRoot.CFrame:ToObjectSpace(sourceProp.CFrame)
            end
        end
    end

    for _, visualPart in ipairs(rig:GetChildren()) do
        if visualPart:IsA("BasePart") and SURVIVOR_BODY_PARTS[visualPart.Name] then
            local characterPart = character:FindFirstChild(visualPart.Name)
            if characterPart and characterPart:IsA("BasePart") then
                matchedParts[visualPart] = characterPart
                matchedCount = matchedCount + 1
            end
        end
    end

    if matchedCount < 2 then return false end

    for _, joint in ipairs(rig:GetDescendants()) do
        local part0, part1
        if joint:IsA("JointInstance") or joint:IsA("WeldConstraint") then
            part0, part1 = joint.Part0, joint.Part1
        end
        if matchedParts[part0] and matchedParts[part1] then
            joint:Destroy()
        end
    end

    for visualPart, characterPart in pairs(matchedParts) do
        visualPart.Anchored = false
        visualPart.CanCollide = false
        visualPart.Massless = true
        local offset = visualPart.Name == "Head" and CFrame.new(0, 0.08, -0.04) or CFrame.new()
        visualPart.CFrame = characterPart.CFrame * offset

        local weld = Instance.new("WeldConstraint")
        weld.Part0 = characterPart
        weld.Part1 = visualPart
        weld.Parent = visualPart
    end

    if character.Name == "Chance" then
        local rigRoot = rig:FindFirstChild("HumanoidRootPart")
        for _, propName in ipairs({ "Coin", "Flintlock" }) do
            local sourceProp = character:FindFirstChild(propName)
            local visualProp = rig:FindFirstChild(propName, true)

            if not visualProp and sourceProp and sourceProp:IsA("BasePart") and rigRoot then
                visualProp = sourceProp:Clone()
                visualProp.Name = propName
                visualProp:SetAttribute("SkinChangerFallbackProp", true)
                visualProp.Parent = rigRoot
            end

            if visualProp and visualProp:IsA("BasePart") and rigRoot then
                local hasJoint = false
                for _, joint in ipairs(rig:GetDescendants()) do
                    if (joint:IsA("JointInstance") or joint:IsA("WeldConstraint"))
                        and (joint.Part0 == visualProp or joint.Part1 == visualProp) then
                        hasJoint = true
                        break
                    end
                end

                if not hasJoint then
                    local sourceJoint
                    local sourceAnchor
                    local sourceRoot = character:FindFirstChild("HumanoidRootPart")
                    if sourceProp then
                        for _, joint in ipairs(character:GetDescendants()) do
                            if (joint:IsA("JointInstance") or joint:IsA("WeldConstraint"))
                                and (joint.Part0 == sourceProp or joint.Part1 == sourceProp) then
                                sourceJoint = joint
                                sourceAnchor = joint.Part0 == sourceProp and joint.Part1 or joint.Part0
                                break
                            end
                        end
                    end

                    local mountAnchor = rigRoot
                    if sourceAnchor and sourceRoot and sourceAnchor ~= sourceRoot then
                        local matchingPart = rig:FindFirstChild(sourceAnchor.Name, true)
                        if matchingPart and matchingPart:IsA("BasePart") then
                            mountAnchor = matchingPart
                        end
                    end

                    local mount = Instance.new("Motor6D")
                    mount.Name = "SkinChangerChance" .. propName
                    if sourceJoint and sourceJoint.Part0 == sourceProp then
                        mount.Part0 = visualProp
                        mount.Part1 = mountAnchor
                    else
                        mount.Part0 = mountAnchor
                        mount.Part1 = visualProp
                    end
                    if sourceJoint and sourceJoint:IsA("JointInstance") then
                        mount.C0 = sourceJoint.C0
                        mount.C1 = sourceJoint.C1
                    elseif sourceJoint and sourceAnchor then
                        mount.C0 = sourceAnchor.CFrame:ToObjectSpace(sourceProp.CFrame)
                        mount.C1 = CFrame.new()
                    else
                        mount.C0 = chancePropOffsets[propName] or chanceSourceOffsets[propName]
                            or mountAnchor.CFrame:ToObjectSpace(visualProp.CFrame)
                        mount.C1 = CFrame.new()
                    end
                    mount.Parent = mountAnchor
                end

                visualProp.Anchored = false
                visualProp.CanCollide = false
                visualProp.Massless = true
            end
        end
    end

    return true
end

local function getExpressionTransparency(source, target)
    local transparency = SkinChangerCore.OriginalTransparency[source]
    if type(transparency) ~= "number" then transparency = source.Transparency end

    if transparency >= 1 then
        local targetTransparency = target and target.Transparency or 0
        if targetTransparency >= 1 then return 0 end
        return targetTransparency
    end
    return transparency
end

local function copyExpression(source, target, textureOverride)
    if not source or not target then return end
    pcall(function()
        local texture = textureOverride or source.Texture
        if target.Texture ~= texture then target.Texture = texture end
        local transparency = getExpressionTransparency(source, target)
        if target.Transparency ~= transparency then target.Transparency = transparency end
        if target.Color3 ~= source.Color3 then target.Color3 = source.Color3 end
        if target.Face ~= source.Face then target.Face = source.Face end
    end)
end

local function normalizeExpressionTexture(value)
    if type(value) == "number" then return "rbxassetid://" .. tostring(value) end
    if type(value) ~= "string" then return nil end
    local assetId = value:match("^rbxassetid://(%d+)$")
        or value:match("^rbxasset://(%d+)$")
        or value:match("[?&]id=(%d+)")
        or value:match("^(%d+)$")
    if assetId then return "rbxassetid://" .. assetId end
    return value
end

local function resolveSkinExpression(sourceFace, actor)
    if not sourceFace or not actor or not actor.Config or not SkinChangerCore.MergedCache then return nil end

    local activeExpressions = actor.Config.Expressions
    local skinExpressions = SkinChangerCore.MergedCache.Expressions
    local baseExpressionTables = actor.Config.ExpressionsTable
    local skinExpressionTables = SkinChangerCore.MergedCache.ExpressionsTable

    if type(baseExpressionTables) == "table" and type(skinExpressionTables) == "table"
        and type(activeExpressions) == "table" then
        for index, baseSet in pairs(baseExpressionTables) do
            if activeExpressions == baseSet and type(skinExpressionTables[index]) == "table" then
                skinExpressions = skinExpressionTables[index]
                break
            end
        end
    end

    if type(activeExpressions) ~= "table" or type(skinExpressions) ~= "table" then return nil end
    local sourceTexture = normalizeExpressionTexture(sourceFace.Texture)
    if not sourceTexture then return nil end

    for key, baseTexture in pairs(activeExpressions) do
        if normalizeExpressionTexture(baseTexture) == sourceTexture then
            local replacement = normalizeExpressionTexture(skinExpressions[key])
            if replacement then return replacement end
        end
    end
    return nil
end

local function findExpressionDecal(model)
    if not model then return nil end
    local holder = model:FindFirstChild("ExpressionHolder", true)
    local holderDecal = holder and holder:FindFirstChildWhichIsA("Decal", true)
    if holderDecal then return holderDecal end
    local head = model:FindFirstChild("Head", true)
    if not head then return nil end
    local fallback
    for _, descendant in ipairs(head:GetDescendants()) do
        if descendant:IsA("Decal") then
            local name = descendant.Name:lower()
            if name:find("expression") or name == "face" then return descendant end
            fallback = fallback or descendant
        end
    end
    return fallback
end

local function findVisibleSkinHead(model)
    if not model then return nil end
    local best, fallback
    local bestVisibility = -1
    for _, descendant in ipairs(model:GetDescendants()) do
        if descendant:IsA("BasePart") and descendant.Name == "Head" then
            fallback = fallback or descendant
            local hidden = math.max(descendant.Transparency, descendant.LocalTransparencyModifier)
            local visibility = 1 - hidden
            if visibility > bestVisibility then
                best = descendant
                bestVisibility = visibility
            end
        end
    end
    return best or fallback
end

local function findMotor6DForPart(model, part)
    if not model or not part then return nil end
    for _, joint in ipairs(model:GetDescendants()) do
        if joint:IsA("Motor6D") and (joint.Part0 == part or joint.Part1 == part) then
            return joint
        end
    end
    return nil
end

local function syncExpressionHolder(sourceHolder, targetHolder)
    if not sourceHolder or not targetHolder then return end
    for _, source in ipairs(sourceHolder:GetDescendants()) do
        local target = targetHolder:FindFirstChild(source.Name, true)
        if not target or target.ClassName ~= source.ClassName then continue end
        pcall(function()
            if source:IsA("Decal") or source:IsA("Texture") then
                target.Texture = source.Texture
                target.Transparency = getExpressionTransparency(source, target)
                target.Color3 = source.Color3
                if source:IsA("Decal") then target.Face = source.Face end
            elseif source:IsA("ImageLabel") or source:IsA("ImageButton") then
                target.Image = source.Image
                target.ImageTransparency = source.ImageTransparency
                target.ImageColor3 = source.ImageColor3
                target.Visible = source.Visible
                target.BackgroundTransparency = source.BackgroundTransparency
            elseif source:IsA("TextLabel") or source:IsA("TextButton") then
                target.Text = source.Text
                target.TextColor3 = source.TextColor3
                target.TextTransparency = source.TextTransparency
                target.Visible = source.Visible
                target.BackgroundTransparency = source.BackgroundTransparency
            elseif source:IsA("SurfaceGui") or source:IsA("BillboardGui") then
                target.Enabled = source.Enabled
                if source:IsA("SurfaceGui") then target.Face = source.Face end
            elseif source:IsA("GuiObject") then
                target.Visible = source.Visible
            end
        end)
    end
end

local function syncSurvivorRigVisuals(rig, character, actor)
    if not rig or not character then return end
    local rigHumanoid = rig:FindFirstChildOfClass("Humanoid")
    if rigHumanoid then
        if rigHumanoid.EvaluateStateMachine then
            pcall(function() rigHumanoid.EvaluateStateMachine = false end)
        end
        if rigHumanoid.AutoRotate then rigHumanoid.AutoRotate = false end
    end

    local sourceParts = {}
    for _, child in ipairs(character:GetChildren()) do
        if child:IsA("BasePart") and not SURVIVOR_BODY_PARTS[child.Name] then
            sourceParts[child.Name] = child
        end
    end
    for _, sourcePart in ipairs(character:GetDescendants()) do
        if sourcePart:IsA("BasePart")
            and not isSkinChangerVisual(sourcePart, character)
            and not SURVIVOR_BODY_PARTS[sourcePart.Name]
            and sourcePart.Name ~= "Handle"
            and sourceParts[sourcePart.Name] == nil then
            sourceParts[sourcePart.Name] = sourcePart
        end
    end

    for _, visualPart in ipairs(rig:GetDescendants()) do
        if visualPart:IsA("BasePart") then
            if visualPart.CanCollide then visualPart.CanCollide = false end
            if not visualPart.Massless then visualPart.Massless = true end
            if visualPart.Anchored then visualPart.Anchored = false end
            if not SURVIVOR_BODY_PARTS[visualPart.Name]
                and visualPart.Name ~= "ExpressionHolder"
                and visualPart.Name ~= "SkinChangerExpressionHolder" then
                local sourcePart = sourceParts[visualPart.Name]
                if sourcePart and visualPart.Transparency ~= sourcePart.Transparency then
                    visualPart.Transparency = sourcePart.Transparency
                end
            end
        end
    end

    if character.Name == "Chance" then
        for _, propName in ipairs({ "Flintlock", "Coin" }) do
            local sourceProp = character:FindFirstChild(propName)
            local visualProp = rig:FindFirstChild(propName, true)
            if sourceProp and sourceProp:IsA("BasePart")
                and visualProp and visualProp:IsA("BasePart") then
                local sourceJoint = findMotor6DForPart(character, sourceProp)
                local visualJoint = findMotor6DForPart(rig, visualProp)
                if sourceJoint and visualJoint and visualJoint.Transform ~= sourceJoint.Transform then
                    visualJoint.Transform = sourceJoint.Transform
                end
            end
        end
    end

    if not (SkinChangerCore.MergedCache and SkinChangerCore.MergedCache.Expressions == false) then
        local sourceHolder = character:FindFirstChild("ExpressionHolder", true)
        local sourceFace = findExpressionDecal(character)
        local targetHolder = rig:FindFirstChild("ExpressionHolder", true)
        syncExpressionHolder(sourceHolder, targetHolder)
        local targetFace = targetHolder and targetHolder:FindFirstChildWhichIsA("Decal", true)
        local targetHead = findVisibleSkinHead(rig)

        if not targetFace and targetHead then
            for _, child in ipairs(targetHead:GetChildren()) do
                if child:IsA("Decal") and (child.Name:lower():find("face") or child.Name:lower():find("expression")) then
                    targetFace = child
                    break
                end
            end
            if not targetFace and sourceFace then
                targetFace = targetHead:FindFirstChild("SkinChangerExpression")
                if not targetFace then
                    targetFace = sourceFace:Clone()
                    targetFace.Name = "SkinChangerExpression"
                    targetFace.Parent = targetHead
                end
            end
        end
        if sourceFace and targetFace then
            copyExpression(sourceFace, targetFace, resolveSkinExpression(sourceFace, actor))
        end
    end
end

local function syncSkinSpecificRigVisuals(rig, actor, characterName)
    if characterName ~= "Veeronica" then return end
    local animations = actor and actor.Animations
    local sprayOut = false
    local function hasPlayingTrack(value)
        if typeof(value) == "Instance" and value:IsA("AnimationTrack") then
            return value.IsPlaying
        end
        if type(value) == "table" then
            for _, nested in pairs(value) do
                if hasPlayingTrack(nested) then return true end
            end
        end
        return false
    end
    for _, name in ipairs({ "CanTakeout", "CanIdle", "CanSpray", "CanWipe" }) do
        if animations and hasPlayingTrack(animations[name]) then
            sprayOut = true
            break
        end
    end
    local spray = rig:FindFirstChild("Spray", true)
    if spray and spray:IsA("BasePart") then
        local transparency = sprayOut and 0 or 1
        if spray.Transparency ~= transparency then spray.Transparency = transparency end
    end
    local skateboard = rig:FindFirstChild("Skateboard", true)
    if not skateboard or not skateboard:IsA("BasePart") then return end
    local actorState = actor and actor.State
    local isSkating = type(actorState) == "table" and actorState.isSkating == true
    local transparency = isSkating and 0 or 1
    if skateboard.Transparency ~= transparency then skateboard.Transparency = transparency end
    for _, descendant in ipairs(skateboard:GetDescendants()) do
        if descendant:IsA("ParticleEmitter") or descendant:IsA("Trail") or descendant:IsA("Beam") then
            if descendant.Enabled ~= isSkating then descendant.Enabled = isSkating end
        end
    end
end

local function mirrorAnimations(char, rig, actor, characterName, isSurvivorRig)
    local targetAnimator
    local targetAnimatorOwner

    local function getTargetAnimator()
        local humanoid = rig and rig:FindFirstChildOfClass("Humanoid")
        if humanoid then
            pcall(function()
                humanoid.EvaluateStateMachine = false
                humanoid.AutoRotate = false
            end)

            local controller = rig:FindFirstChildOfClass("AnimationController")
            if controller then
                controller:Destroy()
            end

            local animator = humanoid:FindFirstChildOfClass("Animator")
            if not animator then
                animator = Instance.new("Animator")
                animator.Parent = humanoid
            end
            return animator, humanoid
        end

        local controller = rig and rig:FindFirstChildOfClass("AnimationController")
        if not controller and rig then
            controller = Instance.new("AnimationController")
            controller.Name = "SkinChangerAnimationController"
            controller.Parent = rig
        end
        if not controller then return nil, nil end

        local animator = controller:FindFirstChildOfClass("Animator")
        if not animator then
            animator = Instance.new("Animator")
            animator.Parent = controller
        end
        return animator, controller
    end

    targetAnimator, targetAnimatorOwner = getTargetAnimator()

    local active = {}
    local failedLoads = {}

    local function getSourceAnimators()
        local results = {}
        local seen = {}

        local function addModel(model)
            if not model or not model:IsA("Model") or model == rig or seen[model] then
                return
            end
            seen[model] = true

            local humanoid = model:FindFirstChildOfClass("Humanoid")
            local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
            if not animator then
                local controller = model:FindFirstChildOfClass("AnimationController")
                animator = controller and controller:FindFirstChildOfClass("Animator")
            end
            if animator and animator.Parent then
                table.insert(results, animator)
            end
        end

        addModel(actor and actor.Rig)
        addModel(char)
        return results
    end

    local function chooseSourceTracks()
        local selected = {}
        local seenTracks = {}

        local function considerTrack(track)
            if typeof(track) ~= "Instance" or not track:IsA("AnimationTrack")
                or not track.IsPlaying or not track.Animation then
                return
            end
            if seenTracks[track] then return end
            seenTracks[track] = true

            local animationId = track.Animation.AnimationId
            if type(animationId) ~= "string" or animationId == "" then return end

            local weight = 0
            pcall(function()
                weight = track.WeightCurrent or track.WeightTarget or 0
            end)
            local current = selected[animationId]
            if not current or weight > current.Weight + 0.02 then
                selected[animationId] = {
                    Track = track,
                    Weight = weight,
                }
            end
        end

        for _, animator in ipairs(getSourceAnimators()) do
            local ok, tracks = pcall(function()
                return animator:GetPlayingAnimationTracks()
            end)
            if ok and type(tracks) == "table" then
                for _, track in ipairs(tracks) do
                    considerTrack(track)
                end
            end
        end

        local visitedTables = {}
        local function scanAnimationTable(value)
            if typeof(value) == "Instance" then
                if value:IsA("AnimationTrack") then
                    considerTrack(value)
                end
                return
            end
            if type(value) ~= "table" or visitedTables[value] then return end
            visitedTables[value] = true
            for _, nested in pairs(value) do
                scanAnimationTable(nested)
            end
        end
        scanAnimationTable(actor and actor.Animations)

        return selected
    end

    return RunService.Heartbeat:Connect(function()
        if not rig or not rig.Parent or not char or not char.Parent then return end

        if not targetAnimator or not targetAnimator.Parent
            or targetAnimatorOwner == nil or targetAnimatorOwner.Parent ~= rig then
            targetAnimator, targetAnimatorOwner = getTargetAnimator()
        end
        if not targetAnimator then return end

        if isSurvivorRig then
            syncSurvivorRigVisuals(rig, char, actor)
        end
        syncSkinSpecificRigVisuals(rig, actor, characterName)

        local playing = chooseSourceTracks()
        for animationId, sourceInfo in pairs(playing) do
            local sourceTrack = sourceInfo.Track
            local entry = active[animationId]
            local targetTrack = entry and entry.Track

            if not targetTrack or not targetTrack.IsPlaying then
                local lastFailed = failedLoads[animationId]
                if not lastFailed or (os.clock() - lastFailed) >= 1 then
                    local animation = Instance.new("Animation")
                    animation.AnimationId = animationId
                    local ok, loadedTrack = pcall(function()
                        return targetAnimator:LoadAnimation(animation)
                    end)

                    if ok and loadedTrack then
                        pcall(function()
                            loadedTrack.Priority = sourceTrack.Priority
                            loadedTrack.Looped = sourceTrack.Looped
                            local targetWeight = sourceTrack.WeightTarget
                            if targetWeight == nil then targetWeight = 1 end
                            local initialWeight = sourceTrack.WeightCurrent
                            if initialWeight == nil then initialWeight = targetWeight end
                            local speed = sourceTrack.Speed or 1
                            loadedTrack:Play(0.12, initialWeight, speed)
                            loadedTrack.TimePosition = sourceTrack.TimePosition
                            loadedTrack:AdjustWeight(targetWeight, 0.12)
                        end)
                        active[animationId] = {
                            Track = loadedTrack,
                            Animation = animation,
                        }
                        failedLoads[animationId] = nil
                        targetTrack = loadedTrack
                    else
                        animation:Destroy()
                        failedLoads[animationId] = os.clock()
                    end
                end
            end

            if targetTrack and targetTrack.IsPlaying then
                pcall(function()
                    if targetTrack.Priority ~= sourceTrack.Priority then
                        targetTrack.Priority = sourceTrack.Priority
                    end
                    if targetTrack.Looped ~= sourceTrack.Looped then
                        targetTrack.Looped = sourceTrack.Looped
                    end

                    local targetWeight = sourceTrack.WeightTarget
                    if targetWeight ~= nil
                        and math.abs(targetTrack.WeightTarget - targetWeight) > 0.04 then
                        targetTrack:AdjustWeight(targetWeight, 0.12)
                    end

                    local speed = sourceTrack.Speed or 1
                    if math.abs(targetTrack.Speed - speed) > 0.02 then
                        targetTrack:AdjustSpeed(speed)
                    end

                    local sourcePosition = sourceTrack.TimePosition
                    if math.abs(targetTrack.TimePosition - sourcePosition) > 0.45 then
                        targetTrack.TimePosition = sourcePosition
                    end
                end)
            end
        end

        for animationId, entry in pairs(active) do
            if not playing[animationId] then
                pcall(function()
                    if entry.Track and entry.Track.IsPlaying then
                        entry.Track:Stop(0.12)
                    end
                end)
                if entry.Animation then
                    pcall(function() entry.Animation:Destroy() end)
                end
                active[animationId] = nil
            end
        end
    end)
end

local function cleanupRig()
    disconnectVisibilityConnections()
    if SkinChangerCore.SyncConnection then
        SkinChangerCore.SyncConnection:Disconnect()
        SkinChangerCore.SyncConnection = nil
    end
    if SkinChangerCore.LifeAppConnection then
        SkinChangerCore.LifeAppConnection:Disconnect()
        SkinChangerCore.LifeAppConnection = nil
    end
    if SkinChangerCore.AttachedWeld then
        SkinChangerCore.AttachedWeld:Destroy()
        SkinChangerCore.AttachedWeld = nil
    end
    if SkinChangerCore.AttachedRig then
        SkinChangerCore.AttachedRig:Destroy()
        SkinChangerCore.AttachedRig = nil
    end
    local removedStaleRig = false
    local rigContainers = { Workspace }
    if Players.LocalPlayer.Character then
        rigContainers[#rigContainers + 1] = Players.LocalPlayer.Character
    end
    for _, container in ipairs(rigContainers) do
        for _, instance in ipairs(container:GetChildren()) do
            if instance:IsA("Model") and instance.Name == "SkinChangerRig"
                and instance:GetAttribute("SkinChangerVisual") then
                instance:Destroy()
                removedStaleRig = true
            end
        end
    end
    SkinChangerCore.AttachedRigKey = nil
    SkinChangerCore.LastAppliedSkin = nil

    local char = Players.LocalPlayer.Character
    if char then
        for _, v in pairs(char:GetDescendants()) do
            if v:IsA("BasePart") and SkinChangerCore.OriginalLocalTransparency[v] ~= nil then
                v.LocalTransparencyModifier = SkinChangerCore.OriginalLocalTransparency[v]
            end
            if v:IsA("BasePart") and SkinChangerCore.OriginalTransparency[v] ~= nil then
                v.Transparency = SkinChangerCore.OriginalTransparency[v]
            end
            if v:IsA("BasePart") and SkinChangerCore.OriginalCanCollide[v] ~= nil then
                v.CanCollide = SkinChangerCore.OriginalCanCollide[v]
            end
            if v:IsA("BasePart") and SkinChangerCore.OriginalMassless[v] ~= nil then
                v.Massless = SkinChangerCore.OriginalMassless[v]
            end
            if (v:IsA("Decal") or v:IsA("Texture")) and SkinChangerCore.OriginalTransparency[v] ~= nil then
                v.Transparency = SkinChangerCore.OriginalTransparency[v]
            end
            if v:IsA("Accessory") then
                local handle = v:FindFirstChild("Handle")
                if handle and handle:IsA("BasePart") and SkinChangerCore.OriginalTransparency[handle] ~= nil then
                    handle.Transparency = SkinChangerCore.OriginalTransparency[handle]
                end
            end
            if SkinChangerCore.OriginalEnabled[v] ~= nil then
                v.Enabled = SkinChangerCore.OriginalEnabled[v]
            end
        end
        if removedStaleRig and char.Name == "Chance" then
            for _, propName in ipairs({ "Flintlock", "Coin" }) do
                local prop = char:FindFirstChild(propName)
                if prop and prop:IsA("BasePart") and prop.LocalTransparencyModifier >= 1 then
                    prop.LocalTransparencyModifier = 0
                end
            end
        end
    end
    SkinChangerCore.OriginalTransparency = {}
    SkinChangerCore.OriginalLocalTransparency = {}
    SkinChangerCore.OriginalEnabled = {}
    SkinChangerCore.OriginalCanCollide = {}
    SkinChangerCore.OriginalMassless = {}
end

function applySkin()
    if not SkinChangerCore.Enabled then
        cleanupRig()
        restoreActorAnimations()
        return
    end
    local cat, name = detectCharacter()
    if not cat or not name then cleanupRig(); restoreActorAnimations(); return end
    if (cat == "Survivors" and not SkinChangerCore.EnabledSurvivors) or (cat == "Killers" and not SkinChangerCore.EnabledKillers) then
        cleanupRig()
        restoreActorAnimations()
        return
    end
    local sel = SkinChangerCore.SelectedSkins[cat] and SkinChangerCore.SelectedSkins[cat][name]
    if not sel then
        cleanupRig()
        restoreActorAnimations()
        return
    end

    local merged = getMergedConfig(sel)
    SkinChangerCore.MergedCache = merged

    local char = Players.LocalPlayer.Character
    if not char then
        restoreActorAnimations()
        return
    end

    local actor = Actors_m.CurrentActors[Players.LocalPlayer]

    if actor and actor.Config and actor.Rig and actor.Rig:FindFirstChild("Humanoid") and actor.Rig.Humanoid.Health > 0 then
        local animationState = ensureActorAnimationState(actor)
        local baseConfig = getBaseCharacterConfig(sel) or {}
        local baseSounds = baseConfig.Sounds or animationState.OriginalConfigSounds
        local baseVoicelines = baseConfig.Voicelines or animationState.OriginalConfigVoicelines
        animationState.BaseConfigSounds = baseSounds
        animationState.BaseConfigVoicelines = baseVoicelines
        actor.Config.Animations = SkinChangerCore.UseCustomAnimations
            and (merged.Animations or animationState.OriginalConfigAnimations)
            or animationState.OriginalConfigAnimations
        local resolvedSounds = SkinChangerCore.UseCustomSounds
            and (merged.Sounds or baseSounds)
            or baseSounds
        if resolvedSounds ~= nil then
            actor.Config.Sounds = resolvedSounds
        end
        local resolvedVoicelines
        if SkinChangerCore.UseCustomSounds then
            resolvedVoicelines = mergeVoiceLineTables(baseVoicelines, merged.Voicelines)
        else
            resolvedVoicelines = copyTable(baseVoicelines)
        end
        if resolvedVoicelines ~= nil then
            actor.Config.Voicelines = resolvedVoicelines
        elseif actor.Config.Voicelines == nil then
            actor.Config.Voicelines = baseVoicelines
        end

        local soundSkinKey = sel.Folder:GetFullName() .. ":sounds=" .. tostring(SkinChangerCore.UseCustomSounds)
        if SkinChangerCore.SoundSkinKey ~= soundSkinKey then
            restoreSoundInstances()
            SkinChangerCore.SoundIdOverrides = {}
            SkinChangerCore.VoiceLineIdOverrides = {}
            SkinChangerCore.PendingSoundIdOverrides = setmetatable({}, { __mode = "k" })
            if SkinChangerCore.UseCustomSounds then
                collectSoundIdOverrides(baseSounds, merged.Sounds, SkinChangerCore.SoundIdOverrides)
                collectSoundIdOverrides(baseVoicelines, resolvedVoicelines, SkinChangerCore.SoundIdOverrides)
                collectSoundIdOverrides(baseVoicelines, resolvedVoicelines, SkinChangerCore.VoiceLineIdOverrides)
                if animationState.OriginalConfigSounds ~= baseSounds then
                    collectSoundIdOverrides(animationState.OriginalConfigSounds, merged.Sounds, SkinChangerCore.SoundIdOverrides)
                end
                if animationState.OriginalConfigVoicelines ~= baseVoicelines then
                    collectSoundIdOverrides(animationState.OriginalConfigVoicelines, resolvedVoicelines, SkinChangerCore.SoundIdOverrides)
                    collectSoundIdOverrides(animationState.OriginalConfigVoicelines, resolvedVoicelines, SkinChangerCore.VoiceLineIdOverrides)
                end
            end
            SkinChangerCore.SoundSkinKey = soundSkinKey
            refreshSoundInstances()
        end

        SkinChangerCore.ExecutionAnimationOverrides = {}
        if SkinChangerCore.UseCustomAnimations then
            collectExecutionIdOverrides(
                animationState.OriginalConfigAnimations,
                merged.Animations,
                SkinChangerCore.ExecutionAnimationOverrides
            )
        end

        local Util_m = require(ReplicatedStorage.Modules.Utilities.Util)

        local skinKey = sel.Folder:GetFullName() .. ":animations=" .. tostring(SkinChangerCore.UseCustomAnimations)
        if SkinChangerCore.AnimationSkinKey ~= skinKey then
            local newAnims = copyTable(animationState.BaseAnimations or {})
            local newManagedTracks = {}

            if SkinChangerCore.UseCustomAnimations then
                local animationRig = actor.Rig
                if not animationRig or not animationRig:IsA("Model") then
                    animationRig = char
                end
                newAnims = loadAnimationOverrides(
                    newAnims,
                    merged.Animations or {},
                    animationRig,
                    Util_m,
                    newManagedTracks
                )
            end

            stopTracksMissingFrom(actor.Animations, newAnims)
            stopTracksMissingFrom(animationState.ManagedTracks, newAnims)
            actor.Animations = newAnims
            animationState.ManagedTracks = newManagedTracks
            SkinChangerCore.AnimationSkinKey = skinKey
        end

        updateExecutionAnimationCache(
            actor,
            animationState,
            merged.Animations,
            SkinChangerCore.UseCustomAnimations,
            Util_m,
            sel
        )
    else
        restoreActorAnimations()
    end

    local isLifeAppearance = false
    local lifeApp = nil
    if type(sel.Config.Instances) == "table" and type(sel.Config.Instances.LifeAppearances) == "table" then
        isLifeAppearance = true
        lifeApp = sel.Config.Instances.LifeAppearances
    elseif type(sel.Config.LifeAppearances) == "table" then
        isLifeAppearance = true
        lifeApp = sel.Config.LifeAppearances
    end

    if isLifeAppearance then
        if SkinChangerCore.AttachedRig and SkinChangerCore.AttachedRig.Parent
            and SkinChangerCore.AttachedRigKey == sel.Folder:GetFullName() then
            return
        end
        cleanupRig()

        local function hideOriginalInstance(instance)
            local ancestor = instance
            local isLifeRig = false
            while ancestor and ancestor ~= char do
                if ancestor:GetAttribute("SkinChangerVisual") then return end
                if ancestor.Name == "Life1" or ancestor.Name == "Life2" then
                    isLifeRig = true
                end
                ancestor = ancestor.Parent
            end

            if isRigHitboxPart(instance) or isRigHitboxPart(instance.Parent) then return end

            local isBasePart = instance:IsA("BasePart")
            if isBasePart and instance == char:FindFirstChild("HumanoidRootPart") then return end
            if not isBasePart and not instance:IsA("Decal") and not instance:IsA("Texture") then return end

            if isBasePart and isLifeRig then
                if SkinChangerCore.OriginalCanCollide[instance] == nil then
                    SkinChangerCore.OriginalCanCollide[instance] = instance.CanCollide
                    SkinChangerCore.OriginalMassless[instance] = instance.Massless
                end
                instance.CanCollide = false
                instance.Massless = true
            end

            local property = isBasePart and "LocalTransparencyModifier" or "Transparency"
            local originals = isBasePart and SkinChangerCore.OriginalLocalTransparency or SkinChangerCore.OriginalTransparency

            if originals[instance] == nil then
                originals[instance] = instance[property]
            end
            if instance[property] ~= 1 then instance[property] = 1 end

            SkinChangerCore.VisibilityConnections[#SkinChangerCore.VisibilityConnections + 1] =
                instance:GetPropertyChangedSignal(property):Connect(function()
                    if instance:IsDescendantOf(char) and instance[property] ~= 1 then
                        instance[property] = 1
                    end
                end)
        end

        local function hideOriginal()
            for _, instance in ipairs(char:GetDescendants()) do
                hideOriginalInstance(instance)
            end
            SkinChangerCore.VisibilityConnections[#SkinChangerCore.VisibilityConnections + 1] =
                char.DescendantAdded:Connect(hideOriginalInstance)
        end

        local function attachLife(lifeIndex)
            local activeLife = lifeApp[lifeIndex]
            if not activeLife then return end
            if activeLife:IsA("Folder") then
                local appearances = activeLife:GetChildren()
                if #appearances == 0 then return end
                activeLife = appearances[math.random(#appearances)]
            end

            local ok, clone = pcall(function() return activeLife:Clone() end)
            if not ok or not clone then return end

            clone.Name = "SkinChangerAppearance"
            clone:SetAttribute("SkinChangerVisual", true)

            local descendants = clone:GetDescendants()
            if clone:IsA("BasePart") then
                table.insert(descendants, clone)
            end
            for _, descendant in ipairs(descendants) do
                if descendant:IsA("Humanoid") then
                    descendant:Destroy()
                elseif descendant:IsA("BasePart") then
                    descendant.CanCollide = false
                    descendant.Massless = true
                    descendant.Anchored = false
                end
            end

            local root = char:FindFirstChild("HumanoidRootPart")
            local cloneRoot = clone:FindFirstChild("HumanoidRootPart")
                or clone:FindFirstChild("Torso")
                or clone:FindFirstChild("UpperTorso")
            if clone:IsA("Model") and root and cloneRoot and cloneRoot:IsA("BasePart") then
                clone:PivotTo(root.CFrame * cloneRoot.CFrame:ToObjectSpace(clone:GetPivot()))
            end

            for _, child in pairs(clone:GetChildren()) do
                local originalPart = char:FindFirstChild(child.Name)
                if child:IsA("BasePart") and originalPart and originalPart:IsA("BasePart") then
                    child.Anchored = false
                    child.CanCollide = false
                    child.Massless = true
                    child.CFrame = originalPart.CFrame
                    local weld = Instance.new("WeldConstraint")
                    weld.Part0 = originalPart
                    weld.Part1 = child
                    weld.Parent = child
                end
            end
            clone.Parent = char
            SkinChangerCore.AttachedRig = clone
        end

        hideOriginal()

        local function updateLife()
            local hasLife2 = false
            for _, child in ipairs(char:GetChildren()) do
                if child.Name == "Life2" and not child:GetAttribute("SkinChangerVisual") then
                    hasLife2 = true
                    break
                end
            end

            if SkinChangerCore.AttachedRig then
                SkinChangerCore.AttachedRig:Destroy()
                SkinChangerCore.AttachedRig = nil
            end
            attachLife(hasLife2 and 2 or 1)
        end

        updateLife()

        SkinChangerCore.LifeAppConnection = char.ChildAdded:Connect(function(child)
            if child.Name == "Life2" and not child:GetAttribute("SkinChangerVisual") then
                task.wait(0.1)
                updateLife()
            end
        end)

        SkinChangerCore.AttachedRigKey = sel.Folder:GetFullName()
        return
    end

    if SkinChangerCore.AttachedRig and SkinChangerCore.AttachedRig.Parent
        and SkinChangerCore.AttachedRigKey == sel.Folder:GetFullName() then
        return
    end
    cleanupRig()

    local rigTemplate, isLoading = findRig(sel)
    if not rigTemplate then
        if not isLoading then
            local warnKey = sel.Folder:GetFullName()
            if not SkinChangerCore.WarnedNoRig[warnKey] then
                SkinChangerCore.WarnedNoRig[warnKey] = true
                warn(`[SkinChanger] No 3D rig found for "{sel.SkinName}" — this skin is render-only.`)
            end
        end
        return
    end

    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local isSurvivorRig = sel.Category == "Survivors"
    local rig, cloneErr = cloneAndFixRig(rigTemplate, char, false, true, sel.Folder)
    if not rig then
        warn(`[SkinChanger] Failed to clone rig for "{sel.SkinName}": {cloneErr}`)
        return
    end

    local rigRoot = getRigRootPart(rig)
    if not rigRoot then
        local baseFolder = ReplicatedStorage.Assets:FindFirstChild(sel.Category)
        if baseFolder then
            baseFolder = baseFolder:FindFirstChild(sel.CharacterName)
            if baseFolder then
                local baseRig = baseFolder:FindFirstChild("Rig")
                if baseRig and baseRig:IsA("Model") then
                    rig:Destroy()
                    rig = cloneAndFixRig(baseRig, char, false, true, sel.Folder)
                    if rig then
                        rigRoot = getRigRootPart(rig)
                    end
                end
            end
        end

        if not rigRoot then
            warn(`[SkinChanger] Rig for "{sel.SkinName}" has no usable BasePart.`)
            if rig then rig:Destroy() end
            return
        end
    end
    if not rig.PrimaryPart then
        pcall(function() rig.PrimaryPart = rigRoot end)
    end

    local attachedByParts = false
    if isSurvivorRig then
        rig:PivotTo(hrp.CFrame * rigRoot.CFrame:ToObjectSpace(rig:GetPivot()))
        attachedByParts = attachRigPartsToCharacter(rig, char)
    end

    if not attachedByParts then
        rig:PivotTo(hrp.CFrame)
    end
    rig:SetAttribute("SkinChangerVisual", true)
    rig.Parent = isSurvivorRig and Workspace or char

    if not rig.Parent then
        warn(`[SkinChanger] Rig for "{sel.SkinName}" failed to parent — retrying on next tick.`)
        rig:Destroy()
        return
    end

    hideStandardCharacterVisuals(char, true)
    if rigRoot.Name == "HumanoidRootPart" or isRigHitboxPart(rigRoot) then
        rigRoot.Transparency = 1
    end

    local weld
    if not attachedByParts then
        weld = Instance.new("Motor6D")
        weld.Name = "SkinChangerWeld"
        weld.Part0 = hrp
        weld.Part1 = rigRoot
        weld.C0 = CFrame.new()
        weld.C1 = CFrame.new()
        weld.Parent = hrp
    end

    SkinChangerCore.AttachedRig    = rig
    SkinChangerCore.AttachedRigKey = sel.Folder:GetFullName()
    SkinChangerCore.AttachedWeld   = weld

    if isSurvivorRig then syncSurvivorRigVisuals(rig, char, actor) end
    syncSkinSpecificRigVisuals(rig, actor, sel.CharacterName)
    SkinChangerCore.SyncConnection = mirrorAnimations(char, rig, actor, sel.CharacterName, isSurvivorRig)
end

local function setupHooks()
    if SkinChangerCore.HooksInstalled then return end
    SkinChangerCore.HooksInstalled = true

    pcall(function()
        local oldNewIndex
        oldNewIndex = hookmetamethod(game, "__newindex", function(self, key, value)
            if SkinChangerCore.Enabled then
                if key == "SoundId" and SkinChangerCore.UseCustomSounds and type(value) == "string"
                    and self:IsA("Sound") then
                    local replacement = resolveSoundReplacement(self, value)
                    if replacement and replacement ~= value and isValidAssetId(replacement) then
                        local wasPlaying = false
                        pcall(function() wasPlaying = self.IsPlaying end)
                        if wasPlaying then pcall(function() self:Stop() end) end
                        SkinChangerCore.PendingSoundIdOverrides[self] = nil
                        value = replacement
                        if wasPlaying then
                            task.defer(function()
                                pcall(function()
                                    if self.Parent and self.SoundId == replacement then
                                        self:Play()
                                    end
                                end)
                            end)
                        end
                    end
                end
                if key == "AnimationId" and self:IsA("Animation") and SkinChangerCore.MergedCache then
                    local anims = SkinChangerCore.UseCustomAnimations and SkinChangerCore.MergedCache.Animations
                    if anims then
                        local configured = anims[self.Name]
                        local newId = type(configured) == "string" and configured or nil
                        if newId then value = newId end
                    end
                end
            end
            if oldNewIndex then return oldNewIndex(self, key, value) end
        end)

        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            local method = getnamecallmethod()
            if method == "Play" and SkinChangerCore.Enabled and SkinChangerCore.UseCustomSounds
                and typeof(self) == "Instance" and self.ClassName == "Sound" then
                local replacement = SkinChangerCore.PendingSoundIdOverrides[self]
                    or resolveSoundReplacement(self, self.SoundId)
                SkinChangerCore.PendingSoundIdOverrides[self] = nil
                if replacement and replacement ~= self.SoundId and isValidAssetId(replacement)
                    and oldNewIndex then
                    local isPlaying = false
                    pcall(function() isPlaying = self.IsPlaying end)
                    if isPlaying then pcall(function() self:Stop() end) end
                    pcall(function() oldNewIndex(self, "SoundId", replacement) end)
                end
            end
            if oldNamecall then return oldNamecall(self, ...) end
        end)
    end)

    if not SkinChangerCore.WorkspaceSoundConnection then
        SkinChangerCore.WorkspaceSoundConnection = Workspace.DescendantAdded:Connect(function(instance)
            if instance:IsA("Sound") then watchSoundInstance(instance) end
        end)
        refreshSoundInstances()
    end

    pcall(function()
        local Sounds_m = require(ReplicatedStorage.Modules.Rendering.Sounds)
        if not Sounds_m.__SkinChangerOriginalGetSound then
            Sounds_m.__SkinChangerOriginalGetSound = Sounds_m.GetSound
        end
        local originalGetSound = Sounds_m.__SkinChangerOriginalGetSound
        Sounds_m.GetSound = function(self, soundId, ...)
            local originalRequested = soundId
            local sound = originalGetSound(self, originalRequested, ...)
            if SkinChangerCore.Enabled and SkinChangerCore.UseCustomSounds
                and type(originalRequested) == "string"
                and typeof(sound) == "Instance" and sound:IsA("Sound") then
                watchSoundInstance(sound)
                local replacement = SkinChangerCore.SoundIdOverrides[originalRequested]
                    or resolveSoundReplacement(sound, originalRequested)
                if replacement and replacement ~= sound.SoundId and isValidAssetId(replacement) then
                    SkinChangerCore.PendingSoundIdOverrides[sound] = replacement
                    pcall(function() sound.SoundId = replacement end)
                end
            end
            return sound
        end
    end)

    pcall(function()
        local Sounds_m = require(ReplicatedStorage.Modules.Rendering.Sounds)
        if not Sounds_m.__SkinChangerOriginalPlay then
            Sounds_m.__SkinChangerOriginalPlay = Sounds_m.Play
        end
        local originalPlay = Sounds_m.__SkinChangerOriginalPlay
        Sounds_m.Play = function(self, soundValue, ...)
            if SkinChangerCore.Enabled and SkinChangerCore.UseCustomSounds
                and next(SkinChangerCore.VoiceLineIdOverrides) ~= nil then
                soundValue = remapVoiceLinePayload(soundValue)
            end
            return originalPlay(self, soundValue, ...)
        end
    end)

    pcall(function()
        local Util_m = require(ReplicatedStorage.Modules.Utilities.Util)
        if not Util_m.__SkinChangerOriginalLoadAnimationFromID then
            Util_m.__SkinChangerOriginalLoadAnimationFromID = Util_m.LoadAnimationFromID
        end
        local originalLoadAnimation = Util_m.__SkinChangerOriginalLoadAnimationFromID
        Util_m.LoadAnimationFromID = function(self, rig, animationId, ...)
            local actor = SkinChangerCore.ActorAnimationState and SkinChangerCore.ActorAnimationState.Actor
            if SkinChangerCore.Enabled and SkinChangerCore.UseCustomAnimations and actor and rig == actor.Rig
                and type(animationId) == "string" then
                animationId = SkinChangerCore.ExecutionAnimationOverrides[animationId] or animationId
            end
            return originalLoadAnimation(self, rig, animationId, ...)
        end
    end)
end

SkinChangerCore.Skins = scanSkins()
setupHooks()
SkinChangerCore.Apply = applySkin

Players.LocalPlayer.CharacterAdded:Connect(function()
    cleanupRig()
    restoreActorAnimations()
    SkinChangerCore.AttachedRig    = nil
    SkinChangerCore.AttachedWeld   = nil
    SkinChangerCore.AttachedRigKey = nil
    SkinChangerCore.OriginalTransparency = {}
    SkinChangerCore.LastAppliedSkin = nil
    if SkinChangerCore.SyncConnection then
        SkinChangerCore.SyncConnection:Disconnect()
        SkinChangerCore.SyncConnection = nil
    end
    if SkinChangerCore.LifeAppConnection then
        SkinChangerCore.LifeAppConnection:Disconnect()
        SkinChangerCore.LifeAppConnection = nil
    end
    
    task.spawn(function()
        local timeout = 0
        
        while not Actors_m.CurrentActors[Players.LocalPlayer] and timeout < 10 do
            task.wait(0.1)
            timeout += 0.1
        end
        
        task.wait(2)
        
        if SkinChangerCore.Enabled then 
            applySkin() 
        end
    end)
end)

task.spawn(function()
    while task.wait(3) do
        if SkinChangerCore.Enabled then
            if SkinChangerCore.AttachedRig and not SkinChangerCore.AttachedRig.Parent then
                SkinChangerCore.AttachedRig = nil
                SkinChangerCore.AttachedRigKey = nil
                SkinChangerCore.AttachedWeld = nil
            end
            applySkin()
        end
    end
end)

print("skinchanger is loaded normally")

return SkinChangerCore
