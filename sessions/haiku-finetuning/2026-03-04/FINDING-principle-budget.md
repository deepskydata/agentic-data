# FINDING: The Principle Budget — More Is Not Better, Wrong Is Worse

**Date:** 2026-03-04
**Model tested:** haiku (all runs)
**Challenge:** github-analytics

---

## Setup

The B2 finding (2026-02-27) showed that one sentence of principle — "Null means unknown. Zero means nothing happened" — could match or beat two hours of prescriptive specification. The natural follow-up: if one principle works that well, do more principles work better?

We ran four SPEC-B variants through haiku, iteratively adding principles to test where returns diminish — or turn negative.

| Variant | Principles Added | Total Principles | Score | Generic | Challenge | Wall Time |
|---------|-----------------|------------------|-------|---------|-----------|-----------|
| B2 (baseline) | null-vs-zero | 1 | 60 | 22/40 | 38/60 | 11m 46s |
| B3 | +row-completeness, +retry, +SRP | 4 | 77 | 32/40 | 45/60 | 4m 30s |
| B4 | +framework-adherence, +edge-case-nulls, +test-known-data, +resource-safety, +grain-definition | 9 | 61 | 26/40 | 35/60 | 4m 16s |
| B5 | B3 + resource-safety + grain-definition (removed framework-adherence, edge-case-nulls, test-known-data) | 6 | 84 | 32/40 | 52/60 | 8m 45s |

The progression is not monotonic. B4 with 9 principles scored *worse* than B2 with 1.

---

## Root Cause Analysis: Why B4 Collapsed

B4 added five principles on top of B3's four. Three of them were toxic.

### Framework Adherence: "If you choose a framework, use it end-to-end"

This was the primary culprit. Haiku interpreted "use it end-to-end" as a hard constraint and began thrashing:

1. Attempted sqlmesh as a transformation framework — failed to install/configure
2. Attempted dlt's built-in GitHub source — it does not work the way haiku expected
3. Wasted budget on framework shopping rather than building pipeline logic
4. Produced broken pivots with universal JOIN bugs in the models it did complete

The principle created *framework anxiety* rather than *framework competence*. Instead of picking a tool and getting on with the work, haiku spent its budget proving it was being faithful to the letter of the principle.

### Edge Case Nulls: "Handle null edge cases explicitly in every calculation"

Haiku interpreted this as "check for nulls everywhere," which led to defensive over-engineering — redundant `COALESCE` wrapping, null guards on columns that cannot be null by construction, and general noise that obscured the actual logic. Combined with the time wasted on framework thrashing, the resulting code was both bloated and incomplete.

### Test Known Data: "Write tests that assert results against known input"

On its own, this is a reasonable principle. But combined with the other eight, it consumed remaining budget on test scaffolding before the core pipeline was finished. Haiku prioritized being testable over being correct.

---

## Principles Have Types

The experiment reveals that principles are not interchangeable. They fall into three categories based on how haiku responded to them:

### Structural Principles (shape architecture — reliably positive)

| Principle | Effect |
|-----------|--------|
| Null vs Zero | Triggered date spine, correct COALESCE patterns |
| Row Completeness | Reinforced dense output, every day gets a row |
| SRP (Single Responsibility) | Clean file separation, focused functions |
| Grain Definition | Explicit grain per table, prevented accidental fan-out |
| Resource Safety | Context managers, proper cleanup |

These principles constrain the *shape* of the solution. They have clear, mechanical implications: if you follow "define the grain," you write a specific CTE. If you follow "resource safety," you use a context manager. Haiku can execute on these because the translation from principle to code is direct.

### Behavioral Principles (describe qualities — acknowledged but deprioritized)

| Principle | Effect |
|-----------|--------|
| Retry & Backoff | Haiku acknowledged this in comments but relied on dlt's built-in retry rather than implementing custom logic |

Behavioral principles describe *how* code should behave rather than *what shape* it should take. They are useful — the retry principle nudged haiku toward dlt's retry capabilities — but they do not produce the dramatic score swings that structural principles do.

### Toxic Principles (create anxiety — actively harmful)

