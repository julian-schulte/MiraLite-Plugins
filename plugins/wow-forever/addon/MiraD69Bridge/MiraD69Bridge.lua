-- MiraD69Bridge: 100% ToS-safe telemetry bridge for mirad69 (Mirabox D69SE)
-- 1) Writes SavedVariables on /reload & logout.
-- 2) Draws a gamma- and UI-scale-proof 36-block (2x2 unit) live pixel strip at top-left (0,0):
--    - Block 0: Sync Green   RGB(0, 255, 0)
--    - Block 1: Sync Magenta RGB(255, 0, 255)
--    - Blocks 2..33: 32 data blocks x 3 bits (R, G, B each 0x00 or 0xFF) = 96 bits total
--      bits  0..35 : moneyCopper (36-bit little-endian, up to ~6.8M gold)
--      bits 36..43 : bagFree (8-bit)
--      bits 44..51 : bagTotal (8-bit)
--      bits 52..58 : durabilityPct (7-bit, 0..100)
--      bits 59..65 : level (7-bit, 0..127)
--      bits 66..75 : itemLevel (10-bit, 0..1023)
--      bit  76     : hasMail
--      bit  77     : inCombat
--      bits 78..79 : reserved (0, 0)
--      bits 80..95 : CRC-16-CCITT (poly 0x1021, init 0xFFFF, MSB-first per byte)
--                    over payload bytes 0..9 (bits 0..79 packed LSB-first per byte)
--    - Block 34: End-Sync Cyan   RGB(0, 255, 255)
--    - Block 35: End-Sync Yellow RGB(255, 255, 0)

local BLOCK_SIZE = 2
local DATA_BLOCKS = 32
local TOTAL_BLOCKS = 2 + DATA_BLOCKS + 2

MiraD69DB = MiraD69DB or {}

local sessionStartCopper = nil
local inCombat = false

local function GetBagSlotInfo()
    local free, total = 0, 0
    local numBags = (NUM_BAG_SLOTS or 4)
    for bag = 0, numBags do
        local numSlots = 0
        local bagFree = 0
        if C_Container and C_Container.GetContainerNumSlots then
            numSlots = C_Container.GetContainerNumSlots(bag) or 0
            bagFree = C_Container.GetContainerNumFreeSlots(bag) or 0
        elseif GetContainerNumSlots then
            numSlots = GetContainerNumSlots(bag) or 0
            bagFree = GetContainerNumFreeSlots(bag) or 0
        end
        total = total + numSlots
        free = free + bagFree
    end
    return free, total
end

local function GetDurabilityPct()
    local curTotal, maxTotal = 0, 0
    for slot = 1, 19 do
        local cur, max = GetInventoryItemDurability(slot)
        if cur and max and max > 0 then
            curTotal = curTotal + cur
            maxTotal = maxTotal + max
        end
    end
    if maxTotal == 0 then
        return 100
    end
    return math.floor((curTotal / maxTotal) * 100 + 0.5)
end

local function GetAvgItemLevelSafe()
    if GetAverageItemLevel then
        local avg, equipped = GetAverageItemLevel()
        return math.floor((equipped or avg or 0) + 0.5)
    end
    return 0
end

local strip = CreateFrame("Frame", "MiraD69PixelStrip", UIParent)
if strip.SetIgnoreParentScale then
    strip:SetIgnoreParentScale(true)
end
strip:SetSize(BLOCK_SIZE * TOTAL_BLOCKS, BLOCK_SIZE)
strip:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
strip:SetFrameStrata("TOOLTIP")
strip:SetFrameLevel(9999)
strip:EnableMouse(false)

local blocks = {}
for i = 0, TOTAL_BLOCKS - 1 do
    local tex = strip:CreateTexture(nil, "OVERLAY")
    tex:SetSize(BLOCK_SIZE, BLOCK_SIZE)
    tex:SetPoint("TOPLEFT", strip, "TOPLEFT", i * BLOCK_SIZE, 0)
    tex:SetColorTexture(0, 0, 0, 1)
    blocks[i] = tex
