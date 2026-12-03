local __a1b2c3 = setmetatable({}, {
    __index = function(__d4e5f6, __g7h8i9)
        local __j0k1l2, __m3n4o5 = pcall(function()
            return game:GetService(__g7h8i9)
        end)
        if __m3n4o5 then
            return cloneref(__m3n4o5)
        end
        return nil
    end
})

local __p6q7r8 = getgenv()
if __p6q7r8.__s9t0u1 then
    __p6q7r8.__s9t0u1:Shutdown()
end

local __v2w3x4 = __a1b2c3.Players
local __y5z6a7 = __a1b2c3.RunService
local __b8c9d0 = __a1b2c3.ReplicatedStorage
local __e1f2g3 = __a1b2c3.Workspace
local __h4i5j6 = __a1b2c3.UserInputService
local __ts     = __a1b2c3.TweenService
local __k7l8m9 = __v2w3x4.LocalPlayer
local __n0o1p2 = __e1f2g3.CurrentCamera
local __q3r4s5 = __k7l8m9.PlayerScripts
local __t6u7v8 = require(__q3r4s5.Modules.ItemTypes.Gun)
local __w9x0y1 = require(__b8c9d0.Modules.Utility)
local EnumLibrary = require(__b8c9d0.Modules.EnumLibrary)
local FighterController
pcall(function()
    FighterController = require(__q3r4s5.Controllers.FighterController)
end)

local DESYNC_KNIFE_STUDS   = 15
local DESYNC_MODE          = 'enemy'
local DESYNC_FLIP_INTERVAL = 0.005
local __desyncLastFlip     = 0
local __desyncStep         = 0

local VOID_CFRAME = CFrame.new(
    math.random(-100000, -10000),
    100000,
    math.random(-100000, 10000)
)

-- chainsaw added — same offset logic as knife
local KNIFE_ITEMS = { ['Knife'] = true, ['Daggers'] = true, ['Chainsaw'] = true }

local __cleanRemote = Instance.new('RemoteEvent')
local fireServerNative
if clonefunction then
    fireServerNative = clonefunction(__cleanRemote.FireServer)
else
    fireServerNative = function(remote, ...) return remote:FireServer(...) end
end
pcall(function() __cleanRemote:Destroy() end)

-- ─────────────────────────────────────────────
--  Tripmine tracker
--  watches CollectionService tag 'SubspaceTripmine'
--  sets __tripmineActive = true when any enemy mine is live
-- ─────────────────────────────────────────────
local __tripmineActive = false
local __tripmineAddConn = nil
local __tripmineRemConn = nil

local function __isEnemyTripmine(tm)
    local placedBy = tm:GetAttribute('PlacedByUserID')
    local teamId   = tm:GetAttribute('TeamID')
    local myTeam   = __k7l8m9:GetAttribute('TeamID')
    -- check environment match so only mines in the same map count
    local myChar  = __k7l8m9.Character
    local myEnvId = myChar and myChar:GetAttribute('EnvironmentID')
    local tmEnvId = tm:GetAttribute('EnvironmentID')
    if myEnvId and tmEnvId and myEnvId ~= tmEnvId then
        return false
    end
    local friendly = placedBy == __k7l8m9.UserId
    if not friendly and myTeam ~= nil and teamId ~= nil then
        friendly = myTeam == teamId
    end
    return not friendly
end

local function __refreshTripmineState()
    local cs = game:GetService('CollectionService')
    for _, tm in ipairs(cs:GetTagged('SubspaceTripmine')) do
        if pcall(function() return tm.Parent end) and __isEnemyTripmine(tm) then
            __tripmineActive = true
            return
        end
    end
    __tripmineActive = false
end

local function __initTripmineTracker()
    local cs = game:GetService('CollectionService')
    __tripmineAddConn = cs:GetInstanceAddedSignal('SubspaceTripmine'):Connect(function(tm)
        if __isEnemyTripmine(tm) then
            __tripmineActive = true
        end
    end)
    __tripmineRemConn = cs:GetInstanceRemovedSignal('SubspaceTripmine'):Connect(function()
        __refreshTripmineState()
    end)
    __refreshTripmineState()
end

-- ─────────────────────────────────────────────
--  UI  (portrait card, left side, 110 × 160)
-- ─────────────────────────────────────────────
local function __getUIParent()
    if type(gethui) == 'function' then
        local ok, h = pcall(gethui)
        if ok and h then return h end
    end
    local ok, cg = pcall(function() return cloneref(game:GetService('CoreGui')) end)
    if ok and cg then return cg end
    return __k7l8m9.PlayerGui
end

local __gui = Instance.new('ScreenGui')
__gui.Name = '__rbui'
__gui.ResetOnSpawn = false
__gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
__gui.IgnoreGuiInset = true
__gui.Parent = __getUIParent()

