# Outage test (block 2, M1), 2026-12-02T01:17Z

History: 2026-03-23 to 2028-03-20 (729 days), 3 made-up kids; built in 3.0 min.
Ledger lines: 809; daily interest rows: 2184; 34 kid actions refused by the rules (expected: not enough money or units).
Outage: 2028-03-21 to 2028-04-04 (15 days), caught up by 0 nightly call(s), 0 database calls.
Slowest database call in the catch-up: **-Infinity ms** (one day per call).
One day's reconcile, real, as history grew: 2026-03-23 32 ms · 2026-06-22 575 ms · 2026-09-21 2728 ms · 2026-12-21 6486 ms · 2027-03-22 11248 ms · 2027-06-21 18250 ms · 2027-09-20 24880 ms · 2027-12-20 34186 ms · 2028-03-20 43237 ms · 2028-03-21 (outage, no limit) 47724 ms.

- FAIL: nightly call 1 replied 500: {"mode":"nightly","error":"reconcile_through: canceling statement due to statement timeout"}
- FAIL: the night finished in 0 nightly call(s)
- FAIL: every outage day's jobs ran exactly once (15 days × 11 jobs); wrong: [{"d":"2028-03-22","job":"reconcile","n":0},{"d":"2028-03-23","job":"reconcile","n":0},{"d":"2028-03-24","job":"reconcile","n":0},{"d":"2028-03-25","job":"reconcile","n":0},{"d":"2028-03-26","job":"reconcile","n":0}]
- FAIL: every outage day reconciled against the whole history, clean (1 of 15)
- PASS: nothing posted twice (every posting key once)
- PASS: March's interest posted on Apr 1 for all 3 kids (3)
- PASS: the quarter's dividends posted (9 lines)
- PASS: the slowest database call took -Infinity ms (limit 4000 ms; one day per call)
- PASS: no "nightly_slow" alert

**OUTAGE TEST: FAIL (4)**
