local Keeper = {}
local widgets, methods = {}, {}
local function widget(name, parent, template)
    local frame = setmetatable({ name = name, parent = parent, template = template, shown = true, enabled = true, text = "" }, { __index = methods })
    widgets[#widgets + 1] = frame
    return frame
end

function methods:CreateTexture() return widget(nil, self) end
function methods:CreateFontString() return widget(nil, self) end
function methods:RegisterEvent(event) self.events = self.events or {}; self.events[event] = true end
function methods:SetScript(event, callback) self[event] = callback end
function methods:SetText(value) self.text = value end
function methods:GetText() return self.text end
function methods:GetName() return self.name end
function methods:GetID() return 1 end
function methods:SetShown(value) if value then self:Show() else self:Hide() end end
function methods:Show() self.shown = true; if self.OnShow then self:OnShow() end end
function methods:Hide() self.shown = false end
function methods:IsShown() return self.shown end
function methods:SetChecked(value) self.checked = value end
function methods:GetChecked() return self.checked end
function methods:SetCheckedTexture(path) self.checkedTexture = widget(nil, self); self.checkedTexture:SetTexture(path) end
function methods:GetCheckedTexture() return self.checkedTexture end
function methods:SetEnabled(value) self.enabled = value end
function methods:SetSize(w, h) self.width, self.height = w, h end
function methods:GetWidth() return self.width or 1600 end
function methods:GetHeight() return self.height or 900 end
function methods:GetEffectiveScale() return (self.scale or 1) * (self.parent and self.parent:GetEffectiveScale() or 1) end
function methods:SetSnapToPixelGrid(value) self.pixelSnap = value end
function methods:SetTexelSnappingBias(value) self.snapBias = value end
function methods:SetBackdropColor(...) self.backgroundColor = { ... } end
function methods:SetBackdropBorderColor(...) self.borderColor = { ... } end
function methods:SetColorTexture(...) self.textureColor = { ... } end
function methods:SetTexture(path) self.texture = path end
function methods:SetTextColor(...) self.textColor = { ... } end
function methods:SetFont(path, size) self.font, self.fontSize = path, size end
function methods:SetPoint(...) self.point = { ... } end
function methods:SetGradient(...) self.gradient = { ... } end
function methods:Enable() self.enabled = true end
function methods:Disable() self.enabled = false end
function methods:SetVerticalScroll(value) self.scroll = value end
function methods:GetVerticalScroll() return self.scroll or 0 end
function methods:GetVerticalScrollRange() return 200 end
for _, name in ipairs({ "SetWidth", "SetHeight", "SetJustifyH", "SetAllPoints", "SetVertexColor", "SetTexCoord", "SetScale",
    "SetWordWrap", "SetAlpha", "ClearAllPoints", "SetAutoFocus", "SetMaxLetters", "SetPassword", "SetBackdrop", "SetFontObject",
    "ClearFocus", "SetFrameStrata", "SetClampedToScreen", "SetMovable", "EnableMouse", "RegisterForDrag", "StartMoving",
    "StopMovingOrSizing", "SetScrollChild", "UpdateScrollChildRect" }) do
    methods[name] = function() end
end
function CreateFrame(_, name, parent, template)
    local frame = widget(name, parent, template)
    if template == "BasicFrameTemplateWithInset" then frame.TitleText = widget() end
    return frame
end
function CreateColor(r, g, b, a) return { r, g, b, a } end
UIParent, DEFAULT_CHAT_FRAME = widget("UIParent"), widget("ChatFrame1")
function methods:SetWidth(value) self.width = value end
function methods:SetHeight(value) self.height = value end
function methods:SetScale(value) self.scale = value end
local pixelFactor = .8
PixelUtil = { GetPixelToUIUnitFactor = function() return pixelFactor end }
local function assertOutline(frame, pixels)
    local expected = pixels * pixelFactor / frame:GetEffectiveScale()
    for _, side in ipairs({ "left", "right", "top", "bottom" }) do
        local line = assert(frame.outline[side])
        local size = (side == "left" or side == "right") and line:GetWidth() or line:GetHeight()
        assert(math.abs(size - expected) < .00001 and line.pixelSnap and line.snapBias == 0, "uneven " .. side .. " border")
        assert(line.textureColor[4] == 1)
    end
    assert(frame.borderColor[4] == 0)
end
UISpecialFrames, SlashCmdList = {}, {}
SettingsPanel = widget("SettingsPanel")
function HideUIPanel(panel) panel:Hide() end
local settingsCategories = {}
Settings = {
    RegisterCanvasLayoutCategory = function(panel, name) return { panel = panel, name = name } end,
    RegisterAddOnCategory = function(category) settingsCategories[#settingsCategories + 1] = category end,
}

local slots, timers, swaps = {}, {}, 0
local joinCount, leaveCount, reject = 0, 0, false
local function channel(name, zoneID, disabled)
    return { name = name, zoneID = zoneID or 0, disabled = disabled == true }
end
local function setSlot(number, name, zoneID, disabled)
    slots[number] = channel(name, zoneID, disabled)
end
local function expect(number, name)
    assert(slots[number] and slots[number].name == name, "Wrong channel in /" .. number .. ": expected " .. name)
end
local function runTimers()
    local count = 0
    while #timers > 0 do
        count = count + 1
        assert(count < 80, "Timer loop")
        table.remove(timers, 1)()
    end
end
C_Timer = { After = function(_, callback) timers[#timers + 1] = callback end }
function GetChannelList()
    local data = {}
    for i = 1, 20 do
        if slots[i] then
            data[#data + 1] = i
            data[#data + 1] = slots[i].name
            data[#data + 1] = slots[i].disabled
        end
    end
    return unpack(data)
end
C_ChatInfo = {
    GetChannelInfoFromIdentifier = function(id)
        if slots[id] then return { zoneChannelID = slots[id].zoneID, instanceID = 0 } end
    end,
    SwapChatChannelsByChannelIndex = function(a, b)
        swaps = swaps + 1
        if reject then return end
        slots[a], slots[b] = slots[b], slots[a]
    end,
}
function hooksecurefunc(target, key, callback)
    local original = target[key]
    target[key] = function(...)
        original(...)
        callback(...)
    end
end
function JoinPermanentChannel(name, password, frameID)
    joinCount = joinCount + 1
    assert(frameID == 1)
    for i = 1, 20 do
        if not slots[i] then setSlot(i, name); break end
    end
end
function LeaveChannelByLocalID(id)
    leaveCount = leaveCount + 1
    slots[id] = nil
end
local function event(eventName, arg1)
    for _, frame in ipairs(widgets) do
        if frame.events and frame.events[eventName] then frame:OnEvent(eventName, arg1) end
    end
end

assert(loadfile("Core.lua"))("ChannelKeeper", Keeper)
assert(loadfile("UI.lua"))("ChannelKeeper", Keeper)
event("ADDON_LOADED", "ChannelKeeper")
assert(Keeper.db.auto and #Keeper.db.order == 4)

-- A newly installed addon's channel occupies /1. Login restores all four preferences.
setSlot(1, "AddonBus")
setSlot(2, "Trade - Orgrimmar", 2)
setSlot(3, "LookingForGroup 5", 26)
setSlot(4, "General - Orgrimmar", 1)
setSlot(5, "LocalDefense - Orgrimmar", 22)
event("PLAYER_LOGIN")
runTimers()
expect(1, "General - Orgrimmar")
expect(2, "LocalDefense - Orgrimmar")
expect(3, "Trade - Orgrimmar")
expect(4, "LookingForGroup 5")
expect(5, "AddonBus")
assert(joinCount == 0 and leaveCount == 0)

-- A zone change removes Trade; its slot remains reserved and LFG stays /4.
slots[3] = nil
setSlot(1, "General - Durotar", 1)
setSlot(2, "LocalDefense - Durotar", 22)
slots[3], slots[5] = slots[5], nil
event("ZONE_CHANGED_NEW_AREA")
runTimers()
assert(not slots[3])
expect(4, "LookingForGroup 5")
expect(5, "AddonBus")
setSlot(7, "Trade - Orgrimmar", 2, true)
event("CHANNEL_UI_UPDATE")
runTimers()
expect(3, "Trade - Orgrimmar")
assert(slots[3].disabled)

-- Direct API calls from other addons are detected via the native swap hook.
C_ChatInfo.SwapChatChannelsByChannelIndex(1, 5)
runTimers()
expect(1, "General - Durotar")
expect(5, "AddonBus")

-- Pausing restoration leaves external changes in place, and manual Apply works.
Keeper:SetAuto(false)
C_ChatInfo.SwapChatChannelsByChannelIndex(1, 5)
runTimers()
expect(1, "AddonBus")
Keeper:Apply(true)
expect(1, "General - Durotar")
Keeper:SetAuto(true)

-- Channel order edits apply immediately and preserve the preference across reload.
Keeper:Move(3, -1)
expect(2, "Trade - Orgrimmar")
expect(3, "LocalDefense - Durotar")
assert(ChannelKeeperDB.order[2].key == "zone:2")

-- Failed swaps never leave or rejoin channels or spin endlessly.
reject = true
Keeper:Move(2, 1)
assert(Keeper.applyError)
local lastSwaps = swaps
event("CHANNEL_UI_UPDATE")
runTimers()
assert(swaps == lastSwaps)
reject = false
Keeper:Apply(true)
expect(2, "LocalDefense - Durotar")
expect(3, "Trade - Orgrimmar")
assert(not Keeper.applyError)

-- Join and leave are explicit and passwords never enter saved settings.
assert(Keeper:Add("GuildFriends", "secret"))
runTimers()
expect(5, "GuildFriends")
expect(6, "AddonBus")
assert(joinCount == 1 and #Keeper.db.order == 5)
assert(Keeper.db.order[5].password == nil)
Keeper:Leave(Keeper.db.order[5])
runTimers()
assert(not slots[5] and leaveCount == 1 and #Keeper.db.order == 5)
expect(6, "AddonBus")
Keeper:Forget(5)
expect(5, "AddonBus")
assert(#Keeper.db.order == 4)

-- Native UI entry point and controls use the live channel list.
SlashCmdList.CHANNELKEEPER("")
assert(Keeper.window:IsShown())
assert(Keeper.window.rows[1].target:GetText() == "/1")
assert(Keeper.window.rows[1].current:GetText() == "/1")
assert(Keeper.window.rows[1].name:GetText() == "General")
assert(Keeper.window.rows[5].pin:IsShown())
Keeper.window.rows[5].pin:OnClick()
assert(Keeper.db.order[5].name == "AddonBus")
assert(Keeper.window.rows[5].forget:IsShown())
Keeper.window.rows[5].forget:OnClick()
assert(#Keeper.db.order == 4 and slots[5].name == "AddonBus")
SlashCmdList.CHANNELKEEPER("")
assert(not Keeper.window:IsShown())

-- The Options > AddOns shortcut opens the same manager and dismisses Settings.
assert(#settingsCategories == 1 and settingsCategories[1].name == "Robn's Channel Keeper")
Keeper:RegisterSettings()
assert(#settingsCategories == 1)
local openButton
for _, control in ipairs(widgets) do
    if control.label and control.label:GetText() == "Open Channel Keeper" then openButton = control; break end
end
assert(openButton)
openButton:OnClick()
assert(Keeper.window:IsShown() and not SettingsPanel:IsShown())
openButton:OnClick()
assert(Keeper.window:IsShown())

-- Suite branding, matching palette and the shared icon used in WoW's addon compartment.
assert(Keeper.window.backgroundColor[1] == .105 and Keeper.window.backgroundColor[2] == .085)
assertOutline(Keeper.window, 2)
assert(Keeper.window.outline.left.textureColor[1] == .94)
local header, logo, title
for _, control in ipairs(widgets) do
    if control.parent == Keeper.window and control.skinKind == "header" then header = control end
    if control.parent == header and control.texture == "Interface\\AddOns\\ChannelKeeper\\Media\\Logo" then logo = control end
    if control.parent == header and control:GetText() == "Robn's Channel Keeper" then title = control end
end
assert(header and header.width == 680 and header.height == 61)
assertOutline(header, 1)
assert(logo and logo.width == 57 and logo.height == 57 and title and title.fontSize == 25)
assertOutline(Keeper.window.rows[1].up, 1)
pixelFactor = .55
event("DISPLAY_SIZE_CHANGED")
assertOutline(Keeper.window, 2)
assertOutline(header, 1)
pixelFactor = .8
event("UI_SCALE_CHANGED")
ChannelKeeper_Toggle()
assert(not Keeper.window:IsShown())
ChannelKeeper_Toggle()
assert(Keeper.window:IsShown())
local toc = assert(io.open("ChannelKeeper.toc", "r"))
local metadata = toc:read("*a"); toc:close()
assert(metadata:find("## Title: Robn's Channel Keeper", 1, true))
assert(metadata:find("## IconTexture: Interface\\AddOns\\ChannelKeeper\\Media\\Logo", 1, true))
assert(metadata:find("## AddonCompartmentFunc: ChannelKeeper_Toggle", 1, true))
local image = assert(io.open("Media/Logo.tga", "rb"))
local imageHeader = image:read(18); image:close()
assert(imageHeader:byte(13) == 128 and imageHeader:byte(15) == 128 and imageHeader:byte(17) == 32)

-- Custom channels with a similar name remain distinct from built-in channels.
setSlot(6, "Trade (Local) - Orgrimmar", 99)
setSlot(7, "LFG")
local list = Keeper:ReadChannels()
assert(Keeper.FindChannel(list, { key = "zone:2" }).name == "Trade - Orgrimmar")
assert(Keeper.FindChannel(list, { key = "zone:26" }).name == "LookingForGroup 5")
assert(Keeper.FindChannel(list, { key = "name:trade (local)" }).name == "Trade (Local) - Orgrimmar")
assert(Keeper.FindChannel(list, { key = "name:lfg" }).name == "LFG")

print("ChannelKeeper smoke tests passed")
