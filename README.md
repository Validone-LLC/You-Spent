# You Spent

WoW Forever tells you `You gained: 31s 51c` when you leave a vendor or mailbox with more gold than you came with. When you leave with less, it says nothing. You Spent adds the missing line:

    You spent: 21g 22s 10c (Auction House)

You get one total when you close the window, however many things you bought. If you also made money during the visit, it shows both sides:

    You spent: 8g (Vendor), gained 5g, net -3g

It covers vendors and repairs, the auction house, mail, trades, trainers, flight paths, banks, stable masters, transmogrifiers and crafting orders. Gold spent anywhere else is reported without a place name.

## Commands

| Command | What it does |
|---|---|
| `/ys` | Show the commands and current settings |
| `/ys each` | Also print every payment as it happens |
| `/ys min 10s` | Ignore smaller amounts (`/ys min off` to report everything) |
| `/ys debug` | Log windows and gold changes in chat until you reload |

`/youspent` works too.

## Good to know

- Auction deposits and bids count as spent when you pay them. If they come back by mail, that shows up as gold gained.
- Gold you mail, trade or put in a bank counts as spent, because it left your bags.

## Install

Install it with the CurseForge app, or by hand:

1. Download the zip and extract it into `World of Warcraft\_forever_\Interface\AddOns\`, so that the folder `AddOns\You Spent\` contains `You Spent.toc`. The folder has to be named `You Spent`.
2. Restart the game. A `/reload` doesn't pick up a newly added addon.

## Tests

From this folder, with Lua 5.1: `lua tests/run.lua`
