description: Plan video, blog, or newsletter content from experiment results
allowed-tools: Read, Write, Edit, Glob, Grep

# /plan-content

You are planning content (video, blog, or newsletter) from experiment results.

## Context

Read these files first:
- `sessions/{challenge}/{date}/RESULTS.md` — summary and findings
- All `sessions/{challenge}/{date}/FINDING-*.md` — individual findings
- `challenges/{challenge}/EVALUATION.md` — the scoring rubric
- `README.md` — project context

## Steps

### 1. Understand the Format

Ask the user:
- What format? (YouTube video, LinkedIn post, newsletter, blog)
- Target length/duration?
- Target audience? (data engineers, engineering managers, AI enthusiasts, general tech)
- Which findings are most interesting to highlight?

### 2. Identify the Narrative Arc

Every piece of content needs:
- **Hook:** The surprising result that makes people stop scrolling
- **Setup:** What we did and why (brief — 20% of content)
- **Evidence:** The data and what it shows (40% of content)
- **Insight:** Why it matters and what to do about it (30% of content)
- **Call to action:** What the audience should try/read/watch next (10%)

### 3. Structure the Content

#### For YouTube Video

Produce a section-by-section outline:
- Section name
- Duration estimate
- Key visuals (what should be on screen)
- Key talking points (not a full script — bullet points)
- Transitions between sections

#### For LinkedIn Post

- Hook line (the scroll-stopper)
- 3-5 paragraphs with key insights
- Data visualization suggestion (table, chart)
- CTA

#### For Newsletter

- Subject line options (3)
- TL;DR (2 sentences)
- Main body outline
- Key chart/table
- Links to deeper content

#### For Blog Post

- Title options (3)
- Introduction (the hook)
- Section outline with key points
- Conclusion with actionable takeaways

### 4. Visual Suggestions

For each piece of content, suggest:
- The scoring matrix (always include)
- Key comparison tables
- Before/after code examples (if relevant)
- Architecture diagrams
- Timeline/Gantt of the runs

### 5. Write the Plan

Output a structured content plan that the user can hand off to an editor, videographer, or publish directly.

## Content Principles

- **Lead with surprise** — the most counterintuitive finding goes first
- **Show, don't tell** — use the actual scores and code, not just assertions
- **Make it actionable** — every piece should answer "so what do I do differently?"
- **Respect the data** — don't oversell. If a finding is weak, say so
- **Credit the methodology** — briefly explain why this is reproducible, not anecdotal
