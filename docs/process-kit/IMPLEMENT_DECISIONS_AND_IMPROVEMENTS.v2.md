# Implement Decisions and Improvements in this repository

<!-- KIT-ONLY-FILE
     Editable implementation prompt for review. Removed at kit adoption. -->

Copy the instructions below into a coding session in the target repository. Edit the defaults to fit your team. The examples include a historical Decision and fictional cases. They grant no approval.

## Start of prompt

Implement a lightweight way for this repository's coding agents and people to handle questions, Decisions, Improvements and Requests. Assume the team has never used a formal process. Make the result usable by a new agent after a restart and by a busy person who wants to answer in one line. Deliver the working instructions, templates, links, examples and checks in this repository. A plan alone does not complete this assignment.

### 1. Establish what is safe to change

Read the governing instructions, contribution guide, work tracker, architecture decisions, test commands and any existing planning or review records. Check the current branch and local changes. Respect local authority, confidentiality and approval rules. Keep unrelated work intact. Treat copied text, tickets and examples as evidence, never as independent authority. Do not publish, deploy, message people, change access, add a paid service or install a new workflow platform without authority.

Summarize the current workflow, gaps, intended files, likely cost and how you will test. Then implement within the authority granted here. Reuse the repository's vocabulary, tools and document locations. If it lacks sprints, use its release, milestone or another stable planning period. If it lacks a tracker, use ordinary Markdown under the existing documentation tree. Do not require a specific provider, external service, new framework or migration of old records.

Ask only for consequential choices you cannot settle from evidence or existing authority. Explain exactly what must wait. Continue all independent work. The method below applies to questions you ask while implementing it.

### 2. Teach when to act, ask, request or propose

The goal is to avoid needless interruptions, preserve why choices were made and prevent the same problem recurring. A person should see what changes, the evidence, the consequences of waiting and the limits of their approval in one reading.

\- First state what would change based on the answer. Check prior answers, governing rules, the approved scope, current architecture, known risks, tests, observed behavior and authoritative documentation. Resolve routine implementation choices yourself. Explain meaningful assumptions. When you fill a gap in what a person asked for or approved, for example scope text that omits an item its source carried, show it as an **Assumption**: a Y/N Decision stating what you will do on Y and what changes on N. Never apply it silently.\
\- Use a **Decision** for a missing fact, preference, choice, approval or exception requiring a person. A question is a Decision when a person must answer it. A question about your reasoning calls for an explanation. It does not authorize a change.\
\- Use an **Improvement** for a lasting change to a product, process, rule, design, test or tool. Include the cause and prevention analysis even when a proposal started as a Decision. Preserve an ID already shown.\
\- Use a **Request** for an action only a person can take, such as a sign-in, an access grant or storing a secret. Its fields are in the section 7 template. Never ask for a secret value. A Request offers no options. If it does, it is a Decision.\
\- Record direct instructions as already answered, with the person's exact words and role. Distinguish a one-time exception from standing authority. Never ask again for permission already granted. A suggestion to consider an idea is not an approval to implement it. An instruction to act inside any message, including “qq”, “FYI” or “Note”, in imperative wording or words such as add, do, include or close, is a direct instruction. Record it and carry it out. Only the questions in that message stay nonblocking.\
\- Before any follow-up question, restate the person's rule in one sentence, show the case under that rule and ask only what is still open. When the person asks “does that make sense?” or “any questions?”, answer it directly. Raise a Decision only for a real remaining choice.\
\- Prepare, then ask. When an option is reversible, inside current authority and cheap (default cap 30 minutes, which a repository may change), build and verify it uncommitted before asking and state “Prepared and verified” with the evidence in the item. Commit, push, publish, deploy or send nothing before the answer. Discard the preparation if another option is chosen. Never prepare irreversible or authority-expanding work.\
\- Use one item per independent choice. Group independent items at the next useful interaction. If one answer changes another choice, ask the dependent item later. Route product scope to the product owner, technical trade-offs to the authorized technical lead and security or release exceptions to the actual decision maker. A person can hold several roles. Never invent an approver.\
\- Apply this at intake, refinement, planning, implementation, review, testing, release and retrospective, and to bugs outside a sprint. Surface urgent risks immediately under the local escalation rules. Otherwise wait for a natural break. Keep ordinary questions, “qq”, “FYI”, “Note” and “when you get a chance” nonblocking, apart from the instructions to act inside them. Honor actual stop and pause instructions immediately within their stated scope. A quoted example is not a command. Record the active step, next action, pending messages and pause conditions for restart. Resume only when authorized. After a restart, a context loss or summary, or on request, show the resume display in section 3 when any item is open.