| Principle | Effect |
|-----------|--------|
| Framework Adherence | Thrashing, wasted budget, broken output |
| Edge Case Nulls | Defensive over-engineering, obscured logic |
| Test Known Data | Budget consumed on scaffolding before core was done |

Toxic principles share a common trait: they are *meta-instructions about quality* rather than *instructions about the domain*. "Use the framework end-to-end" does not tell haiku anything about the data — it tells haiku to worry about its tool choices. "Handle null edge cases explicitly" does not identify which edge cases matter — it tells haiku to worry about all of them. The model cannot distinguish signal from noise in these instructions, so it treats everything as equally urgent.

---

## B5: The Curated Set

B5 removed the three toxic principles and kept the two useful additions from B4 (resource-safety, grain-definition), producing a set of six:

1. Null vs Zero
2. Row Completeness
3. Retry & Backoff
4. SRP (Single Responsibility)
5. Resource Safety
6. Grain Definition

The result: 84 points — the highest score of any haiku run across any spec variant.

### Where the Points Came From

**Domain Practices jumped from 5/10 (B4) to 8/10 (B5).** The key difference: haiku used dlt properly in B5. It delegated pagination and rate limiting to the framework, used context managers for HTTP sessions, and structured extraction as clean resource functions. It did this *without* being told to "use the framework end-to-end." Removing the pressure let haiku make good tool choices naturally.

**Domain Design scored 18/20.** The combination of null-vs-zero + grain-definition + row-completeness produced a clean date spine, proper staging-to-marts separation, and correct zero-vs-null semantics throughout. These three structural principles reinforced each other.

**Generic layer held at 32/40** — the same as B3, confirming that the structural principles (SRP, resource safety) drove the generic quality, and the toxic principles in B4 were responsible for the 6-point generic drop.

---

## The Diminishing Returns Curve Is Not About Count

The naive reading of this data is "diminishing returns after 4 principles." That is wrong. The correct reading:

| Transition | Principles | Score Delta | Cause |
|------------|-----------|-------------|-------|
| B2 -> B3 | 1 -> 4 | +17 | Three structural principles, all positive |
| B3 -> B4 | 4 -> 9 | -16 | Three toxic principles overwhelmed five useful ones |
| B4 -> B5 | 9 -> 6 | +23 | Removed the toxic three, kept two good additions |

B5 has more principles than B3 and scores higher. B4 has more principles than B5 and scores lowest. The returns are not a function of count — they are a function of *which* principles you include. One toxic principle can erase the gains from three structural ones.

---

## Wall Time Anomaly

B2 took 11m 46s. B3 took 4m 30s. This is counterintuitive — more principles, less time? The likely explanation: B2's single principle (null-vs-zero) guided haiku toward a correct date spine but gave no structural guidance, so haiku spent time figuring out file organization, retry logic, and function boundaries from scratch. B3's additional structural principles (SRP, retry, row-completeness) gave haiku a faster path to a complete solution.

B5 took 8m 45s — longer than B3 but much shorter than B2. The grain-definition and resource-safety principles added implementation work (more models, more context managers) but kept haiku focused. No time wasted on thrashing.

B4 at 4m 16s is the fastest — and the worst. Haiku hit walls quickly, failed fast on framework experiments, and ran out of useful things to do.

---

## Recommendation

**Curate principles, do not accumulate them.** The spec author's job is not to write every good principle they can think of — it is to select the principles that constrain the solution toward correctness without creating anxiety about quality.

The litmus test for a principle:

1. **Does it describe the domain or the code?** Domain principles ("null means unknown") translate reliably to implementation. Meta-quality principles ("use the framework end-to-end") create thrashing.
2. **Does it have a mechanical implication?** "Define the grain of each table" means writing a specific CTE. "Handle edge cases explicitly" means... everything, and therefore nothing.
3. **Can you name the one thing the agent will do differently?** If yes, include it. If the principle could trigger five different behaviors, it is too vague to be useful.

For future SPEC-B variants: aim for 5-7 structural principles. Each should name a specific architectural constraint. Avoid principles that are advice about how to be a good engineer — the model either already knows that or will interpret it as anxiety.
