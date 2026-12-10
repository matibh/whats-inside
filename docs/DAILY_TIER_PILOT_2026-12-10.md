# Daily ingredient-tier pilot — 2026-12-10

## Scope

This change prepares a controlled pilot for the published Daily challenge **Mayonesa Natura** (`natura-mayonesa-237g-ar`) on 2026-12-10.

- Daily starts at 15 seconds.
- Each newly found canonical ingredient awards its configured tier reward: T1 +3s, T2 +5s, T3 +6s, T4 +8s, T5 +10s.
- A canonical ingredient can award time only once per Daily session, including Spanish/English aliases.
- The server is authoritative for validation, earned seconds and the deadline.
- Points and combo scoring are unchanged.
- Practice uses 30 fixed seconds per product and no tier time bonuses.

## Pilot configuration

The private catalog branch contains the proposed 19-ingredient mapping in:

- `data/daily-tier-pilot-2026-12-10.json`

The mapping currently totals:

| Tier | Ingredients | Reward |
|---|---:|---:|
| T1 | 6 | +3 seconds each |
| T2 | 3 | +5 seconds each |
| T3 | 5 | +6 seconds each |
| T4 | 3 | +8 seconds each |
| T5 | 2 | +10 seconds each |

Maximum theoretical bonus: **107 seconds**. Maximum round duration: **122 seconds**.

The next Daily, Tomate Triturado Marolio (2026-12-11), has a preliminary 2-ingredient mapping in the catalog file, but its time-reward flag remains off.

## Database changes applied

Migration `daily_tier_pilot_and_30_second_practice` was applied to Supabase project `xblqghhhchffuqkmzgta`.

- Added a per-challenge `time_rewards_enabled` flag, default false.
- Added persisted earned-seconds and canonical-id tracking to Daily sessions.
- Added private canonical tier definitions and product ingredient-index mappings.
- Increased Daily elapsed storage ceiling to 315,000 ms (server function caps each result to its persisted allowance).
- Increased Practice elapsed storage ceiling to 30,000 ms.
- Updated server validation and completion functions to enforce Daily earned time and 30-second Practice rounds.
- New Daily sessions expire after six minutes, allowing the 122-second theoretical pilot plus submission/network margin.

The 2026-12-10 Daily feature flag is intentionally still **OFF** until the frontend branch is reviewed and deployed. The 2026-12-11 challenge is also OFF.

## Edge Functions deployed

- `validate-ingredient` v18 — returns server-calculated earned seconds, new tier rewards and remaining time.
- `submit-daily` v19 — submits elapsed time bounded by the server-persisted reward allowance.
- `submit-practice` v27 — uses the 30-second Practice round limit.

## Frontend changes in this branch

- Daily timer starts at 15 seconds and updates only from server validation responses.
- The Daily timer waits for pending validation requests before declaring time-up, avoiding loss of a server-granted reward due to network latency.
- Correct Daily feedback displays the added seconds and tier.
- Practice timer, answer snapshots, final elapsed time and displayed instructions use 30 seconds.
- General page copy no longer describes the whole game as a 15-second game.

## Verification performed

- The Daily answer key in Supabase has exactly 19 ordered ingredients; all 19 map to a tier.
- A SQL simulation submitted Spanish, English and duplicate aliases for all ingredients and returned exactly 19 unique canonical rewards and 107 total seconds: T1 6, T2 3, T3 5, T4 3, T5 2.
- The normalization function correctly distinguishes the normalized Spanish string `acido citrico` from the English string `citric acid`; both are mapped to the same canonical ingredient through the answer key.
- Practice and Daily table constraints now allow 30,000 ms and 315,000 ms respectively.
- The Daily challenge had zero sessions and zero saved attempts at the last check.

## Not yet activated

No attempt was created for testing, no official answer key was changed, and no Daily challenge flag was enabled. The frontend branch has not been merged or deployed. The pilot is not live until the frontend is deployed and the 2026-12-10 flag is explicitly enabled.