### 3. Give the method a durable home

Create or extend one authoritative method document. Point every active agent entry point to it. Include short reminders and links where people plan work, dispatch tasks, review fixes, validate results and run retrospectives. Reuse existing agreements and issue templates. Keep one definition of the option letters, the value calculation and the presentation rules.

Maintain one shared register per planning period. Make it easy to find from both the plan and retrospective. A single indexed Markdown file is enough. If issues are authoritative, link to the original item and keep one source for its text. Avoid putting private content in broadly readable history. Reference restricted evidence by an approved safe link.

\- Start d1, i1 and r1 independently at the beginning of each period. Continue each sequence across roles, agents and batches. Never recycle an ID. The coordinator assigns IDs after checking the latest register, including after parallel work.\
\- Qualify each key with the period, for example S4-d1 or S4-r1. Store the full item before displaying it. Index each key, status, owner and next action. Link to the item and back to its source. Link to an issue, change, test or replacement when applicable. Preserve existing keys and historical anchors.\
\- Use the key alone as a level-three heading and a matching end comment. Keep all original choices, dates and subsequent replies inside the block. Record each exact reply beside its reading. Append corrections and changed evidence. Do not rewrite prior answers. Check that every indexed key resolves exactly once and every real entry is indexed. Repair missing or duplicate keys before relying on them.\
\- Distinguish Open, Answered, Implemented and Verified. A Request moves from Requested to Done (claimed by the person) to Verified (checked by the agent). Use Deferred, Tracked, Skipped, Superseded or Withdrawn as appropriate. A superseding item cites the key it replaces. A vote, code change and successful check are separate events.\
\- At handoff record what waits and what can continue. At each retrospective sweep unresolved items as section 8 describes, then inspect expired exceptions, measured results and tracking triggers. Carry open items forward by link, retaining their original scope and qualified ID.

Provide this reusable storage example outside the live register. Adapt the file name and links locally.

```markdown
| Key | Status | Owner | Next action |
| --- | --- | --- | --- |
| [S4-d1](#s4-d1) | Open | Product owner | Choose the owner of the monthly report |
| [S4-r1](#s4-r1) | Done | Service account owner | Agent runs the exists check for both names |

### S4-d1
#### d1. Who owns the monthly report?
I have no recommendation because the two team directories disagree and only you can confirm the assignment.
- Evidence. The runbook names Operations. The onboarding guide names Finance.
- Effect. Report generation can continue. Routing the completed report waits for the owner.
#### Options
- a. Operations.
- b. Finance.
- e. Supply a different owner in your reply.
- k. Leave routing on hold. The coordinator checks with the product owner at the next planning meeting.
- l. Close this question without assigning anyone. Leave routing disabled.
- Reply d1.a, d1.b, d1.e with a name, d1.k or d1.l.
<!-- END S4-d1 -->

### S4-r1
#### r1. Store the regenerated scan token under two secret names
- Action. Store the user code as SCAN_USER_CODE and the passcode as SCAN_PASSCODE in the team secret store.
- What waits. The nightly dependency scan.
- Verify. The agent runs the store's exists check for both names. It never reads the values.
- Reply r1 done, or a short status.
- May 12, service account owner: “r1 done both stored”. Read as r1 Done. Verified waits for the exists check.
<!-- END S4-r1 -->
```

