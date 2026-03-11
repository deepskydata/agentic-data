# Analysis Principles

## Proven

(None yet.)

## Hypotheses

### Recommendation Grounding
> Every recommendation must cite specific numbers from the data. "Good responsiveness" is not a recommendation; "median issue resolution of 18 hours" is.

- **Expected impact:** +1-2 pts (Domain Practices / overall quality).
- **Why needed:** Spec asks for recommendations supported by data principles. Vague recommendations score lower.
- **Risk:** Low. Good analytical practice.

### Trend Over Snapshot
> Prefer trend-based analysis (improving/declining/stable) over point-in-time values where historical data is available.

- **Expected impact:** +1-2 pts (Domain Design — encourages time-series thinking).
- **Why needed:** A daily health dashboard should show trajectories, not just current values.
- **Risk:** Low but may not apply to all challenges.
