# Changelog

## 1.0.0

First release, for WoW: Forever 1.60.1.

- Prints `You spent: ...` when you close a window with less gold than you came with, the counterpart of the game's own `You gained: ...` line.
- Covers vendors and repairs, the auction house, mail, trades, trainers, flight paths, banks, stable masters, transmogrifiers and crafting orders. Gold spent anywhere else is reported without a place name.
- If you also made money during the visit, the line shows what you gained and the net.
- `/ys each` also prints every payment as it happens, and `/ys min 10s` ignores smaller amounts.