local CARD_HIDDEN_POS  = UDim2.new(-0.25, 0, 0.35, 0)
local CARD_VISIBLE_POS = UDim2.new(0,      8, 0.35, 0)

local __card = Instance.new('Frame')
__card.Size              = UDim2.new(0, 110, 0, 160)
__card.Position          = CARD_HIDDEN_POS
__card.BackgroundColor3  = Color3.fromRGB(8, 8, 12)
__card.BackgroundTransparency = 0.12
__card.BorderSizePixel   = 0
__card.Visible           = true
__card.Parent            = __gui
do
    local c = Instance.new('UICorner'); c.CornerRadius = UDim.new(0,6); c.Parent = __card
    local s = Instance.new('UIStroke'); s.Color = Color3.fromRGB(50,50,65); s.Thickness = 1; s.Parent = __card
end

local __avatar = Instance.new('ImageLabel')
__avatar.Size             = UDim2.new(0, 40, 0, 40)
__avatar.Position         = UDim2.new(0, 35, 0, 10)
__avatar.BackgroundColor3 = Color3.fromRGB(18, 18, 26)
__avatar.BorderSizePixel  = 0
__avatar.Image            = ''
__avatar.Parent           = __card
do
    local c = Instance.new('UICorner'); c.CornerRadius = UDim.new(0,5); c.Parent = __avatar
    local s = Instance.new('UIStroke'); s.Color = Color3.fromRGB(55,55,75); s.Thickness = 1; s.Parent = __avatar
end

local __statusDot = Instance.new('Frame')
__statusDot.Size             = UDim2.new(0, 7, 0, 7)
__statusDot.Position         = UDim2.new(1, -11, 0, 6)
__statusDot.BackgroundColor3 = Color3.fromRGB(100, 100, 120)
__statusDot.BorderSizePixel  = 0
__statusDot.Parent           = __card
do local c = Instance.new('UICorner'); c.CornerRadius = UDim.new(1,0); c.Parent = __statusDot end

local __nameLabel = Instance.new('TextLabel')
__nameLabel.Size              = UDim2.new(1, -8, 0, 14)
__nameLabel.Position          = UDim2.new(0, 4, 0, 54)
__nameLabel.BackgroundTransparency = 1
__nameLabel.Font              = Enum.Font.GothamBold
__nameLabel.TextSize          = 10
__nameLabel.TextColor3        = Color3.fromRGB(240, 240, 245)
__nameLabel.TextXAlignment    = Enum.TextXAlignment.Center
__nameLabel.TextTruncate      = Enum.TextTruncate.AtEnd
__nameLabel.Text              = ''
__nameLabel.Parent            = __card

local __hpBarBg = Instance.new('Frame')
__hpBarBg.Size             = UDim2.new(1, -12, 0, 5)
__hpBarBg.Position         = UDim2.new(0, 6, 0, 72)
__hpBarBg.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
__hpBarBg.BorderSizePixel  = 0
__hpBarBg.Parent           = __card
do local c = Instance.new('UICorner'); c.CornerRadius = UDim.new(0,3); c.Parent = __hpBarBg end

local __hpFill = Instance.new('Frame')
__hpFill.Size             = UDim2.new(1, 0, 1, 0)
__hpFill.BackgroundColor3 = Color3.fromRGB(80, 220, 100)
__hpFill.BorderSizePixel  = 0
__hpFill.Parent           = __hpBarBg
do local c = Instance.new('UICorner'); c.CornerRadius = UDim.new(0,3); c.Parent = __hpFill end

local __hpLabel = Instance.new('TextLabel')
__hpLabel.Size              = UDim2.new(1, -8, 0, 11)
__hpLabel.Position          = UDim2.new(0, 4, 0, 80)
__hpLabel.BackgroundTransparency = 1
__hpLabel.Font              = Enum.Font.Gotham
__hpLabel.TextSize          = 9
__hpLabel.TextColor3        = Color3.fromRGB(165, 165, 180)
__hpLabel.TextXAlignment    = Enum.TextXAlignment.Center
__hpLabel.Text              = ''
__hpLabel.Parent            = __card

local __weapViewport = Instance.new('ViewportFrame')
__weapViewport.Size               = UDim2.new(0, 36, 0, 26)
__weapViewport.Position           = UDim2.new(0, 37, 0, 95)
__weapViewport.BackgroundColor3   = Color3.fromRGB(14, 14, 20)
__weapViewport.BackgroundTransparency = 0.3
__weapViewport.BorderSizePixel    = 0
__weapViewport.Ambient            = Color3.new(1,1,1)
__weapViewport.LightDirection     = Vector3.new(-1,-2,-1)
__weapViewport.Parent             = __card
do
    local c = Instance.new('UICorner'); c.CornerRadius = UDim.new(0,4); c.Parent = __weapViewport
    local s = Instance.new('UIStroke'); s.Color = Color3.fromRGB(45,45,60); s.Thickness = 1; s.Parent = __weapViewport