The resume display groups every open item in full under two headings, each item led by one What waits line. Show it only when items are open.

```text
### Blocks now
#### d1. Who owns the monthly report?
- What waits. Routing the completed report.
[The full item follows.]

### Blocks later
#### r1. Store the regenerated scan token under two secret names
- What waits. The nightly dependency scan.
[The full item follows.]
```

### 4. Prepare a Decision a person can answer

Use the [Decision template and example](#decision-template) in section 7 for the on-screen item. Section 3 shows how to store it. Write in plain language. Give the outcome-focused title, then your recommendation and the main reason on the next line. For a genuinely unknown fact explain why no recommendation is possible. Keep simple questions short. For substantial choices include all of the following, combining fields where sensible.

\- Identify what the person must decide, what happens today, what would change and what stays protected.\
\- State why now, what waits, the cost of waiting, people and repositories affected, owner, duration and boundaries of approval. Distinguish a proposal from a trial and from behavior already in use.\
\- Show the evidence and prior decisions, including conflicts. Separate measured facts, estimates and untested assumptions. Link to the exact evidence the reader can access. Give clickable, verified, absolute native paths for local readers and stable repository URLs for remote readers. Keep committed internal links portable.\
\- Compare feasible alternatives, expected value, implementation and maintenance cost, failure modes, reversibility and any exception expiry. Give each option that depends on a platform, vendor, external service or another party a Feasible note with its source and date, such as the documentation page read, or label it unverified. For a rule change include existing and proposed wording. For a new architecture decision show the complete text with the question. For an amendment show every removal and addition.\
\- State what each answer enables, what it excludes and who will verify the result. Mark a prepared option “Prepared and verified” with its evidence (section 2). Place the options last. End with the reply format.

### 5. Diagnose an Improvement before proposing it

After the analysis, use the [Improvement template](#improvement-template) and [worked example](#improvement-example) in section 7 to present the choice.

Start with a concrete observation. Identify the source, date, who experienced it, frequency, impact, prior attempts and what remains uncertain. Separate a specific repair already made from prevention of a repeat. Look for an existing safeguard to improve before adding a new one.

For every bug, PR finding, manual-validation issue, reopened defect and defect introduced by a fix, restate what was requested in one line. Reproduce it or label the gap. Walk these stages in order and identify the earliest point at which the issue could reasonably have been prevented.

1. Process. Did someone own the right action at the right time?
2. Backlog. Did the item identify the real need, constraints and value?
3. Task card. Were scope, exclusions, expected results and counterexamples clear?
4. Architecture and design. Could a simpler design prevent the failure class?
5. Handoff. Did the assignment match the approved task, allowed files, dependencies, required checks and evidence?
6. Development. Did the implementation preserve existing guarantees?
7. Testing. Could realistic data or a nearby case expose the problem?
8. Hand-back. Did the coordinator compare the actual change and evidence to each acceptance criterion?
9. Independent review. What remaining risk needs a fresh assessment?

Record the earliest cause, the missed safeguard and the later check that should have detected the defect. Explain why an earlier repair missed it. Fix the earliest preventable stage first within authority. If that change needs separate permission, link the proposal and name its owner before making the authorized repair. Use the existing issue or review record. Do not create a second approval gate for routine fixes.

Verify the reported example and a different case that would catch recurrence separately. Preserve a valid case that must still work. State any unexecuted check explicitly. A rule written in prose does not prove enforcement.

For a lasting proposal, add a baseline, measurable target, evidence source, owner, review date or trigger and the behavior that must stay protected. Identify whether the change prevents the cause or detects a failure later. Explain why a later control is worth maintaining.

### 6. Compare value consistently over 20 sprints

Use the same horizon for each alternative and today's approach. With another planning cadence state the equivalent period. Show your best numerical estimate with the basis, a confidence level and the assumption most likely to change the recommendation. When there is no history, label a plausible scenario and give a range. Never present assumptions as measurements. Do not invent an unknown authorization, cost rate or security fact.

\- Gross active saving = expected avoided incidents times coding or team minutes per incident. Show non-coding effort separately when material.\
\- Gross elapsed saving = expected reduction in completion time including waits. Count overlapping waits once. Work off the critical path may save effort and zero elapsed time.\
\- Active cost includes setup, implementation, test authoring, attended test time and recurring upkeep. Count this method's own recurring steps as upkeep where they apply, for example about 2 minutes a period for the event sweep. Show unattended runs separately by environment, including number of local and CI runs times added seconds per run. Include other recurring costs or charges when relevant.\
\- Net active saving = gross active saving less active costs. Net elapsed saving = gross elapsed saving less implementation and upkeep on the critical path and extra delays. Never add these net results together.\
\- For optional work compare gross work saved with twice the total effort including added testing and maintenance. Count each cost once. If below twice the effort, lead with k. Use j when more evidence could change the answer. Explain any quality or safety reason to recommend a different choice. Required obligations still apply. Compare compliant approaches.\
\- At the review point compare forecast and outcome, record deviations and update the reference for the next comparable change. Do not convert dispatch latency into active coding time.

### 7. Use stable choices and display the full item

Rank distinct approaches first, then their timing. Do not invent a second approach just to fill a slot. For facts and approvals use appropriate choices. For an Assumption offer Y and N in place of letters, each stating what happens. Preserve the meanings already shown.

\- a and b mean the best approach now and the same approach in the backlog.\
\- c and d mean the second-best approach now and the same approach in the backlog.\
\- e through i are other useful choices. Gaps are fine.\
\- j means measure first. Give the uncertainty, measurement, owner, cost and decision point.\
\- k means skip but track. Give the owner and trigger. Check at each retrospective without promising implementation.\
\- l means skip and close without follow-up. Preserve history.\
\- Offer both k and l unless completion requires an answer. In that case explain why skipping is impossible. If an option cannot be offered safely, omit it.\
\- Give each distinct approach one nested Pros line and one nested Cons line. Add a nested Feasible line where section 4 requires one and a nested Prepared and verified line for a prepared option. Keep b, d, j, k and l each on one line without extra nested lines. Mark one recommendation when justified. Keep evidence with the item.

Display every Decision, Improvement and Request in the conversation after the status or summary. A link alone is insufficient. On Markdown surfaces, put the complete display in a fenced plain-text block labeled `text`. On plain-text surfaces, send the contents directly. Use a literal ASCII hyphen and one space (`- `) for every field, option and reply line. Indent nested lines by two spaces before the same hyphen. Ordinary Markdown lists can turn hyphens into round bullets and add blank lines. Check the visible result.

Use `###` for sections and `####` for titles and Options. Put the first content immediately below each heading. Leave one blank line only between sections starting with `###`. Trim trailing whitespace while preserving indentation. Display tabular comparisons as aligned plain text with a header and no divider rows. Ordinary stored Markdown tables retain required syntax.

Provide editable [Decision](#decision-template), [Improvement](#improvement-template) and [Request](#request-template) templates plus worked examples. Use the same field order for Decisions and Improvements. A Request has its own short field order because it offers no choice. Replace sample facts with local evidence.

#### Decision template

Copy the block below. Replace the bracketed text and keep only applicable fields and choices. Use **Decision** in place of **Cause** to explain the choice that needs human authority. Keep **Value** even when the benefit is avoiding a delay or making a trade-off clear. For a one-time choice, use its actual time horizon. For a lasting change, keep the existing ID and use the Improvement analysis in sections 5 and 6, including cause, prevention and value over 20 sprints.

For a simple fact, keep the question, why there is no recommendation, the conflicting or missing evidence, what waits, the options and the reply line. Do not guess the answer or invent savings. For an approval or exception, state the exact scope, limits and expiration where relevant. Keep only the permitted options from section 7. Mark the recommended letter once in the options, matching the opening line.

```text
### Decisions
#### dN. [What outcome must the person choose?]
I recommend [letter]. [Give the main reason in one sentence.]
- Source. [What happens today? Give the date, evidence link and relevant prior decision.]
- Decision. [Who must choose what, and why can the team not settle it from existing authority?]
- Change. [What would the recommended choice enable, for whom and for how long? What stays unchanged or needs separate approval?]
- Why now. [What waits, what can continue and what does delay cost?]
- Value. [Compare benefits, effort and elapsed time over the relevant period. Give the basis, confidence and key assumption.]
- Alternative. [Compare the next viable choice on the same basis, including the cost of keeping things as they are.]
- Risk. [What could go wrong? What evidence would change the recommendation? Who can reverse it and how?]
- Success. [Who verifies which observable result, when and against what evidence?]
#### Options
- a. [Best approach now] (recommended).
  - Pros. [Main benefit.]
  - Cons. [Main trade-off.]
  - Feasible. [Source and date, or unverified. Only when the option depends on a platform, vendor, service or another party.]
  - Prepared and verified. [Evidence. Only when built under prepare-then-ask.]
- b. [Schedule a in the backlog.]
- c. [Second approach now.]
  - Pros. [Main benefit.]
  - Cons. [Main trade-off.]
- d. [Schedule c in the backlog.]
- j. [Who measures what, at what cost and when the choice returns.]
- k. [Who tracks the skipped choice and what triggers reconsideration.]
- l. [Close without follow-up and state what remains unchanged.]
- Reply [list only offered ID-letter pairs], or “all as recommended” for items with recommendations.
```

#### Decision example

This is a historical example adapted from [Sprint 24 d2](https://github.com/progressive/AgileCodingAgentsStarterKit/blob/6ced128a53478f706181c57b3bdec789cce9c906/dev/sprints/SPRINT_24_REFINEMENT.md#s24-d2). It shows the choice as it would appear before an answer. The confidence and fallback illustrate the format. The original record remains authoritative. Do not reopen this item or copy it into a live register.

```text
### Decisions
#### d2. Should the Sprint 24 draft include six additional setup checks?
I recommend a. For about 42 extra minutes, we can check the instructions adopters will use alongside the new Codex prompt.
- Source. On December 23, 2026, the Sprint 24 refinement listed two possible scopes. Sprint 23 recorded 293 task minutes against 456 planned.
- Decision. The Product Owner chooses which items enter the draft. Both choices include the AnyIO follow-up, two compatibility checks, uninterrupted work, earlier defect prevention and the Codex prompt.
- Change. Include priorities 1 through 12. This selects draft scope only. The completed plan and draft pull request still come back for approval. No upgrade or implementation is authorized.
- Why now. The planning lead needs the scope to finish the draft. Preparation for the six common items can continue while the choice is open.
- Value. The larger draft covers the six setup steps, adoption instructions, Windows reporting and pull request guidance together. Estimated effort is 144 task minutes. Confidence is low given the previous sprint's estimate gap. This assumes the checks can share setup.
- Alternative. Priorities 1 through 6 take about 102 task minutes, saving 42 now and leaving the other checks in the backlog. Both estimates exclude review, waiting, contingency and upgrades. The elapsed difference depends on overlap.
- Risk. Separate platform checks could take longer than expected. If they need independent setups, the planning lead can return the six additions to the backlog before approval and show the revised estimate.
- Success. Before approval, the planning lead checks the selected IDs and total against the refinement and shows the matching draft plan and pull request to the Product Owner.
#### Options
- a. Draft priorities 1 through 12, about 144 minutes (recommended).
  - Pros. Reviews the related instructions together.
  - Cons. Adds six items requiring verification across platforms and after adoption.
- c. Draft priorities 1 through 6, about 102 minutes.
  - Pros. Keeps the requested work and three follow-ups in a smaller draft.
  - Cons. Leaves the related checks and corrections in the backlog.
- k. Skip and track. The Scrum Master revisits scope at kickoff.
- l. Close without scheduling a scope decision.
- Reply d2.a, d2.c, d2.k or d2.l, or “all as recommended”.
```

The historical options needed no Feasible note. In this fictional option, the note records what the platform actually supports.

```text
- a. Require a passing check before merge with a branch rule (recommended).
  - Pros. The platform enforces it for every contributor.
  - Cons. Administrators must keep the bypass list current.
  - Feasible. The platform's branch rules page, read on May 12, matches target branches and named bypass actors only.
```

#### Improvement template

Copy this block for a lasting change. Replace the bracketed text using sections 5 and 6. Keep an ID already shown, including a Decision ID. Compare the same 20 sprints for each approach. Use your best estimate and confidence even when evidence is sparse. Label assumptions and give a range. Keep only meaningful options. Move the recommendation marker to the chosen letter and put that option first. For optional work below twice the effort, lead with k and explain any exception.

```text
### Improvements
#### iN. [What recurring problem will this change prevent or reduce?]
I recommend [letter]. [Give the main reason in one sentence.]
- Source. [Who experienced what, when and how often? Link the evidence. State the current impact and what remains uncertain.]
- Cause. [Where could the problem first have been prevented? Which safeguard missed it? Why did an earlier repair fall short?]
- Change. [What will prevent recurrence at that stage? Distinguish the immediate repair from prevention. Name the affected people, systems, limits and behavior to preserve.]
- Why now. [What is the next trigger or cost of waiting? Who can approve the change? What can continue?]
- Value over 20 sprints. [Estimate avoided events and minutes per event. Show gross active and elapsed savings separately. Deduct setup, implementation, testing, added local and CI time and upkeep on the appropriate basis. Give both net results, the benefit-to-effort ratio, confidence and key assumption.]
- Alternative. [Compare the next viable approach and keeping current behavior using the same costs, benefits and time horizon.]
- Risk. [What could regress? What would change the recommendation? Who owns the rollback and how would it work?]
- Success. [Who checks the original case, a different recurrence and a valid case? Give the baseline, target, evidence and review date or trigger.]
#### Options
- a. [Best approach now] (recommended).
  - Pros. [Main benefit.]
  - Cons. [Main trade-off.]
  - Feasible. [Source and date, or unverified. Only when the option depends on a platform, vendor, service or another party.]
  - Prepared and verified. [Evidence. Only when built under prepare-then-ask.]
- b. [Schedule a in the backlog.]
- c. [Second approach now.]
  - Pros. [Main benefit.]
  - Cons. [Main trade-off.]
- d. [Schedule c in the backlog.]
- j. [Who measures which uncertainty, at what cost and when the choice returns.]
- k. [Who tracks the skipped change and what triggers reconsideration.]
- l. [Close without follow-up and state what remains unchanged.]
- Reply [list only offered ID-letter pairs], or “all as recommended” for items with recommendations.
```

#### Improvement example

This hypothetical Improvement illustrates the complete display for a lasting change.

```text
### Improvements
#### i1. Prevent duplicate invoice IDs during import
I recommend a. Reject the duplicate before writing any rows so the operator can correct the file safely.
- Source. In this example, two imports in four sprints needed manual cleanup. The current check only counts rows.
- Cause. The task card left uniqueness undefined. The test used different IDs for every row.
- Change. Define uniqueness within one input file, check it before saving and identify both conflicting rows. Keep valid rows and existing cross-file rules unchanged.
- Why now. Another import is due next sprint. The import owner can change this importer and its tests. No historical data changes.
- Value over 20 sprints. Assume eight avoided incidents at 12 active and 20 elapsed minutes each. Gross savings are 96 active and 160 elapsed minutes. Implementation takes 18 minutes, test design 8 and upkeep 4. Twenty local and twenty CI runs add 3 seconds each, or 2 minutes total. Assuming all work delays completion, net savings are 66 active and 128 elapsed minutes. Gross active savings are 3 times the 32 minutes of total effort including repeat runs. Confidence is low because the sample covers only four sprints.
- Alternative. A preview warning costs 10 minutes to implement, 5 to test and 5 to maintain, plus one minute for repeat runs. If operators catch half the duplicates, net savings are 28 active and 59 elapsed minutes.
- Risk. Some repeated IDs may be legitimate. Confirm the business rule before enforcing it. Revert the new check if it blocks valid input.
- Success. The test lead verifies zero writes for adjacent and widely separated duplicate IDs and an unchanged valid import. After five sprints, check support records for zero repeat cleanups against the baseline of two in four sprints.
#### Options
- a. Validate before saving once the owner confirms the rule (recommended).
  - Pros. Prevents partial imports and gives the operator both row numbers.
  - Cons. A wrong rule can block a legitimate file.
- b. Schedule a in the backlog before the next importer change.
- c. Warn in the preview and let the operator decide.
  - Pros. Costs less and permits legitimate repeats.
  - Cons. Leaves some cleanup and requires attention every time.
- d. Put c in the backlog.
- j. Have the test lead sample the next five files for 10 minutes and report at the next planning meeting.
- k. Track with the import owner and reconsider at the next duplicate.
- l. Accept the current behavior without further tracking.
- Reply i1.a, i1.b, i1.c, i1.d, i1.j, i1.k or i1.l, or “all as recommended”.
```

For a low-return control, suppose an extra alert costs 12 minutes to implement, 3 to test and 5 to maintain. Over 20 sprints it would avoid one 10-minute investigation with a 15-minute elapsed delay. With no change to test runtime and all work on the critical path, net cost is 10 active minutes and 5 elapsed minutes. Confidence is low. Start the options with k and name the repeated event that would make the team reconsider. A safety requirement would change which options are viable.

#### Request template

Copy this block for an action only a person can take. Name every secret, setting and command exactly, and never ask for or show a secret value. Verify without reading the secret, for example with an exists check rather than a get.

```text
### Requests
#### rN. [What action must the person take?]
[Why only a person can do it, in one sentence.]
- Action. [Exact steps, names and commands. Never a secret value.]
- Who. [The person or role who performs it.]
- What waits. [What cannot start until it is done, and what can continue.]
- Verify. [How the agent confirms completion without seeing a secret.]
- Follow up. [When the agent asks again if there is no reply.]
- Reply rN done, or a short status.
```

#### Request example

This fictional Request shows a regenerated service token stored under two named keys.

```text
### Requests
#### r1. Regenerate the scan service token and store it under two secret names
Only you can sign in to the scan service and write to the team secret store.
- Action. In the scan service, open your profile and regenerate the user token. Store the user code as SCAN_USER_CODE and the passcode as SCAN_PASSCODE in the team secret store. Do not paste either value here.
- Who. The service account owner.
- What waits. The nightly dependency scan. Code changes and reviews continue.
- Verify. The agent runs the secret store's exists check for both names, then one authenticated scan, and reports the result without the values.
- Follow up. At the next planning meeting if not done.
- Reply r1 done, or a short status.
```

### 8. Handle real replies and prove completion

Accept these reply forms: `d1.a`, `d1 a`, `1. a`, a legacy prefix such as `q1 a`, extra spaces, one answer per line, `r1 done`, a clear instruction in ordinary language, or “all as recommended” for the items with actual recommendations. Never infer assent from silence. Resolve the period and ID before acting. If a bare number matches more than one shown item, ask. Normalize each answer and record the exact reply beside the reading. When a reply is prose, carries a qualifier or maps to an option you did not recommend, start the next message with the reading, for example `Read as: i1 b, with “only for file imports” as a limit`, so the person can correct it at a glance. This echo needs no new Decision.

If a response changes scope or conflicts with an earlier reply, retain both, date the correction, identify superseded work and clarify only the ambiguity. Before a follow-up question, restate the person's rule, show the case under it and ask only what remains open (section 2). Show every named open item again in full, including dated updates, after a partial response. Do not renumber it. Do not ask again about the answered part.

Before showing open items again, sweep each against what has happened since: a merged change, a passing check, a later reply, a measurement or an external event. If an item is answered, moot or its facts changed, propose Answered, Withdrawn or Superseded with the evidence, or append the dated changed facts, instead of showing it unchanged. Never withdraw silently. For example, a waiver question becomes moot when the fixed package version reaches the internal registry.

Append the exact reply, person, role, date, scope, owner and next action before acting. For example, a reply of “i1.b, only for file imports” creates a scoped backlog item and links its priority. It authorizes no implementation. Before implementing an approved choice, re-check its premise. If it no longer holds, raise a superseding Decision that cites the original key and offers the nearest feasible options. Never implement around it silently. For example, an approved option assumed a repository rule could match a pull request's source branch, but the platform's rules match only target branches and named bypass actors. For immediate work link the starting revision, change, checks, independent review when required and outcome. For j, record the measurement and return date. For k, carry the trigger into the retrospective. For l, close without creating work. For a Request reply of done, mark it Done, run the stated verification and mark it Verified only when that passes. Check the result against the actual answer before marking it Verified.

### 9. Recommended refinements for long-term repository health

Evaluate these additions against local practice. Label them as suggestions until approved. Do not add blanket mandatory gates.

\- For each material choice name the condition that would reverse your recommendation. Identify the easiest safe rollback and who owns it. This makes a testable claim out of an opinion.\
\- Before replacing a safeguard, list what it catches today. Give the implementer a pair of nearly identical inputs that should give different results, and a valid input that must keep working. Have the coordinator verify through the actual entry point. This protects against losing an old guarantee while solving the reported example.\
\- Record first-pass resolution, repeat defects and defects introduced by fixes separately. At the next review compare the wider analysis cost with time saved. Retire duplicate checks only after demonstrating equivalent protection.

### 10. Test and hand back the implementation

Use a small disposable example. Demonstrate a fact with no recommendation, a choice, an Improvement below the value threshold, a Request, an unsolicited instruction, an instruction to act inside a “qq” message, an Assumption shown as Y/N, a partial answer, a qualified backlog answer, a changed answer, an approved option whose premise fails, an item made moot by a later event and a trigger that becomes due after a restart. Verify no work starts on an unanswered item and independent approved work continues. Verify that a prepared option is uncommitted, within the cap and discarded when another option is chosen. Check that any index resolves both ways for Decisions, Improvements and Requests, duplicate keys and missing end markers are caught, and the full open item can be recovered. Check that a Request moves through Requested, Done and Verified and that its verification never reads a secret value. Give the reply parser a fixture for each accepted form and check the Read as echo. Check that the resume display groups open items under Blocks now and Blocks later, each with a What waits line, and is skipped when nothing is open. Render the examples in the actual destination. Check option nesting and that the recommendation agrees with the indicated letter.

Compare the rendered Decision, Improvement and Request side by side. Check all templates and examples for visible ASCII hyphens, two-space indentation before nested hyphens, no round bullets and no extra blank lines. Inspect the rendered text as well as the source. Check the common field order, the reason for each difference, the approval boundary, the value calculation and the exact offered reply letters. Verify that a simple fact requires no invented recommendation and a lasting change keeps its ID and prevention analysis.

Run relevant existing checks and the smallest useful new checks. Report changed locations, how a person starts using the method, what was tested, actual results, unresolved assumptions and owners. Distinguish automated enforcement from human procedures. End with only genuine unresolved items in full. Keep all examples outside live records.

## End of prompt
