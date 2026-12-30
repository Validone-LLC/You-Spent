-- You Spent: the missing half of the game's "You gained: ..." line.
--
-- Blizzard_MoneyReceipt notes your gold when a vendor or mailbox opens and
-- prints "You gained: ..." when it closes, but only if you came out ahead.
-- This prints what you spent, for those windows and the ones it ignores
-- (auction house, trades, trainers, flights...).

local ADDON = ...

local DEFAULTS = {
  each = false, -- also print every payment as it happens
  min = 0,      -- copper; totals below this aren't printed
}

-- The server's money update can arrive just after a window closes, so wait
-- this long before printing. Payments made with no window open are grouped
-- for the same time.
local SETTLE = 1 -- seconds

-- Windows worth naming: Enum.PlayerInteractionType key -> { value, label }.
-- The number is used only if the client's enum lacks the key.
local WINDOWS = {
  Merchant                 = { 5,  "Vendor" },
  TaxiNode                 = { 6,  "Flight Path" },
  Trainer                  = { 7,  "Trainer" },
  Banker                   = { 8,  "Bank" },
  GuildBanker              = { 10, "Guild Bank" },
  MailInfo                 = { 17, "Mailbox" },
  Auctioneer               = { 21, "Auction House" },
  StableMaster             = { 22, "Stable Master" },
  Transmogrifier           = { 24, "Transmogrifier" },
  ProfessionsCustomerOrder = { 60, "Crafting Orders" },
  CharacterBanker          = { 67, "Bank" },
  AccountBanker            = { 68, "Bank" },
}
local TRADE = "trade" -- trades have their own events, not an interaction type

local LABELS = { [TRADE] = "Trade" }
local types = Enum and Enum.PlayerInteractionType or {}
for key, w in pairs(WINDOWS) do LABELS[types[key] or w[1]] = w[2] end

local db = DEFAULTS
local debugging = false -- /ys debug; not saved
local lastMoney         -- gold at the last look
local open = {}         -- visits whose window is open, newest last
local settling          -- the visit whose window just closed, or loose payments

---------------------------------------------------------------------------
-- Output
---------------------------------------------------------------------------
local function Say(msg)
  local c = ChatTypeInfo and ChatTypeInfo.SYSTEM or { r = 1, g = 1, b = 0 }
  DEFAULT_CHAT_FRAME:AddMessage(msg, c.r, c.g, c.b, c.id)
end

local function Money(copper)
  local text = GetMoneyString and GetMoneyString(copper, true)
    or C_CurrencyInfo.GetCoinTextureString(copper)
  return "|cffffffff" .. text .. "|r"
end

local function Debug(fmt, ...)
  if debugging then
    Say(("|cff888888[You Spent %.2f] %s|r"):format(GetTime(), fmt:format(...)))
  end
end

local function Where(visit)
  return visit.label and (" (" .. visit.label .. ")") or ""
end

local function Report(visit)
  if visit.spent == 0 or visit.spent < db.min then return end
  -- With /ys each, a single payment has already been printed
  if db.each and visit.payments == 1 and visit.gained == 0 then return end
  local msg = "You spent: " .. Money(visit.spent) .. Where(visit)
  if visit.gained > 0 then
    local net = visit.gained - visit.spent
    msg = msg .. ", gained " .. Money(visit.gained)
      .. ", net " .. (net < 0 and "-" or "+") .. Money(math.abs(net))
  end
  Say(msg)
end

---------------------------------------------------------------------------
-- Tracking
---------------------------------------------------------------------------
local function NewVisit(kind)
  return { kind = kind, label = LABELS[kind], spent = 0, gained = 0, payments = 0 }
end

local function Finish(visit)
  if settling ~= visit then return end -- already printed
  settling = nil
  Report(visit)
end

local function Settle(visit)
  if settling then Finish(settling) end
  settling = visit
  C_Timer.After(SETTLE, function() Finish(visit) end)
end