end

local __vpCam = Instance.new('Camera')
__vpCam.Parent = __weapViewport
__weapViewport.CurrentCamera = __vpCam

local __weapNameLabel = Instance.new('TextLabel')
__weapNameLabel.Size              = UDim2.new(1, -8, 0, 13)
__weapNameLabel.Position          = UDim2.new(0, 4, 0, 125)
__weapNameLabel.BackgroundTransparency = 1
__weapNameLabel.Font              = Enum.Font.GothamBold
__weapNameLabel.TextSize          = 10
__weapNameLabel.TextColor3        = Color3.fromRGB(120, 190, 255)
__weapNameLabel.TextXAlignment    = Enum.TextXAlignment.Center
__weapNameLabel.TextTruncate      = Enum.TextTruncate.AtEnd
__weapNameLabel.Text              = ''
__weapNameLabel.Parent            = __card

local __ammoLabel = Instance.new('TextLabel')
__ammoLabel.Size              = UDim2.new(1, -8, 0, 11)
__ammoLabel.Position          = UDim2.new(0, 4, 0, 141)
__ammoLabel.BackgroundTransparency = 1
__ammoLabel.Font              = Enum.Font.Gotham
__ammoLabel.TextSize          = 9
__ammoLabel.TextColor3        = Color3.fromRGB(190, 190, 205)
__ammoLabel.TextXAlignment    = Enum.TextXAlignment.Center
__ammoLabel.Text              = ''
__ammoLabel.Parent            = __card

-- ─────────────────────────────────────────────
--  Tweens
-- ─────────────────────────────────────────────
local TI_SLIDE = TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local TI_HP    = TweenInfo.new(0.18, Enum.EasingStyle.Quad,  Enum.EasingDirection.Out)
local TI_PULSE = TweenInfo.new(0.35, Enum.EasingStyle.Sine,  Enum.EasingDirection.InOut)
local TI_DOT   = TweenInfo.new(0.2,  Enum.EasingStyle.Quad,  Enum.EasingDirection.Out)

local __cardVisible = false
local __pulseConn   = nil
local __lastHpPct   = 1

local function __slideCard(show)
    if __cardVisible == show then return end
    __cardVisible = show
    __ts:Create(__card, TI_SLIDE, {
        Position = show and CARD_VISIBLE_POS or CARD_HIDDEN_POS
    }):Play()
end

local function __tweenHpBar(pct)
    __ts:Create(__hpFill, TI_HP, { Size = UDim2.new(math.clamp(pct,0,1),0,1,0) }):Play()
    local col = pct > 0.6 and Color3.fromRGB(80,220,100)
             or pct > 0.3 and Color3.fromRGB(255,200,50)
             or Color3.fromRGB(230,60,60)
    __ts:Create(__hpFill, TI_HP, { BackgroundColor3 = col }):Play()
    if pct <= 0.3 and __lastHpPct > 0.3 then
        if __pulseConn then __pulseConn:Disconnect() end
        local pulsing = true
        local function doPulse()
            if not pulsing then return end
            __ts:Create(__hpFill, TI_PULSE, { BackgroundTransparency = 0.55 }):Play()
            task.delay(0.35, function()
                if not pulsing then return end
                __ts:Create(__hpFill, TI_PULSE, { BackgroundTransparency = 0 }):Play()
                task.delay(0.35, doPulse)
            end)
        end
        doPulse()
        __pulseConn = { Disconnect = function() pulsing = false end }
    elseif pct > 0.3 and __lastHpPct <= 0.3 then
        if __pulseConn then __pulseConn:Disconnect(); __pulseConn = nil end
        __ts:Create(__hpFill, TI_HP, { BackgroundTransparency = 0 }):Play()
    end
    __lastHpPct = pct
end

local function __setDot(locked)
    __ts:Create(__statusDot, TI_DOT, {
        BackgroundColor3 = locked and Color3.fromRGB(80,220,100) or Color3.fromRGB(100,100,120)
    }):Play()
end

task.delay(0.5, function() __slideCard(true) end)

-- ─────────────────────────────────────────────
--  Avatar
-- ─────────────────────────────────────────────
local __avatarCache  = {}
local __lastAvatarId = nil

