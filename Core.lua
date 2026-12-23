local addonName, Keeper = ...

local MAX_SLOTS = 20
local DEFAULT_ORDER = { "General", "LocalDefense", "Trade", "LookingForGroup" }
local zoneKeys = {
    ["general"] = "zone:1",
    ["trade"] = "zone:2",
    ["localdefense"] = "zone:22",
    ["local defense"] = "zone:22",
    ["worlddefense"] = "zone:23",
    ["world defense"] = "zone:23",
    ["lookingforgroup"] = "zone:26",
    ["looking for group"] = "zone:26",
    ["trade (services)"] = "zone:42",
}

local function trim(value)
    return value:match("^%s*(.-)%s*$")
end

local function readable(value)
    return not issecretvalue or not issecretvalue(value)
end

-- Only known server channels have their region suffix stripped. Preserve custom names.
local function baseName(name)
    local base = name:match("^(.-) %- .+$") or name:match("^(LookingForGroup) %d+$")
    if base and (zoneKeys[base:lower()] or base:lower() == "trade (local)") then
        return base
    end
    return name
end

local function keyForName(name)
    local lower = baseName(name):lower()
    return zoneKeys[lower] or ("name:" .. lower)
end

local function preference(name)
    return { name = baseName(name), key = keyForName(name) }
end

