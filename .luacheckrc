-- luacheck config for You Spent (WoW runs Lua 5.1)
std = "lua51"
max_line_length = false
codes = true

globals = { "YouSpentDB", "SLASH_YOUSPENT1", "SLASH_YOUSPENT2", "SlashCmdList" }
read_globals = {
  "C_CurrencyInfo", "C_Timer", "ChatTypeInfo", "CreateFrame", "DEFAULT_CHAT_FRAME",
  "Enum", "GetMoney", "GetMoneyString", "GetTime",
}

-- The tests define fake WoW globals
files["tests/"] = { ignore = { "1.." } }