-- Books any change in gold since the last look
local function Check()
  local money = GetMoney()
  local change = money - (lastMoney or money)
  lastMoney = money
  if change == 0 then return end

  local visit = open[#open] or settling
  if not visit then
    if change > 0 then return end -- loot and quest money: the game reports it
    visit = NewVisit()
    Settle(visit)
  end
  Debug("money %+d copper%s", change, Where(visit))

  if change > 0 then
    visit.gained = visit.gained + change
    return
  end
  visit.spent = visit.spent - change
  visit.payments = visit.payments + 1
  if db.each and -change >= db.min then
    Say("You paid: " .. Money(-change) .. Where(visit))
  end
end

local function FindOpen(kind)
  for i = 1, #open do
    if open[i].kind == kind then return i end
  end
end

local function Opened(kind)
  Debug("opened %s", tostring(LABELS[kind] or kind))
  if not LABELS[kind] or FindOpen(kind) then return end
  Check()
  -- Anything still settling belongs to the previous window
  if settling then Finish(settling) end
  open[#open + 1] = NewVisit(kind)
end

local function Closed(kind)
  Debug("closed %s", tostring(LABELS[kind] or kind))
  local i = FindOpen(kind) -- the game can send the close event twice
  if not i then return end
  Check()
  Settle(table.remove(open, i))
end

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------
-- "1g 50s", "20s", "75c" -> copper; "0" or "off" -> 0; nil if not understood
local function ParseMoney(text)
  text = text:lower():gsub("%s+", "")
  if text == "0" or text == "off" then return 0 end
  local total, units = 0, { g = 10000, s = 100, c = 1 }
  local rest = text:gsub("(%d+)([gsc])", function(n, unit)
    total = total + tonumber(n) * units[unit]
    return ""
  end)
  if text == "" or rest ~= "" then return nil end
  return total
end

local function OnOff(value) return value and "on" or "off" end

local function Slash(input)
  local cmd, arg = input:match("^%s*(%S*)%s*(.-)%s*$")
  cmd = cmd:lower()
  if cmd == "each" then
    db.each = not db.each
    Say("You Spent: printing every payment is " .. OnOff(db.each) .. ".")
  elseif cmd == "min" then
    local copper = ParseMoney(arg)
    if copper then
      db.min = copper
      Say(copper == 0 and "You Spent: reporting any amount."
        or "You Spent: ignoring anything under " .. Money(copper) .. ".")
    else
      Say("You Spent: give an amount like /ys min 1g50s, or /ys min off.")
    end
  elseif cmd == "debug" then
    debugging = not debugging
    Say("You Spent: debug lines are " .. OnOff(debugging) .. " until you reload.")
  else
    Say("You Spent commands:")
    Say("  /ys each - also print every payment as it happens (" .. OnOff(db.each) .. ")")
    Say("  /ys min 10s - ignore smaller amounts (" .. (db.min > 0 and Money(db.min) or "off") .. ")")
    Say("  /ys debug - log windows and gold changes (" .. OnOff(debugging) .. ")")
  end
end

SLASH_YOUSPENT1 = "/ys"
SLASH_YOUSPENT2 = "/youspent"
SlashCmdList.YOUSPENT = Slash

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local HANDLERS = {
  PLAYER_MONEY = Check,
  -- Fires at login and after loading screens; the first one sets the baseline
  PLAYER_ENTERING_WORLD = Check,
  PLAYER_INTERACTION_MANAGER_FRAME_SHOW = Opened,
  PLAYER_INTERACTION_MANAGER_FRAME_HIDE = Closed,
  TRADE_SHOW = function() Opened(TRADE) end,
  TRADE_CLOSED = function() Closed(TRADE) end,
}

local frame = CreateFrame("Frame")
HANDLERS.ADDON_LOADED = function(name)
  if name ~= ADDON then return end
  frame:UnregisterEvent("ADDON_LOADED")
  YouSpentDB = YouSpentDB or {}
  db = YouSpentDB
  for key, value in pairs(DEFAULTS) do
    if db[key] == nil then db[key] = value end
  end
end
for event in pairs(HANDLERS) do frame:RegisterEvent(event) end
frame:SetScript("OnEvent", function(_, event, ...) HANDLERS[event](...) end)