local function defaultOrder()
    local order = {}
    for _, name in ipairs(DEFAULT_ORDER) do
        order[#order + 1] = preference(name)
    end
    return order
end

local function findChannel(channels, entry)
    for _, channel in ipairs(channels) do
        if entry.key == channel.key or entry.key == channel.nameKey then
            return channel
        end
    end
end

Keeper.MAX_SLOTS = MAX_SLOTS
Keeper.FindChannel = findChannel

function Keeper:Initialize()
    if type(ChannelKeeperDB) ~= "table" then ChannelKeeperDB = {} end
    self.db = ChannelKeeperDB
    if type(self.db.auto) ~= "boolean" then self.db.auto = true end
    if type(self.db.order) ~= "table" then self.db.order = defaultOrder() end

    local order, seen = {}, {}
    for _, entry in ipairs(self.db.order) do
        if type(entry) == "table" and type(entry.name) == "string" and trim(entry.name) ~= "" then
            local key = type(entry.key) == "string" and entry.key or keyForName(entry.name)
            if not seen[key] and #order < MAX_SLOTS then
                seen[key] = true
                order[#order + 1] = { name = entry.name, key = key }
            end
        end
    end
    self.db.order = order

    -- Some addons call the swap API directly without generating a channel notice.
    if hooksecurefunc and C_ChatInfo and C_ChatInfo.SwapChatChannelsByChannelIndex then
        hooksecurefunc(C_ChatInfo, "SwapChatChannelsByChannelIndex", function()
            self:Schedule(0.35)
        end)
    end
    self:RegisterSettings()
end

function Keeper:ReadChannels()
    local channels, bySlot = {}, {}
    local data = { GetChannelList() }
    for i = 1, #data, 3 do
        local id, name, disabled = data[i], data[i + 1], data[i + 2]
        if readable(id) and readable(name) and type(id) == "number" and id > 0
            and type(name) == "string" and name ~= "" then
            local base = baseName(name)
            local key = keyForName(base)
            local instanceID = 0
            if C_ChatInfo and C_ChatInfo.GetChannelInfoFromIdentifier then
                local ok, info = pcall(C_ChatInfo.GetChannelInfoFromIdentifier, id)
                if not ok or not info then
                    ok, info = pcall(C_ChatInfo.GetChannelInfoFromIdentifier, name)
                end
                if ok and readable(info) and type(info) == "table" then
                    local zoneID = info.zoneChannelID
                    if readable(zoneID) and type(zoneID) == "number" and zoneID > 0 then
                        key = "zone:" .. zoneID
                    end
                    if readable(info.instanceID) and type(info.instanceID) == "number" then
                        instanceID = info.instanceID
                    end
                end
            end
            local channel = {
                id = id,
                name = name,
                label = base,
                key = key,
                nameKey = keyForName(base),
                identity = key .. ":" .. instanceID,
                disabled = readable(disabled) and disabled == true,
            }
            channels[#channels + 1] = channel
            bySlot[id] = channel
        end
    end
    table.sort(channels, function(a, b) return a.id < b.id end)
    return channels, bySlot
end

-- Assign exact channel numbers to preferred entries, reserving absent entries' slots.
-- The remaining joined channels follow in their existing relative order.
function Keeper:DesiredSlots(channels)
    local desired, used, remaining = {}, {}, {}
    if #self.db.order == 0 then
        for _, channel in ipairs(channels) do desired[channel.id] = channel end
        return desired
    end
    for slot, entry in ipairs(self.db.order) do
        local channel = findChannel(channels, entry)
        if channel and not used[channel.id] then
            desired[slot] = channel
            used[channel.id] = true
            -- Remember the server's stable identity once a named channel has been joined.
            entry.key = channel.key
        end
    end
    for _, channel in ipairs(channels) do
        if not used[channel.id] then remaining[#remaining + 1] = channel end
    end

    local nextChannel = 1
    for slot = #self.db.order + 1, MAX_SLOTS do
        if not remaining[nextChannel] then break end
        desired[slot] = remaining[nextChannel]
        nextChannel = nextChannel + 1
    end
    -- If there are more joined channels than unreserved slots, use otherwise empty slots.
    for slot = 1, #self.db.order do
        if not remaining[nextChannel] then break end
        if not desired[slot] then
            desired[slot] = remaining[nextChannel]
            nextChannel = nextChannel + 1
        end
    end
    return desired
end

local function signature(channels)
    local parts = {}
    for _, channel in ipairs(channels) do
        parts[#parts + 1] = channel.id .. "=" .. channel.identity .. (channel.disabled and "!" or "")
    end
    return table.concat(parts, ";")
end

local function sameChannel(a, b)
    return a and b and a.identity == b.identity
end

function Keeper:Apply(force)
    if not self.db or self.applying then return end
    local channels, bySlot = self:ReadChannels()
    if not force and (not self.db.auto or signature(channels) == self.lastAttempt) then
        self:Refresh()
        return
    end

    local swap = C_ChatInfo and C_ChatInfo.SwapChatChannelsByChannelIndex
    if not swap then
        self.applyError = "Channel swapping is unavailable on this client."
        self:Refresh()
        return
    end

    self.applying = true
    self.applyError = nil
    local desired = self:DesiredSlots(channels)

    -- Re-read after each native swap, so a failed swap or a changing channel list
    -- cannot cause later swaps to use outdated channel numbers.
    for slot = 1, MAX_SLOTS do
        local wanted = desired[slot]
        if wanted and not sameChannel(bySlot[slot], wanted) then
            local source
            for _, channel in ipairs(channels) do
                if sameChannel(channel, wanted) then source = channel.id; break end
            end
            if source then
                local ok = pcall(swap, source, slot)
                channels, bySlot = self:ReadChannels()
                if not ok or not sameChannel(bySlot[slot], wanted) then
                    self.applyError = "Some numbers could not be restored yet. Try Apply Now."
                end
            else
                self.applyError = "The channel list changed while restoring. Try Apply Now."
            end
        end
    end

    self.lastAttempt = signature(channels)
    self.applying = false
    self:Refresh()
end

function Keeper:Schedule(delay, force)
    if not self.db or self.applying then return end
    self.forcePending = self.forcePending or force
    if self.timerPending then return end
    self.timerPending = true
    C_Timer.After(delay or 0.35, function()
        self.timerPending = false
        local pendingForce = self.forcePending
        self.forcePending = nil
        self:Apply(pendingForce)
    end)
end

function Keeper:Refresh()
    if self.RefreshWindow then self:RefreshWindow() end
end

function Keeper:Changed()
    self.lastAttempt = nil
    self:Apply(true)
end

function Keeper:SetAuto(enabled)
    self.db.auto = enabled == true
    self.lastAttempt = nil
    if self.db.auto then self:Apply(true) else self:Refresh() end
end

function Keeper:Move(index, direction)
    local order = self.db.order
    local target = index + direction
    if not order[index] or not order[target] then return end
    order[index], order[target] = order[target], order[index]
    self:Changed()
end

function Keeper:Forget(index)
    if not self.db.order[index] then return end
    table.remove(self.db.order, index)
    self:Changed()
end

function Keeper:Pin(channel)
    for _, entry in ipairs(self.db.order) do
        if entry.key == channel.key or entry.key == channel.nameKey then return true end
    end
    if #self.db.order >= MAX_SLOTS then
        self.message = "All preferred slots are in use. Forget one to add another."
        self:Refresh()
        return false
    end
    self.db.order[#self.db.order + 1] = { name = channel.label, key = channel.key }
    self:Changed()
    return true
end

function Keeper:Join(entry, password)
    local channels = self:ReadChannels()
    if findChannel(channels, entry) then
        self.message = "Already joined."
        self:Refresh()
        return
    end

    local join = JoinPermanentChannel or JoinChannelByName
    local frameID = DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME:GetID() or 1
    local ok = join and pcall(join, entry.name, password or "", frameID)
    if not ok then
        self.message = "Could not join " .. entry.name .. "."
        self:Refresh()
        return
    end

    self.message = "Joining " .. entry.name .. "..."
    self:Refresh()
    self:Schedule(0.35, true)
    C_Timer.After(3, function()
        local current = self:ReadChannels()
        local channel = findChannel(current, entry)
        if self.message == "Joining " .. entry.name .. "..." then
            self.message = channel and ("Joined " .. entry.name .. ".")
                or ("Could not join " .. entry.name .. " yet. Check the game chat for details.")
        end
        -- Join completion is asynchronous; give the final channel list a further check.
        self:Schedule(0, self.db.auto)
        self:Refresh()
    end)
end

function Keeper:Add(name, password)
    name = trim(name or "")
    if name == "" or name:find("[|\r\n]", 1) then
        self.message = "Enter a valid channel name."
        self:Refresh()
        return false
    end

    local entry = preference(name)
    local channels = self:ReadChannels()
    local live = findChannel(channels, entry)
    if live then
        if not self:Pin(live) then return false end
        self.message = "Preferred slot saved for " .. live.label .. "."
        self:Refresh()
        return true
    end
    for _, saved in ipairs(self.db.order) do
        if saved.key == entry.key then
            self:Join(saved, password)
            return true
        end
    end
    if #self.db.order >= MAX_SLOTS then
        self.message = "All preferred slots are in use. Forget one to add another."
        self:Refresh()
        return false
    end
    self.db.order[#self.db.order + 1] = entry
    self.lastAttempt = nil
    self:Join(entry, password)
    return true
end

function Keeper:Leave(entry)
    local channels = self:ReadChannels()
    local channel = findChannel(channels, entry)
    if not channel then return end
    local ok
    if LeaveChannelByLocalID then
        ok = pcall(LeaveChannelByLocalID, channel.id)
    else
        ok = pcall(LeaveChannelByName, channel.name)
    end
    self.message = ok and ("Leaving " .. channel.label .. "...") or ("Could not leave " .. channel.label .. ".")
    self:Refresh()
    self:Schedule(0.35, self.db.auto)
    C_Timer.After(2, function()
        local remaining = self:ReadChannels()
        if self.message == "Leaving " .. channel.label .. "..." then
            self.message = findChannel(remaining, entry) and ("Still joined to " .. channel.label .. ".")
                or ("Left " .. channel.label .. ".")
        end
        self:Refresh()
    end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
events:RegisterEvent("CHANNEL_UI_UPDATE")
events:RegisterEvent("CHAT_MSG_CHANNEL_NOTICE")
events:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == addonName then Keeper:Initialize() end
    elseif event == "PLAYER_LOGIN" then
        Keeper:Schedule(1)
        C_Timer.After(5, function() Keeper:Schedule(0) end)
        C_Timer.After(10, function() Keeper:Schedule(0) end)
    elseif event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
        Keeper:Schedule(0.5)
        C_Timer.After(2, function() Keeper:Schedule(0) end)
    elseif event == "CHANNEL_UI_UPDATE" or arg1 == "YOU_JOINED" or arg1 == "YOU_LEFT" or arg1 == "YOU_CHANGED" then
        Keeper:Schedule(0.35)
    end
end)
