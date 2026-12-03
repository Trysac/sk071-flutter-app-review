# Project record

## Objective

Review Flutter code: widget composition, setState scope, lazy lists, controller disposal, async context safety and Semantics. Use on Dart widgets and State classes

## Scope

- In scope: the public API documented in [README.md](../README.md), documented and tested.
- Out of scope: anything that needs dependencies or I/O without an accepted ADR.

## Timeline

| Date | Event |
|---|---|
| 2026 | Repository created from the factory utility template. |

## Effort metrics

Measured values only; a value that has not been measured stays "pending measurement".

| Metric | Value |
|---|---|
| Tokens (input / output) | 1180397 / 306489 |
| Hours (human) | pending measurement |
| Cost (USD) | 2.1884 |

## Factory run sk071 (measured from API usage)

| Date (UTC) | Phase | Model | Batch | Input | Output | Cache write | Cache read | Cost (USD) |
|---|---|---|---|---|---|---|---|---|
| 2026-12-03 | generation | claude-sonnet-5-5 | yes | 4485 | 128000 | 5459 | 0 | 0.6554 |
| 2026-12-03 | generation | claude-sonnet-5-5 | yes | 4485 | 71834 | 0 | 5459 | 0.3639 |
| 2026-12-03 | fix-1 | claude-sonnet-5-5 | no | 6 | 1055 | 13065 | 51873 | 0.0484 |
| 2026-12-03 | fix-2 | claude-sonnet-5-5 | no | 8 | 1644 | 12242 | 65495 | 0.0536 |
| 2026-12-03 | audit | claude-sonnet-5-5 | no | 14 | 5876 | 34084 | 173305 | 0.1613 |
| 2026-12-03 | fix-3 | claude-sonnet-5-5 | no | 14 | 3921 | 21109 | 155040 | 0.1075 |
| 2026-12-03 | fix-4 | claude-sonnet-5-5 | no | 14 | 1480 | 13338 | 138233 | 0.0620 |
| 2026-12-03 | generation | claude-sonnet-5-5 | yes | 5166 | 77534 | 5459 | 0 | 0.4038 |
| 2026-12-03 | fix-1 | claude-sonnet-5-5 | yes | 20 | 3325 | 37245 | 205441 | 0.1014 |
| 2026-12-03 | fix-2 | claude-sonnet-5-5 | yes | 12 | 1760 | 27223 | 85549 | 0.0675 |
| 2026-12-03 | audit | claude-sonnet-5-5 | yes | 14 | 2500 | 35682 | 146683 | 0.0912 |
| 2026-12-03 | fix-3 | claude-sonnet-5-5 | yes | 14 | 1050 | 29222 | 117318 | 0.0696 |
| 2026-12-03 | docs | claude-haiku-5-5 | yes | 21749 | 6510 | 0 | 0 | 0.0027 |

Total: $2.1884. Prices: Anthropic list prices. Providers serve the current version of each model id, so the date tells which version answered; versions, launch stages and price sources per line are in the factory's model register (docs/MODELS.md).
