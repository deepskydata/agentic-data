# SQL Principles

## Proven

(None yet.)

## Hypotheses

### Window Function Hygiene
> When using window functions, verify the frame clause matches your intent. The default frame is often not what you want.

- **Expected impact:** +1-2 pts (Domain Logic). Prevents rolling window bugs.
- **Why needed:** Common source of subtle metric errors. haiku-b's rolling windows were mostly correct but the unique_contributors sum overcounts across activity types.
- **Risk:** Low, but may be too SQL-specific for SPEC-B.

### CTE Readability
> Each CTE should do one thing. Name it after what it produces, not what it does.

- **Expected impact:** +1-2 pts (Complexity & Readability).
- **Why needed:** Encourages decomposition of complex queries into readable steps.
- **Risk:** Very low. Universal SQL best practice.