end

local function pushBits(bits, value, count)
    local v = math.max(0, math.floor(value or 0))
    for i = 0, count - 1 do
        local b = v % 2
        bits[#bits + 1] = b
        v = math.floor(v / 2)
    end
end

local function crc16_ccitt(bytes)
    local crc = 65535 -- 0xFFFF
    for _, b in ipairs(bytes) do
        for bitIdx = 7, 0, -1 do
            local dataBit = math.floor(b / (2 ^ bitIdx)) % 2
            local msb = math.floor(crc / 32768) % 2
            crc = (crc * 2) % 65536
            if msb ~= dataBit then
                -- XOR with 0x1021 (4096 + 32 + 1) using pure Lua 5.1 arithmetic
                if (math.floor(crc / 4096) % 2) == 1 then crc = crc - 4096 else crc = crc + 4096 end
                if (math.floor(crc / 32) % 2) == 1 then crc = crc - 32 else crc = crc + 32 end
                if (crc % 2) == 1 then crc = crc - 1 else crc = crc + 1 end
            end
        end
    end
    return crc
end

local function UpdatePixelStrip(money, bagFree, bagTotal, durability, level, itemLevel, hasMail, combat)
    if MiraD69DB.pixelEnabled == false then
        strip:Hide()
        return
    end
    strip:Show()

    if money < 0 then money = 0 end
    if money > 68719476735 then money = 68719476735 end -- 36-bit max

    local bits = {}
    pushBits(bits, money, 36)                    --  0..35
    pushBits(bits, math.min(255, bagFree), 8)    -- 36..43
    pushBits(bits, math.min(255, bagTotal), 8)   -- 44..51
    pushBits(bits, math.min(100, durability), 7) -- 52..58
    pushBits(bits, math.min(127, level), 7)      -- 59..65
    pushBits(bits, math.min(1023, itemLevel), 10)-- 66..75
    bits[#bits + 1] = hasMail and 1 or 0         -- 76
    bits[#bits + 1] = combat and 1 or 0          -- 77
    bits[#bits + 1] = 0                          -- 78 (reserved)
    bits[#bits + 1] = 0                          -- 79 (reserved)

    -- Pack bits 0..79 (1-based: 1..80) into 10 bytes (LSB-first per byte)
    local payloadBytes = {}
    for byteIdx = 0, 9 do
        local val = 0
        for bitIdx = 0, 7 do
            if bits[byteIdx * 8 + bitIdx + 1] == 1 then
                val = val + (2 ^ bitIdx)
            end
        end
        payloadBytes[#payloadBytes + 1] = val
    end

    local crc = crc16_ccitt(payloadBytes)
    pushBits(bits, crc, 16)                      -- 80..95

    -- Sync blocks: pure Green, pure Magenta
    blocks[0]:SetColorTexture(0, 1, 0, 1)
    blocks[1]:SetColorTexture(1, 0, 1, 1)

    -- Data blocks: 3 bits per block (R, G, B each strictly 0 or 1)
    for b = 0, DATA_BLOCKS - 1 do
        local base = b * 3 + 1
        local r = bits[base] or 0
        local g = bits[base + 1] or 0
        local bl = bits[base + 2] or 0
        blocks[2 + b]:SetColorTexture(r, g, bl, 1)
    end

    -- End-Sync blocks: pure Cyan (34) + pure Yellow (35) for exact fractional edge calibration
    blocks[2 + DATA_BLOCKS]:SetColorTexture(0, 1, 1, 1)
    blocks[2 + DATA_BLOCKS + 1]:SetColorTexture(1, 1, 0, 1)
end

local function RefreshAll()
    local money = GetMoney() or 0
    local bagFree, bagTotal = GetBagSlotInfo()
    local durability = GetDurabilityPct()
    local level = UnitLevel("player") or 0
    local itemLevel = GetAvgItemLevelSafe()
    local _, classFile = UnitClass("player")
    local hasMail = (HasNewMail and HasNewMail()) and true or false

    if (bagTotal > 0 or money > 0) and not sessionStartCopper then
        sessionStartCopper = money
    end

    MiraD69DB.charName = UnitName("player") or ""
    MiraD69DB.realm = GetRealmName() or ""
    MiraD69DB.className = classFile or ""
    MiraD69DB.level = level
    MiraD69DB.zone = GetRealZoneText() or GetZoneText() or ""
    MiraD69DB.subZone = GetSubZoneText() or ""
    if bagTotal > 0 then
        MiraD69DB.moneyCopper = money
        MiraD69DB.bagFree = bagFree
        MiraD69DB.bagTotal = bagTotal
    end
    if sessionStartCopper then
        MiraD69DB.sessionStartCopper = sessionStartCopper
    end
    MiraD69DB.durabilityPct = durability
    MiraD69DB.itemLevel = itemLevel
    MiraD69DB.hasMail = hasMail
    MiraD69DB.inCombat = inCombat
    MiraD69DB.updatedAt = time and time() or 0
    if MiraD69DB.pixelEnabled == nil then
        MiraD69DB.pixelEnabled = true
    end

    if bagTotal > 0 then
        UpdatePixelStrip(money, bagFree, bagTotal, durability, level, itemLevel, hasMail, inCombat)
    end
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("PLAYER_MONEY")
f:RegisterEvent("BAG_UPDATE_DELAYED")
f:RegisterEvent("UPDATE_INVENTORY_DURABILITY")
f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
f:RegisterEvent("ZONE_CHANGED_NEW_AREA")
f:RegisterEvent("ZONE_CHANGED")
f:RegisterEvent("UPDATE_PENDING_MAIL")
f:RegisterEvent("PLAYER_LEVEL_UP")
f:RegisterEvent("PLAYER_REGEN_DISABLED")
f:RegisterEvent("PLAYER_REGEN_ENABLED")

f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        inCombat = true
    elseif event == "PLAYER_REGEN_ENABLED" then
        inCombat = false
    end
    RefreshAll()
end)

local elapsedAcc = 0
f:SetScript("OnUpdate", function(_, elapsed)
    elapsedAcc = elapsedAcc + elapsed
    if elapsedAcc >= 1.5 then
        elapsedAcc = 0
        RefreshAll()
    end
end)

SLASH_MIRAD691 = "/mirad69"
SlashCmdList["MIRAD69"] = function(msg)
    msg = string.lower(msg or "")
    if msg == "pixel off" then
        MiraD69DB.pixelEnabled = false
        strip:Hide()
        print("|cff60a5faMiraD69Bridge:|r Pixel-Bridge AUS (nur SavedVariables).")
    elseif msg == "pixel on" then
        MiraD69DB.pixelEnabled = true
        RefreshAll()
        print("|cff60a5faMiraD69Bridge:|r Pixel-Bridge EIN (1-Bit/Kanal Sync-Streifen oben links).")
    elseif msg == "reset" then
        sessionStartCopper = GetMoney() or 0
        RefreshAll()
        print("|cff60a5faMiraD69Bridge:|r Session-Gold zurückgesetzt.")
    else
        RefreshAll()
        print(string.format(
            "|cff60a5faMiraD69Bridge:|r %s (Lvl %d) | Gold: %dg | Taschen: %d/%d frei | Haltb.: %d%% | Pixel: %s",
            MiraD69DB.charName or "?",
            MiraD69DB.level or 0,
            math.floor((MiraD69DB.moneyCopper or 0) / 10000),
            MiraD69DB.bagFree or 0,
            MiraD69DB.bagTotal or 0,
            MiraD69DB.durabilityPct or 100,
            (MiraD69DB.pixelEnabled == false) and "AUS" or "EIN"
        ))
        print("|cff94a3b8Befehle:|r /mirad69 pixel on | pixel off | reset")
    end
end
