WoW: Forever tells you `You gained: 31s 51c` when you leave a vendor or mailbox with more gold than you came with. When you leave with less, it says nothing.

**You Spent adds the missing line:**

    You spent: 21g 22s 10c (Auction House)

You get one total when you close the window, however many things you bought. If you also made money during the visit, it shows both sides:

    You spent: 8g (Vendor), gained 5g, net -3g

There's nothing to set up. Install it and the line appears in your chat.

## What it covers

- Vendors and repairs
- The auction house
- Mail and trades
- Trainers and flight paths
- Banks
- Stable masters and transmogrifiers
- Crafting orders

Gold spent anywhere else is reported too, without a place name.

## Commands

| Command | What it does |
| --- | --- |
| `/ys` | Show the commands and current settings |
| `/ys each` | Also print every payment as it happens |
| `/ys min 10s` | Ignore smaller amounts (`/ys min off` to report everything) |
| `/ys debug` | Log windows and gold changes in chat until you reload |

`/youspent` works too.

## Good to know

- Auction deposits and bids count as spent when you pay them. If they come back by mail, that shows up as gold gained.
- Gold you mail, trade or put in a bank counts as spent, because it left your bags.

## Source and bug reports

The code is on [GitHub](https://github.com/Validone-LLC/You-Spent). Please report problems [there](https://github.com/Validone-LLC/You-Spent/issues). The output of `/ys debug` helps.
