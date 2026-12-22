# T12 Economy and progression

## Method
`tools/economy_sim.gd` plays the 150 clients in order at a fixed star rating, pays them with the real rules (`ClientRating.payout`, `ProgressionRules.xp_for`), puts 40% of each payment into shop furniture and saves the rest for vehicles bought in order: skateboard, hatchback, then engine and brake tiers. Run: `godot --headless --path . --script tools/economy_sim.gd -- <stars> <minutes per job> <furniture share>`. `tools/shop_sum.gd` totals the shop by the level each item opens at.
The simulation is a lower bound on the time, not a forecast: it costs tuning for the hatchback only (not the skateboard or bicycle), buys no land, and assumes the chosen star rating every time. Assumption: a job takes about 15 minutes (walk, talk, build, hand in). That is a guess, not measured; the hour figures scale with it.

## Findings before the change (4 stars)
- The hatchback ($5,000) came at job 9 (about 2.3 h) and every tuning tier by job 9, so there was nothing left to save for after the first evening.
- Shop furniture: using the real gate (`ClientMode.item_level`, the higher of an item's own level and its price-based level) the $1.3M of items open between level 2 and level 48, so the level spread is already good and money is the real limit (about $125k of items by level 7, $315k by level 10, $600k by level 17). My first reading, from price alone, was wrong, so the price-based gate is left as it was.
- Pay grows with the client budgets (up to $168k), so late jobs pay $20k or more with almost nothing to buy.

## Changes
- The hatchback stays at $5,000: Joseph's roadmap names that price for Car 1 (T5). I first raised it to $30,000 and put it back on the coordinator's note; a higher price is an open option for Joseph. Skateboard $250 to $400; paint $50 to $150; hatchback call fee $25 to $40.
- Engine tiers $500/$1,500/$4,000 to $4,000/$12,000/$40,000; brake tiers $300/$900/$2,400 to $3,000/$9,000/$25,000.
- Shop level gates are unchanged.
- Land: first plot $500 to $1,000, each further plot +$40 to +$150.

## Time to each vehicle (15 min per job, 40% on furniture)
| Rating | Skateboard | Hatchback | Engine 1 | Engine 3 | Brakes 3 (all tuned) |
|---|---|---|---|---|---|
| 3 stars | job 1 | job 8 (2.0 h) | job 12 | job 80 (20 h) | job 91 (23 h) |
| 4 stars | job 1 | job 6 (1.5 h) | job 9 | job 59 (15 h) | job 71 (18 h) |
| 5 stars | job 1 | job 4 (1.0 h) | job 6 | job 39 (10 h) | job 50 (12.5 h) |
At $5,000 the first car comes within the first two hours, as the roadmap intends; the long part of the curve is now the tuning. There is no motorbike or second car yet, so the bicycle (free) and the hatchback are the only vehicles.

## Not changed, and why
- Client pay and XP: the early game (first level-ups within the first few jobs) feels right, so I left them.
- Portfolio effect (`data/portfolio.tres`): it raises the newcomer's budget; not re-tuned without play data.
- Late game: by job 100 a 4-star player holds about $128k with nothing to buy. The fix is more things to buy, not lower pay. That is the rest of the T5 vehicle ladder (dirt bike, motorbike, brown muscle coupe, mid tier, supercars), which is not built yet, so T5 stays open in the roadmap.
- The 15 minute job length needs a real playthrough to confirm.
