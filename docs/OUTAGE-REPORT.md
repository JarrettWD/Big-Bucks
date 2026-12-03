# Outage test (block 2, M1), 2026-12-03T02:27Z

History: 2026-03-23 to 2028-03-20 (729 days), 3 made-up kids; built in 0.7 min.
Ledger lines: 809; daily interest rows: 2184; 34 kid actions refused by the rules (expected: not enough money or units).
Outage: 2028-03-21 to 2028-04-04 (15 days), caught up by 1 nightly call(s), 31 database calls.
Slowest database call in the catch-up: **958 ms** (one day per call).
One day's reconcile, real, as history grew: 2026-03-23 30 ms · 2026-06-22 82 ms · 2026-09-21 225 ms · 2026-12-21 276 ms · 2027-03-22 389 ms · 2027-06-21 597 ms · 2027-09-20 584 ms · 2027-12-20 721 ms · 2028-03-20 861 ms.

- PASS: the night finished in 1 nightly call(s)
- PASS: every outage day's jobs ran exactly once (15 days × 11 jobs)
- PASS: every outage day reconciled against the whole history, clean (15 of 15)
- PASS: nothing posted twice (every posting key once)
- PASS: March's interest posted on Apr 1 for all 3 kids (3)
- PASS: the quarter's dividends posted (9 lines)
- PASS: the slowest database call took 958 ms (limit 4000 ms; one day per call)
- PASS: no "nightly_slow" alert

**OUTAGE TEST: PASS**
