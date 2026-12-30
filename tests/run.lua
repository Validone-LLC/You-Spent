-- Offline tests: loads the addon against a small fake of the WoW API.
-- Run from the addon folder: lua tests/run.lua

local now, money, timers, lines, onEvent, registered

function CreateFrame()
  return {
    RegisterEvent = function(_, e) registered[e] = true end,
    UnregisterEvent = function(_, e) registered[e] = nil end,
    SetScript = function(_, _, fn) onEvent = fn end,
  }
end
function GetMoney() return money end
function GetTime() return now end
function GetMoneyString(n)
  local out = {}
  local g, s, c = math.floor(n / 10000), math.floor(n / 100) % 100, n % 100
  if g > 0 then out[#out + 1] = g .. "g" end
  if s > 0 then out[#out + 1] = s .. "s" end
  if c > 0 then out[#out + 1] = c .. "c" end
  return table.concat(out, " ")
end
C_Timer = { After = function(d, fn) timers[#timers + 1] = { now + d, fn } end }
Enum = { PlayerInteractionType = { Merchant = 5, MailInfo = 17, Auctioneer = 21, Trainer = 7, Gossip = 3 } }
ChatTypeInfo = { SYSTEM = { r = 1, g = 1, b = 0, id = 1 } }
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m)
  lines[#lines + 1] = (m:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end }

local MERCHANT, MAIL, AH, GOSSIP = 5, 17, 21, 3

local function Fire(event, ...) if registered[event] then onEvent(nil, event, ...) end end
local function Open(kind) Fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", kind) end
local function Close(kind) Fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", kind) end
local function Pay(copper) money = money - copper; Fire("PLAYER_MONEY") end
local function Wait(seconds)
  now = now + seconds
  local due = {}
  for i = #timers, 1, -1 do
    if timers[i][1] <= now then table.insert(due, 1, table.remove(timers, i)) end
  end
  for _, t in ipairs(due) do t[2]() end
end

local function Load(saved)
  now, money, timers, lines, registered = 0, 1000000, {}, {}, {}
  SlashCmdList = {}
  YouSpentDB = saved
  assert(loadfile("YouSpent.lua"))("You Spent", {})
  Fire("ADDON_LOADED", "Other")
  Fire("ADDON_LOADED", "You Spent")
  Fire("PLAYER_ENTERING_WORLD")
end

local passed, failed = 0, 0
local function Test(name, saved, fn, expected)
  Load(saved)
  local ok, err = pcall(fn)
  local got = table.concat(lines, "\n")
  if ok and got == table.concat(expected, "\n") then
    passed = passed + 1
  else
    failed = failed + 1
    print("FAIL " .. name .. "\n  got: " .. (ok and got or tostring(err)))
  end
end

Test("ten auction buys give one total", nil, function()
  Open(AH)
  for _ = 1, 10 do Pay(21221) end
  assert(#lines == 0, "printed before the window closed")
  Close(AH); Wait(1)
end, { "You spent: 21g 22s 10c (Auction House)" })

Test("nothing spent, nothing printed", nil, function()
  Open(MERCHANT); Pay(-500); Close(MERCHANT); Wait(1)
end, {})

Test("sales and repairs show both sides", nil, function()
  Open(MERCHANT); Pay(-50000); Pay(80000); Close(MERCHANT); Wait(1)
end, { "You spent: 8g (Vendor), gained 5g, net -3g" })

Test("net gain", nil, function()
  Open(MERCHANT); Pay(-50000); Pay(30000); Close(MERCHANT); Wait(1)
end, { "You spent: 3g (Vendor), gained 5g, net +2g" })

Test("money arriving after the close still counts", nil, function()
  Open(AH); Pay(100); Close(AH); Wait(0.5); Pay(200); Wait(0.5)
end, { "You spent: 3s (Auction House)" })

Test("duplicate open and close events", nil, function()
  Open(AH); Pay(100); Open(AH); Pay(100); Close(AH); Close(AH); Wait(1); Close(AH); Wait(1)
end, { "You spent: 2s (Auction House)" })

Test("vendor straight to mailbox", nil, function()
  Open(MERCHANT); Pay(100); Close(MERCHANT); Open(MAIL); Pay(30); Close(MAIL); Wait(1)
end, { "You spent: 1s (Vendor)", "You spent: 30c (Mailbox)" })

Test("reopening the same window starts a new total", nil, function()
  Open(AH); Pay(100); Close(AH); Open(AH); Pay(200); Wait(1); Close(AH); Wait(1)
end, { "You spent: 1s (Auction House)", "You spent: 2s (Auction House)" })

Test("trade with a vendor open", nil, function()
  Open(MERCHANT); Pay(100); Fire("TRADE_SHOW"); Pay(500); Fire("TRADE_CLOSED")
  Wait(1); Pay(100); Close(MERCHANT); Wait(1)
end, { "You spent: 5s (Trade)", "You spent: 2s (Vendor)" })

Test("trade gold taken after the trade closes", nil, function()
  Fire("TRADE_SHOW"); Fire("TRADE_CLOSED"); Pay(500); Wait(1)
end, { "You spent: 5s (Trade)" })

Test("no window, or one we don't name", nil, function()
  Pay(100); Pay(100); Wait(1)
  Open(GOSSIP); Pay(300); Close(GOSSIP); Wait(1)
end, { "You spent: 2s", "You spent: 3s" })

Test("loot money is ignored", nil, function() Pay(-100); Wait(1) end, {})

Test("each payment, then the total", { each = true }, function()
  Open(AH); Pay(100); Pay(200); Close(AH); Wait(1)
end, { "You paid: 1s (Auction House)", "You paid: 2s (Auction House)", "You spent: 3s (Auction House)" })

Test("each: one payment isn't repeated", { each = true }, function()
  Open(AH); Pay(100); Close(AH); Wait(1)
end, { "You paid: 1s (Auction House)" })

Test("each + min: one small payment stays quiet", { each = true, min = 1000 }, function()
  Open(AH); Pay(100); Close(AH); Wait(1)
end, {})

Test("minimum applies to the total", { min = 1000 }, function()
  Open(AH); Pay(600); Close(AH); Wait(1)
  Open(AH); Pay(600); Pay(600); Close(AH); Wait(1)
end, { "You spent: 12s (Auction House)" })

Test("/ys min", nil, function()
  SlashCmdList.YOUSPENT("min 1g 50s"); assert(YouSpentDB.min == 15000)
  SlashCmdList.YOUSPENT("min nope"); assert(YouSpentDB.min == 15000)
  SlashCmdList.YOUSPENT("min off"); assert(YouSpentDB.min == 0)
end, { "You Spent: ignoring anything under 1g 50s.",
  "You Spent: give an amount like /ys min 1g50s, or /ys min off.",
  "You Spent: reporting any amount." })

Test("/ys each is saved; debug and help run", nil, function()
  SlashCmdList.YOUSPENT("EACH"); assert(YouSpentDB.each == true)
  SlashCmdList.YOUSPENT("debug"); Open(GOSSIP); Open(AH); Pay(100); Close(AH)
  SlashCmdList.YOUSPENT("")
  assert(#lines > 6); lines = {}
end, {})

print(("%d passed, %d failed"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