local function __loadAvatar(userId)
    if __avatarCache[userId] then __avatar.Image = __avatarCache[userId]; return end
    task.spawn(function()
        local ok, url = pcall(function()
            return cloneref(game:GetService('Players')):GetUserThumbnailAsync(
                userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
        end)
        if ok and url then
            __avatarCache[userId] = url
            __avatar.ImageTransparency = 1
            __avatar.Image = url
            __ts:Create(__avatar, TI_HP, { ImageTransparency = 0 }):Play()
        end
    end)
end

-- ─────────────────────────────────────────────
--  Weapon viewport
-- ─────────────────────────────────────────────
local __weapModelCache = {}
local __lastWeapName   = nil

local function __clearViewport()
    for _, c in __weapViewport:GetChildren() do
        if not c:IsA('Camera') then c:Destroy() end
    end
end

local function __frameModelInViewport(model)
    local ok, cf, size = pcall(function() return model:GetBoundingBox() end)
    if not ok or not cf then return end
    local dist = math.max(size.X, size.Y, size.Z) * 1.8
    __vpCam.CFrame = CFrame.new(cf.Position + Vector3.new(dist*0.6, dist*0.3, dist), cf.Position)
end

local function __loadWeaponModel(weapName, targetChar)
    if __lastWeapName == weapName then return end
    __lastWeapName = weapName
    __clearViewport()
    task.spawn(function()
        if __weapModelCache[weapName] then
            local clone = __weapModelCache[weapName]:Clone()
            clone.Parent = __weapViewport
            __frameModelInViewport(clone)
            return
        end
        local found = nil
        if targetChar then
            for _, obj in ipairs(targetChar:GetChildren()) do
                if (obj:IsA('Model') or obj:IsA('Tool'))
                    and obj.Name ~= 'HumanoidRootPart'
                    and obj.Name ~= targetChar.Name
                then found = obj; break end
            end
        end
        if not found then
            for _, obj in ipairs(__b8c9d0:GetDescendants()) do
                if obj.Name == weapName and (obj:IsA('Model') or obj:IsA('Tool')) then
                    found = obj; break
                end
            end
        end
        if found then
            local ok2, clone = pcall(function() return found:Clone() end)
            if ok2 and clone then
                __weapModelCache[weapName] = found
                for _, s in clone:GetDescendants() do
                    if s:IsA('Script') or s:IsA('LocalScript') or s:IsA('ModuleScript') then s:Destroy() end
                end
                clone.Parent = __weapViewport
                __frameModelInViewport(clone)
            end
        end
    end)
end

-- ─────────────────────────────────────────────
--  Character proxy
-- ─────────────────────────────────────────────
local __z2a3b4 = setmetatable({}, {
    __index = function(_, k)
        local c = __k7l8m9.Character
        if not c then return nil end
        if k == "__root" then return c:FindFirstChild("HumanoidRootPart") end
        if k == "__head" then return c:FindFirstChild("Head") end
    end
})

__p6q7r8.__s9t0u1 = {}

do
    local __i1j2k3 = __p6q7r8.__s9t0u1

    function __i1j2k3:__isEnemy(player)
        if player == nil or player == __k7l8m9 then return false end
        local myTeamId    = __k7l8m9:GetAttribute('TeamID')
        local theirTeamId = player:GetAttribute('TeamID')
        if myTeamId ~= nil and theirTeamId ~= nil then return myTeamId ~= theirTeamId end
        if __k7l8m9.Team ~= nil and player.Team ~= nil then return __k7l8m9.Team ~= player.Team end
        return true
    end

    function __i1j2k3:__isTargetKatanaDeflecting(targetPlayer)
        if not FighterController or not FighterController.Objects then return false end
        for _, fo in FighterController.Objects do
            if fo.Player ~= targetPlayer then continue end
            local item = rawget(fo, 'EquippedItem')
            if not item or item.Name ~= 'Katana' then return false end
            local now = tick()
            local ac = rawget(item, '_attack_cooldown')
            local dc = rawget(item, '_deflect_cooldown')
            local dh = rawget(item, '_deflect_hash')
            return type(ac)=='number' and ac>now
               and type(dc)=='number' and dc>now
               and type(dh)=='number' and dh%2==1
        end
        return false
    end

    -- handles Knife, Daggers, and Chainsaw — all go to knife-offset position
    function __i1j2k3:__isTargetUsingKnifeOrChainsaw(targetPlayer)
        if not FighterController then return false end
        local fighter = nil
        if FighterController.Objects then
            for _, fo in FighterController.Objects do
                if fo.Player == targetPlayer then fighter = fo; break end
            end
        end
        if not fighter and type(FighterController.GetFighter)=='function' then
            fighter = FighterController:GetFighter(targetPlayer)
            if not fighter and targetPlayer.Character then
                fighter = FighterController:GetFighter(targetPlayer.Character)
            end
        end
        if not fighter then return false end
        local function resolveName(item)
            if type(item)~='table' then return nil end
            if type(item.Name)=='string' and item.Name~='' then return item.Name end
            local info = rawget(item,'Info')
            if type(info)=='table' and type(info.Name)=='string' and info.Name~='' then return info.Name end
            if type(item.ItemName)=='string' and item.ItemName~='' then return item.ItemName end
            return nil
        end
        local eq = rawget(fighter,'EquippedItem')
        if eq then
            local n = resolveName(eq)
            if n and KNIFE_ITEMS[n] then return true end
            if n then return false end
        end
        local inv = fighter.Loadout or fighter.Slots or fighter.Items or fighter.EquippedItems
        if type(inv)~='table' then return false end
        for _, item in pairs(inv) do
            if type(item)=='table' then
                local n = resolveName(item)
                if n and KNIFE_ITEMS[n] and rawget(item,'IsEquipped') then return true end
            end
        end
        return false
    end

    function __i1j2k3:__init()
        self.__active        = true
        self.__target        = nil
        self.__displayTarget = nil
        self.__desync        = false
        self.__conn1         = nil
        self.__conn2         = nil
        self.__oldfunc       = nil
        self.__lastShot      = 0
        self.__statusConn    = nil
        self.__spawnGrace    = tick() + 3
        self:__setup()
    end

    function __i1j2k3:__isImmune(player)
        if not player then return true end
        if not FighterController or not FighterController.Objects then return false end
        for _, fo in FighterController.Objects do
            if fo.Player ~= player then continue end
            local entity = rawget(fo,'Entity')
            if not entity or not entity:IsAlive() then return true end
            local data = rawget(entity,'Data')
            if data ~= nil and rawget(data,'IsInvincible')==true then return true end
            return false
        end
        return false
    end

    function __i1j2k3:__getLocalFighter()
        if not FighterController then return nil end
        if FighterController.LocalFighter then return FighterController.LocalFighter end
        if type(FighterController.GetFighter)=='function' then
            local f = FighterController:GetFighter(__k7l8m9)
            if f then return f end
            if __k7l8m9.Character then
                f = FighterController:GetFighter(__k7l8m9.Character)
                if f then return f end
            end
        end
        return nil
    end

    function __i1j2k3:__itemObjectId(item)
        local d = rawget(item,'Data'); return d and rawget(d,'ObjectID') or nil
    end
    function __i1j2k3:__itemType(item)
        local i = rawget(item,'Info'); return i and rawget(i,'Type') or nil
    end
    function __i1j2k3:__itemIsRaycast(item)
        local i = rawget(item,'Info'); return i and rawget(i,'IsRaycast')==true
    end
    function __i1j2k3:__itemAmmo(item)
        local d = rawget(item,'Data'); local a = d and rawget(d,'Ammo')
        return type(a)=='number' and a or 0
    end
    function __i1j2k3:__itemAmmoReserve(item)
        local d = rawget(item,'Data'); local r = d and rawget(d,'AmmoReserve')
        return type(r)=='number' and r or 0
    end
    function __i1j2k3:__itemIsEquipped(item) return rawget(item,'IsEquipped') end
    function __i1j2k3:__itemIsReloading(item)
        local now = tick()
        local rc = rawget(item,'_reload_cooldown')
        if type(rc)=='number' and now<rc then return true end
        local nc = rawget(item,'_shoot_cooldown_no_ammo')
        return type(nc)=='number' and now<nc
    end
    function __i1j2k3:__itemCategory(k)
        if k==1 then return 'Primary' end
        if k==2 then return 'Secondary' end
        if k==3 then return 'Melee' end
        return nil
    end
    function __i1j2k3:__itemName(item)
        return rawget(item,'Name') or rawget(item,'ItemName') or '—'
    end

    function __i1j2k3:__getEquippedGun()
        local fighter = self:__getLocalFighter(); if not fighter then return nil end
        local items = rawget(fighter,'Items'); if type(items)~='table' then return nil end
        for sk, item in next, items do
            if type(item)=='table' and self:__itemCategory(sk)~=nil
                and self:__itemType(item)=='Gun' and self:__itemIsEquipped(item) then
                return item
            end
        end
        return nil
    end

    function __i1j2k3:__isLocalReloading()
        local gun = self:__getEquippedGun(); if not gun then return false end
        return self:__itemIsReloading(gun)
    end

    function __i1j2k3:__getAction(fighter)
        if not fighter then return nil end
        local items = rawget(fighter,'Items'); if type(items)~='table' then return nil end
        local eq, eqi = nil, nil
        for sk, item in next, items do
            if type(item)=='table' and self:__itemCategory(sk)~=nil
                and self:__itemType(item)=='Gun' and self:__itemIsEquipped(item) then
                eq = item; eqi = sk; break
            end
        end
        if not eq then return nil end
        if self:__itemAmmo(eq) > 0 then return { type='Attack', item=eq, index=eqi } end
        if self:__itemAmmoReserve(eq) > 0 then return { type='Reload', item=eq, index=eqi } end
        return nil
    end

    function __i1j2k3:__fireReload(item)
        local oid = self:__itemObjectId(item); if not oid then return end
        local remote = __b8c9d0.Remotes.Replication.Fighter.UseItem
        local start  = EnumLibrary:ToEnum("StartReloading")
        local reload = EnumLibrary:ToEnum("Reload")
        if not (remote and start and reload) then return end
        fireServerNative(remote, oid, start, { [utf8.char(1)]=reload, [utf8.char(2)]=reload }, nil)
    end

    function __i1j2k3:__idleReload()
        local fighter = self:__getLocalFighter(); if not fighter then return end
        local items = rawget(fighter,'Items'); if type(items)~='table' then return end
        for sk, item in next, items do
            if type(item)~='table' then continue end
            if self:__itemCategory(sk)==nil then continue end
            if self:__itemType(item)~='Gun' then continue end
            if not self:__itemIsEquipped(item) then continue end
            local info = rawget(item,'Info')
            local maxAmmo = info and rawget(info,'MaxAmmo') or nil
            if maxAmmo and self:__itemAmmo(item) >= maxAmmo then return end
            if self:__itemAmmoReserve(item) <= 0 then return end
            if self:__itemIsReloading(item) then return end
            self:__fireReload(item); return
        end
    end

    function __i1j2k3:__autoShoot(targetPlayer, targetChar)
        if self:__isTargetKatanaDeflecting(targetPlayer) then return end
        local fighter = self:__getLocalFighter(); if not fighter then return end
        local action = self:__getAction(fighter); if not action then return end
        if action.type == 'Reload' then
            if self:__itemIsReloading(action.item) then return end
            self:__fireReload(action.item); return
        end
        if action.type ~= 'Attack' then return end
        local item = action.item; if not item then return end
        if self:__itemIsReloading(item) then return end
        local shootCD = rawget(item,'_shoot_cooldown')
        if type(shootCD)=='number' and tick()<shootCD then return end
        local now = tick()
        if now - self.__lastShot < 0.00000005 then return end
        local head = targetChar:FindFirstChild("Head"); if not head then return end
        local oid = self:__itemObjectId(item); if not oid then return end
        local headPos = head.Position
        local headCF  = head.CFrame
        local aimCF   = CFrame.new(headPos, headPos + headCF.LookVector)
        local objOff  = headCF:ToObjectSpace(CFrame.new(headPos + Vector3.new(
            math.random()*0.1, math.random()*0.1, math.random()*0.1)))
        local inner = {
            [utf8.char(0)] = __w9x0y1:EncodeCFrame(aimCF),
            [utf8.char(1)] = __w9x0y1:EncodeCFrame(CFrame.new(headPos)),
            [utf8.char(2)] = head,
            [utf8.char(3)] = __w9x0y1:EncodeCFrame(objOff),
        }
        local payload = self:__itemIsRaycast(item)
            and { [utf8.char(1)]=inner, [utf8.char(2)]=true }
            or  { [utf8.char(1)]=inner }
        local remote = __b8c9d0.Remotes.Replication.Fighter.UseItem
        local token  = EnumLibrary:ToEnum("StartShooting")
        if not (remote and token) then return end
        fireServerNative(remote, oid, token, payload, nil)
        self.__lastShot = now
    end

    function __i1j2k3:__getTargetInfo(targetPlayer)
        local char = targetPlayer.Character
        local hp, maxHp = 0, 100
        local weapName, ammo, reserve = '—', 0, 0
        if char then
            local hum = char:FindFirstChildWhichIsA('Humanoid')
            if hum then hp = math.floor(hum.Health); maxHp = math.max(1,math.floor(hum.MaxHealth)) end
        end
        if FighterController and FighterController.Objects then
            for _, fo in FighterController.Objects do
                if fo.Player ~= targetPlayer then continue end
                local items = rawget(fo,'Items')
                if type(items)=='table' then
                    for sk, item in next, items do
                        if type(item)=='table' and self:__itemCategory(sk)~=nil and self:__itemIsEquipped(item) then
                            weapName = self:__itemName(item)
                            ammo     = math.floor(self:__itemAmmo(item))
                            reserve  = math.floor(self:__itemAmmoReserve(item))
                            break
                        end
                    end
                end
                if weapName == '—' then
                    local eq = rawget(fo,'EquippedItem')
                    if eq then
                        weapName = self:__itemName(eq)
                        ammo     = math.floor(self:__itemAmmo(eq))
                        reserve  = math.floor(self:__itemAmmoReserve(eq))
                    end
                end
                break
            end
        end
        return hp, maxHp, weapName, ammo, reserve, char
    end

    function __i1j2k3:__findDisplay()
        local myChar = __k7l8m9.Character; if not myChar then return nil end
        local myRoot = myChar:FindFirstChild("HumanoidRootPart"); if not myRoot then return nil end
        local closest, closestDist = nil, math.huge
        for _, player in next, __v2w3x4:GetPlayers() do
            if player == __k7l8m9 then continue end
            if not self:__isEnemy(player) then continue end
            local char = player.Character; if not char then continue end
            local root = char:FindFirstChild("HumanoidRootPart")
            local head = char:FindFirstChild("Head")
            local hum  = char:FindFirstChildWhichIsA("Humanoid")
            if not (root and head and hum and hum.Health > 0) then continue end
            local dist = (myRoot.Position - root.Position).Magnitude
            if dist < closestDist then closestDist = dist; closest = player end
        end
        return closest
    end

    function __i1j2k3:__updateCard()
        if not self.__active then return end
        local target = self.__displayTarget or self.__curr
        if not target or not target.Character then
            __slideCard(false)
            return
        end
        __slideCard(true)
        if __lastAvatarId ~= target.UserId then
            __lastAvatarId = target.UserId
            __avatar.Image = ''
            __loadAvatar(target.UserId)
        end
        local hp, maxHp, weapName, ammo, reserve, char = self:__getTargetInfo(target)
        __nameLabel.Text     = target.Name
        __hpLabel.Text       = hp .. ' / ' .. maxHp
        __weapNameLabel.Text = weapName
        __ammoLabel.Text     = ammo .. ' / ' .. reserve
        __tweenHpBar(math.clamp(hp / maxHp, 0, 1))
        __loadWeaponModel(weapName, char)
        __setDot(self.__curr == target)
    end

    function __i1j2k3:__setup()
        -- start tripmine tracker
        __initTripmineTracker()

        self.__conn1 = __y5z6a7.Heartbeat:Connect(function()
            if not self.__active then return end
            self.__displayTarget = self:__findDisplay()
            local newTarget = self:__find()
            self.__target = newTarget
            if newTarget then
                if not self.__desync or self.__curr ~= newTarget then
                    self:__desync_start(newTarget)
                end
            else
                self:__idleReload()
                local root = __z2a3b4.__root
                if root then
                    local oc = root.CFrame; local ov = root.Velocity; local or_ = root.RotVelocity
                    root.CFrame = VOID_CFRAME
                    __y5z6a7:BindToRenderStep("__restore", 101, function()
                        root.CFrame = oc; root.Velocity = ov; root.RotVelocity = or_
                        __y5z6a7:UnbindFromRenderStep("__restore")
                    end)
                end
                if self.__desync then self:__desync_stop() end
            end
        end)

        self.__statusConn = __y5z6a7.RenderStepped:Connect(function()
            self:__updateCard()
        end)

        __k7l8m9.CharacterAdded:Connect(function()
            self.__spawnGrace = tick() + 3
            if self.__desync then self:__desync_stop() end
            -- re-seed environment check on respawn
            task.delay(1, __refreshTripmineState)
        end)

        local __l4m5n6 = __t6u7v8.StartShooting
        self.__oldfunc = __l4m5n6
        __t6u7v8.StartShooting = function(__o7p8q9, ...)
            local __r0s1t2 = {__l4m5n6(__o7p8q9, ...)}
            if not __o7p8q9.ClientFighter or not __o7p8q9.ClientFighter.IsLocalPlayer then return unpack(__r0s1t2) end
            local __u3v4w5 = __r0s1t2[3]
            if not __u3v4w5 or typeof(__u3v4w5)~="table" then return unpack(__r0s1t2) end
            __r0s1t2[4] = true
            local __x6y7z8 = self.__target
            if not self.__active or not __x6y7z8 or not __x6y7z8.Character then return unpack(__r0s1t2) end
            if self:__isTargetKatanaDeflecting(__x6y7z8) then return unpack(__r0s1t2) end
            if not self.__desync or self.__curr ~= __x6y7z8 then self:__desync_start(__x6y7z8) end
            local head = __x6y7z8.Character:FindFirstChild("Head")
            if not head then return unpack(__r0s1t2) end
            local hp = head.Position; local hcf = head.CFrame
            local off = hcf:ToObjectSpace(CFrame.new(hp + Vector3.new(math.random()*0.1,math.random()*0.1,math.random()*0.1)))
            __u3v4w5[utf8.char(0)] = __w9x0y1:EncodeCFrame(CFrame.new(hp, hp+hcf.LookVector))
            __u3v4w5[utf8.char(1)] = __w9x0y1:EncodeCFrame(CFrame.new(hp))
            __u3v4w5[utf8.char(2)] = head
            __u3v4w5[utf8.char(3)] = __w9x0y1:EncodeCFrame(off)
            return unpack(__r0s1t2)
        end
    end

    function __i1j2k3:__find()
        if tick() < self.__spawnGrace then return nil end
        local myChar = __k7l8m9.Character; if not myChar then return nil end
        local myRoot = myChar:FindFirstChild("HumanoidRootPart"); if not myRoot then return nil end
        local closest, closestDist = nil, math.huge
        for _, player in next, __v2w3x4:GetPlayers() do
            if player == __k7l8m9 then continue end
            if not self:__isEnemy(player) then continue end
            if self:__isImmune(player) then continue end
            local char = player.Character; if not char then continue end
            local root = char:FindFirstChild("HumanoidRootPart")
            local head = char:FindFirstChild("Head")
            local hum  = char:FindFirstChildWhichIsA("Humanoid")
            if not (root and head and hum and hum.Health > 0) then continue end
            local dist = (myRoot.Position - root.Position).Magnitude
            if dist < closestDist then closestDist = dist; closest = player end
        end
        return closest
    end

    function __i1j2k3:__desync_start(__c3d4e5)
        if self.__conn2 then self.__conn2:Disconnect() end
        self.__desync = true
        self.__curr = __c3d4e5
        self.__conn2 = __y5z6a7.Heartbeat:Connect(function()
            if not self.__desync then return end
            local root = __z2a3b4.__root; if not root then return end
            local char = __c3d4e5.Character
            if not char then self:__desync_stop() return end
            local enemyRoot = char:FindFirstChild("HumanoidRootPart")
            if not enemyRoot then self:__desync_stop() return end
            local enemyHead = char:FindFirstChild("Head")
            local enemyLook = (enemyHead and enemyHead.CFrame.LookVector) or enemyRoot.CFrame.LookVector
            local oc = root.CFrame; local ov = root.Velocity; local or_ = root.RotVelocity

            -- ── priority 1: katana deflect → void, no shoot ──
            if self:__isTargetKatanaDeflecting(__c3d4e5) then
                root.CFrame = VOID_CFRAME
                __y5z6a7:BindToRenderStep("__restore", 101, function()
                    local rp = oc.Position
                    root.CFrame = CFrame.lookAt(rp, rp+enemyLook)
                    root.Velocity = ov; root.RotVelocity = or_
                    __y5z6a7:UnbindFromRenderStep("__restore")
                end)
                return
            end

            -- ── priority 2: enemy tripmine live → void, no shoot ──
            -- stay there until __refreshTripmineState() clears the flag
            if __tripmineActive then
                root.CFrame = VOID_CFRAME
                __y5z6a7:BindToRenderStep("__restore", 101, function()
                    local rp = oc.Position
                    root.CFrame = CFrame.lookAt(rp, rp+enemyLook)
                    root.Velocity = ov; root.RotVelocity = or_
                    __y5z6a7:UnbindFromRenderStep("__restore")
                end)
                return
            end

            local headPos    = enemyHead and enemyHead.Position or enemyRoot.Position
            local reloading  = self:__isLocalReloading()
            local usingKnife = self:__isTargetUsingKnifeOrChainsaw(__c3d4e5)

            -- ── priority 3: pick desync position ──
            local desyncCF
            if reloading then
                desyncCF = VOID_CFRAME
            elseif usingKnife then
                -- knife-offset: 15 studs above enemy head, same as knife/daggers
                desyncCF = CFrame.lookAt(headPos + Vector3.new(0, DESYNC_KNIFE_STUDS, 0), headPos)
            elseif DESYNC_MODE == 'void' then
                desyncCF = VOID_CFRAME
            else
                local offsets = {
                    [0]=Vector3.new( 2,1.5, 0), [1]=Vector3.new(0,1.5,-2),
                    [2]=Vector3.new(-2,1.5, 0), [3]=Vector3.new(0,1.5, 2),
                }
                local now2 = tick()
                if now2 - __desyncLastFlip >= DESYNC_FLIP_INTERVAL then
                    __desyncStep = (__desyncStep+1)%4; __desyncLastFlip = now2
                end
                desyncCF = CFrame.lookAt((enemyRoot.CFrame * CFrame.new(offsets[__desyncStep])).Position, headPos)
            end

            root.CFrame = desyncCF

            -- shoot only when not in a safe-hold state
            if not reloading and (usingKnife or DESYNC_MODE ~= 'void') then
                self:__autoShoot(__c3d4e5, char)
            end

            __y5z6a7:BindToRenderStep("__restore", 101, function()
                local rp = oc.Position
                root.CFrame = CFrame.lookAt(rp, rp+enemyLook)
                root.Velocity = ov; root.RotVelocity = or_
                __y5z6a7:UnbindFromRenderStep("__restore")
            end)
        end)
    end

    function __i1j2k3:__desync_stop()
        self.__desync = false
        self.__curr = nil
        __lastAvatarId = nil
        __lastWeapName = nil
        __clearViewport()
        if self.__conn2 then self.__conn2:Disconnect(); self.__conn2 = nil end
    end

    function __i1j2k3:Shutdown()
        self.__active = false
        if self.__conn1 then self.__conn1:Disconnect() end
        if self.__conn2 then self.__conn2:Disconnect() end
        if self.__statusConn then self.__statusConn:Disconnect() end
        if self.__oldfunc then __t6u7v8.StartShooting = self.__oldfunc end
        if __tripmineAddConn then __tripmineAddConn:Disconnect() end
        if __tripmineRemConn then __tripmineRemConn:Disconnect() end
        pcall(function() __y5z6a7:UnbindFromRenderStep("__restore") end)
        pcall(function() __gui:Destroy() end)
    end

    __i1j2k3:__init()
end
