# T10 Shops

## Goal
Money is spent by going places.

## Sub-items
- Four walk-in shops across the road from home: furniture, dealership, paint, tuning. Walk up to
  the counter and press E.
- Furniture shop: the old Shop, which leaves the main menu.
- Dealership: buy vehicles. Today the skateboard ($250); the bicycle is free. Cars and motorbikes
  are still to be modelled (T5, waiting on approval of each model).
- Paint shop: any colour, per vehicle, $50 a repaint.
- Tuning shop: three engine tiers and three brake tiers per vehicle. Numbers in `data/garage.tres`.
- Home garage (a post by the road in front of your land): store a vehicle, or have it brought there.

## Choices
- A walk needs a floor to start on, so on an empty lot the shops wait until a room is built.
- The skateboard now has to be bought before X works, as the roadmap's ladder says.
- Shop lots are kept clear of town buildings, trees and grass, and move with the town on jobs.

## Acceptance and tests
Test profile: walk into each shop; buy, paint, tune, store, bring; restart and it is all still so;
the tuned bicycle is faster and stops shorter.

## Results (2026-12-20)
In a test profile: walked into all four; bought the skateboard, repainted and tuned the bicycle,
stored and brought it from the garage, rode the board; all kept after a restart.
Measured: top speed 7.5 m/s stopping in 5.6 m as sold; engine tier 3 gives 10.5 m/s; brake tier 3
cuts its stop from 10.9 m to 6.0 m. Review fixes: the shop search box takes typing, the garage
cannot fetch the bicycle during a job, and a stored bicycle is not ridden after loading.
