# T9 Portfolio, replays and menu

## Goal
Show off finished work, and have it change the deals at the door.

## Sub-items
- Main menu, Replays: every kept client build film; watch, favourite (listed first), delete
  (asks twice). Takes the place of the list on the Career page.
- Main menu, Portfolio: pick up to 3 finished client houses; shows each one's score, the total and
  what it does.
- The score changes what clients offer and accept. Numbers in `data/portfolio.tres`.

## Formula
- One work: `14 x stars + 30 x min(1, build cost / $30,000)`, at most 100.
- Portfolio score: the three works added and divided by 3 (an empty place counts 0).
- With s = score / 100:
  - Wealthy (budget $60,000 up): first offer x (1 + 0.25 s); most they will pay + 0.20 s more.
  - In between: first offer x (1 + 0.10 s); most + 0.10 s.
  - Modest (budget up to $15,000) with a score over 50: put off by it. They offer 90% and will not
    haggle. They never refuse the job, since clients unlock one after another.
  - The newcomer at the last house has a budget x (1 + 0.6 s).

The score is your track record now: it takes the place of the earlier bonus for jobs done and the
flat bonus for a budget over $12,000.

## Acceptance and tests
Test profile with finished works: both pages open, favourite and delete stick after reloading,
a chosen portfolio survives a restart, offers differ as the formula says.

## Results (2026-12-20)
Tested in a test profile: score, three-work limit, favourite, delete with a second ask, watch, offers
by budget, and all of it after a restart. Review fixes: double click no longer deletes, scores are
cached, the page text covers every kind of client.
