# Video Script: The Prompt Engineering Nobody Talks About

**Format:** YouTube, 8-12 minutes
**Audience:** Data engineers, engineering managers, anyone using AI coding agents
**Hook:** One bad sentence in a prompt destroyed an AI agent's entire output.

---

## COLD OPEN (0:00 - 0:30)

> I added one sentence to a prompt and the AI agent's score dropped 16 points. It started fighting with its own tools, abandoned features it had already built, and burned through its entire budget trying to prove it was following instructions.
>
> The sentence? "If you choose a framework, use it end-to-end."
>
> That sounds like perfectly reasonable engineering advice. So why did it destroy the run?

**Visual:** Score chart showing B3 (77) → B4 (61), with the offending sentence highlighted.

---

## SETUP: THE EXPERIMENT (0:30 - 2:30)

> Most prompt engineering advice is about chatbots — "be specific," "give examples," "use system prompts." But what about when you're giving an AI agent a real engineering task? Not a chat, but a full project — build a data pipeline, write the models, validate the output, document it.
>
> I've been running experiments on this. The setup is simple: I give an AI coding agent a specification and a $5 budget. It builds a complete data engineering project from scratch — GitHub API extraction, DuckDB warehouse, dbt models, metrics like bus factor and Gini coefficient. Then I score the output on a 100-point rubric.
>
> The agent never sees the rubric. It only sees the spec. So the spec is the only lever I have.

**Visual:** Show the framework — spec goes in, agent works, output gets scored. Show the 100-point rubric breakdown briefly.

> The question I wanted to answer: can I improve the agent's output by adding short, one-sentence principles to the spec? And if so — which kinds of principles actually work?

---

## ACT 1: IT WORKS (2:30 - 4:30)

> I started with a baseline. One principle: "Null means unknown. Zero means nothing happened." Score: 60 out of 100. Decent, but missing a date spine, messy code structure, a god function doing everything.

**Visual:** Show the baseline score, maybe a snippet of the 296-line god function.

> Then I added three more principles:
>
> - "Every day in the date range must have a row for every entity"
> - "No function should do more than one thing"
> - "Network calls should retry with backoff"
>
> Score jumped to 77. Plus 17 points. The date spine appeared. The god function split into clean, focused modules. The agent even stopped duplicating SQL between dbt and Python.

**Visual:** Score progression table. Side-by-side: before (god function) vs after (clean modules). Animate the score climbing.

> Three sentences. Seventeen points. I thought — this is incredible. What if I add more?

---

## ACT 2: THE CRASH (4:30 - 6:30)

> So I added five more principles. Nine total. Things like "use the framework end-to-end," "handle null edge cases explicitly," "test against known data." All reasonable engineering advice.
>
> Score: 61. *Down* 16 points. Worse than the baseline.

**Visual:** Score chart crashing. B3 (77) → B4 (61). Red highlight.

> What happened? The agent read "use the framework end-to-end" and panicked. It tried sqlmesh — couldn't get it working. Tried dlt's built-in GitHub source — that didn't work either. It burned its budget bouncing between frameworks trying to prove it was being faithful to the principle. It never built the actual pipeline.
>
> "Handle null edge cases explicitly" was worse in a different way. The agent interpreted this as "be really careful about nulls everywhere." It got so cautious that it dropped the Gini coefficient entirely rather than implement it with edge case handling. The principle didn't cause the agent to handle edge cases — it caused the agent to avoid the problem.
>
> And "test against known data"? The agent spent its remaining budget writing test scaffolding before the core pipeline was even finished. It prioritized looking testable over being correct.

**Visual:** Show the thrashing in the conversation log (framework switching). Show the missing Gini. Brief code comparisons.

> Nine principles. Sixty-one points. Three of those principles erased everything the other six built.

---

## ACT 3: THE FIX (6:30 - 8:00)

> The obvious conclusion is "too many principles." But that's wrong.
>
> I removed the three toxic principles and kept six. Not four — six. More than the run that scored 77.
>
> Score: 84. The highest haiku has ever scored on this task.

**Visual:** Progression table — all four runs. Highlight that 6 > 4 > 9 in terms of score.

| Run | Principles | Score |
|-----|-----------|-------|
| B2  | 1         | 60    |
| B3  | 4         | 77    |
| B4  | 9         | 61    |
| B5  | 6         | 84    |

> Six principles, under 100 words total. That's the entire intervention. The agent used dlt properly, built a clean date spine with 366 rows per repo, structured everything into focused modules, used context managers, and computed every metric correctly.
>
> It's not about how many principles you add. It's about which ones.

---

## THE INSIGHT: TWO TYPES OF PRINCIPLES (8:00 - 10:00)

> So what separates the principles that worked from the ones that destroyed the run?
>
> The principles that worked are all **structural**. They constrain the *shape* of the solution. "Define the grain of each output table" — that means writing a specific CTE. "No function should do more than one thing" — that means splitting files. The translation from principle to code is mechanical. The agent knows exactly what to do differently.
>
> The principles that failed are all **meta-quality**. They describe how to be a good engineer. "Use the framework end-to-end" could mean ten different things. "Handle edge cases" could mean a hundred. The agent can't tell which interpretation you mean, so it either over-applies — thrashing between frameworks — or under-applies — dropping features entirely.

**Visual:** Two-column comparison. Structural principles on the left with arrows to specific code patterns. Meta-quality principles on the right with question marks fanning out to multiple possible interpretations.

> Here's the litmus test I use now before adding a principle to a spec:
>
> One — does it describe the domain, or the code? "Null means unknown" is about the domain. "Use the framework end-to-end" is about the code. Domain principles translate reliably.
>
> Two — does it have a mechanical implication? Can I point to the specific code pattern it should produce? If yes, include it. If the principle could trigger five different behaviors, it's too vague.
>
> Three — can I name the one thing the agent will do differently? If I can't, the agent can't either.

**Visual:** The three questions as a checklist. Show each principle being tested against it — green check for structural, red X for toxic.

---

## CLOSE (10:00 - 10:45)

> The takeaway is counterintuitive. When we write specs for AI agents, our instinct is to add more guidance. More rules, more constraints, more "best practices." But principle engineering is a curation problem, not a generation problem.
>
> The spec author's job is not to write every good principle they can think of. It's to select the few that constrain the solution toward correctness — without creating anxiety about quality. Because an anxious agent doesn't build better code. It builds nothing.
>
> Six sentences. Under 100 words. Sixty to eighty-four.

**Visual:** Final score progression. Fade to the six principles on screen.

> All the specs, scores, and code are open source — link in the description. If you try this on your own projects, I'd love to hear what you find.

---

## NOTES FOR PRODUCTION

**Thumbnail options:**
1. Score chart going 60 → 77 → 61 → 84 with "One bad sentence" text
2. Split screen: "9 rules: 61 pts" vs "6 rules: 84 pts"
3. The toxic sentence highlighted in red with a score dropping

**B-roll / screen recordings needed:**
- The agent's conversation log during B4 (framework thrashing)
- Side-by-side code: god function vs clean modules
- The scoring rubric being applied
- The spec with principles highlighted
- Terminal running the experiment

**Title options:**
1. "The Prompt Engineering Nobody Talks About"
2. "One Sentence Broke My AI Agent (Here's Why)"
3. "I Scored AI Coding Agents on Real Engineering — Here's What Actually Helps"
4. "More Rules Made My AI Agent Worse"
