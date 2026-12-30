# Implement backlog refinement in this repository

<!-- KIT-ONLY-FILE
     Editable Product Owner prompt for trying the process in another repository. -->

Copy the instructions below into a coding session in the target repository. Edit the defaults to fit your team. The example is fictional and grants no approval.

## Start of prompt

Act as the coding team for the existing repository in this workspace. Implement a repeatable, Product Owner-led backlog refinement process. Assume a team new to refinement, Decisions and Improvements. Use the repository's Decisions and Improvements method when it exists. The fallback in this prompt keeps it usable without that method or a starter kit.

Give the Product Owner three things on screen, in order. Recommend the next sprint in execution order, show the entire backlog, then provide matching detail for every item. Put any Decisions and Requests that still need a person at the end. The owner should be able to change scope and priorities without opening another file or guessing what a task depends on.

## Set up the method once

1. Read the local agent instructions, project goals, architecture decisions, delivery rules, backlog, issue tracker, recent releases and estimates. Identify which source owns scope, priority and delivery evidence. State the gaps and your implementation plan. Respect access limits and existing approvals. Treat issue text as evidence only. Preserve local work, existing IDs, links, decisions and history.
2. Reuse the project's equivalents of a master plan, backlog, sprint records and estimate tracker. If none exist, add a planning folder with a refinement guide, a backlog with a current sprint summary, a card template, a sprint decision register and an estimate log. Use the project's naming and tooling. An issue tracker can own the cards. Link to it by stable ID and keep only the planning information needed locally.
3. Give the display rules one authoritative home. Link it from each active agent guide, the planning checklist and the post-merge workflow. Tell future agents to reread the complete display rules before presenting. Include a small worked example and an executable check using existing test tools. Keep the example separate from live records. Make setup safe to repeat.
4. Explain how to request refinement, see the entire result, reply by ID and recover after an interruption. Use the same register if a Decisions and Improvements process already exists. Keep this setup within your authority. Get permission for any required external write or destructive change that is not already authorized.

## When to run

Run on request and after notification that the preceding sprint merged. Also offer refinement when goals change, a major feature needs scoping, debt builds up or items go three sprints without review. A minor reprioritization can wait for planning when the backlog is current. Use the project's equivalent planning cycle if it has no sprints.

The coding team investigates, recommends and records. The Product Owner sets business priorities and chooses scope. Route technical, security or release exceptions to the authorized role. Continue independent work while waiting. Honor an explicit stop or pause immediately. Record where to resume and any outstanding answers.

## Reconcile the sources before showing candidates

\- After a merge, verify the merged revision and follow the project's branch and closeout policy first. Preserve live evidence and work in progress. If the project retires temporary sprint files, confirm old scratch was cleared safely.\
\- Read every page of open issues and dependency updates, including unlabeled work. Separate issues from pull requests. Reconcile each with the backlog, master plan, prior decisions, delivery history and unfinished components. A task that records a decision may leave the underlying work open.\
\- Verify delivery against acceptance criteria before closing an issue as completed. Move delivered cards out of current candidates and retain the date, evidence and disposition. Update the last completed sprint. Cross-check all ID prefixes in both directions. Keep a partly delivered card open. Turn its unmet criteria into one carrier entry with those criteria as its scope, its own estimate and a link to the card. Place the carrier directly after the card and close the card when the carrier lands. Investigate conflicting states, missing links and duplicate tasks. Preserve aliases when consolidating.\
\- Represent every open issue once or record an explicit deferral with reason. For each always-included update or finding, record package, proposed version, affected files, compatibility and security evidence. Take the newest version the internal registry serves that includes the proposed one and record the version resolved. Apply existing deadlines, the age limit and registry policy. Carry each unresolved component with owner, blocker, retry trigger and release condition. Report zero updates explicitly when verified.\
\- If a required page fails, a source is unreadable or a mismatch remains, report the evidence and resolve it before presenting candidates. Distinguish an unavailable tracker from a project that uses only local records. Never assume an empty result. For a genuinely empty backlog, report zero and ask about the next outcome.\
\- Before the recommendation, report the reconciliation result, counts closed, open issues reconciled, always-included items with their age and master plan status. Give totals by priority, blocked count and stale count. Explain corrections, gaps and intentionally excluded work. Derive all counts from the reconciled records.

## Prepare each card

Use the existing ID scheme. Otherwise assign the next unused F-number after checking current and archived records. An issue without a card can use Issue #N. Preserve IDs when renaming. Capture new ideas with ID, title, date, source, outcome, status and provisional priority. Use Needs Refinement for distant work more than three sprints out. Keep it visible.

For a full card, store these fields even if the on-screen version is shorter. Never leave a required field blank. Leave out a conditional field that does not apply.

\- Required: ID, title, status (a readiness state below), priority, estimate with its task kind, phase or target, platform or area, issue link, source (who asked, when and where), last reviewed (sprint and date) and depends on (prerequisite IDs only; list related work separately).\
\- Summary: what happens today, the desired outcome and who benefits, in two or three sentences. Link dated evidence and mark each figure measured or estimated.\
\- Scope and acceptance: measurable results for success, failure, compatibility and boundaries, and what is out of scope. Name required research, real inputs, downstream consumers, variants, tests and manual evidence.\
\- Only for a rule change: find every spelling and location, including templates and automation. Identify the governing architecture decision and handle an approved amendment before changing dependent instructions. Include expected installed or adopted behavior where relevant. For a legacy requirement, verify the original behavior and link a matching record.\
\- Only for a defect: restate the ask. Trace process, backlog, sprint card, design, agent instructions, development, testing, returned evidence and independent review. Name the first preventable stage, cause, missed safeguard and later detection check. Address prevention first within scope. Link any separate approval needed. Verify the original fix and a distinct prevention case separately.\
\- Only for a high-risk item: the risk, its mitigation and the small investigation that would settle it.

Leave planning choices to planning: the capability level or agent type, the task owner and the planned minutes are set when a sprint takes the item in. Express confidence as the estimate's range. Summary and Source carry the beneficiary, the opening date and the requester, so they are not separate fields.

Mark Ready only with clear value and boundaries, measurable acceptance, identified research and consumers, appropriate evidence, an estimate, priority and a feasible dependency plan. Otherwise use Needs Clarification, Needs Research, Blocked, Too Large or Needs Refinement. State the missing input and next action. HOLD means intentional deferral. Record the reason, owner and release trigger. A blocked item can remain active.

## Rank and estimate

\- Apply the owner's placement rules before priority order. The owner keeps a short numbered list, each rule with its owner and date, reviewed at retrospective. Defaults: 1 committed by the owner for this sprint, 2 always-included classes, 3 prerequisites before dependents, 4 remaining work beside its open card, 5 periodic reviews shown with the last-run date and overdue trigger. Name the rule on each item it moved. Without a rule, priority order stands.\
\- The owner names the always-included classes. Default: dependency-bot updates and security findings at or above the repository's severity threshold. Show them as their own Recommendation group marked "not scored". They take no place in the ranked list. Set an age limit in planning cycles and check it mechanically. Carry a finding with no fix as a waiver item with a recurring removal check.\
\- Use the owner's priorities, release obligations, user impact, urgency, effort and risk. A value score divided by effort and risk can break ties when scales are defined. Never let a score override a required control. Propose a small investigation for a high-risk unknown.\
\- Rank active items by ascending numeric priority, leaving gaps of 10. Use gaps of 2 for items that fit together. Place prerequisites before dependents across phases. Keep the recorded priorities visible and explain departures. For a missing prerequisite, a cycle or a held prerequisite, mark the dependent blocked. Resolve the conflict before recommending the work. Never silently promote a held item.\
\- For each recommended item with evidence older than three planning periods or a dependency on an outside platform, vendor or party, re-run the evidence (does the problem still reproduce, is it already fixed) and check feasibility. Record "Premise verified <date>: <how>" or the finding in Readiness. A failed premise moves the item to Needs Clarification or shrinks it to a verification task before the owner chooses. Give each option that depends on another party a Feasible note.\
\- Estimate from task-kind anchors that the team adjusts itself. Keep one table with a row per task kind: its measured factors (actual over the planned midpoint, with sprint and item) and its current band. An estimate covers developing the item, its tests and one run of them; review passes, fix rounds, full-suite runs, attended steps and validation are separate planning lines. At each retrospective, without asking the owner, recompute every kind that gained a measurement: the median actual of its last five measurements times about 0.8 to 1.4, rounded to 5 minutes. A kind with fewer than three measurements moves at most halfway toward the new value. A new kind gets a planner's band marked "not measured". Report the changes at the retrospective. Ask the owner only to add or remove a component of what an estimate covers. In the Recommendation, compare the sprint's base estimate with the previous sprint's measured base on the same basis. Keep active effort separate from elapsed time and count overlapping waits once.\
\- Revisit items untouched for three sprints. Identify obsolete or superseded work and candidates dormant for six sprints. Record the owner's disposition and reason before archiving. Limit the recommendation to work that fits the goal and available capacity. Keep every other open item in the display.

## Handle Decisions, Requests and scope replies

Use the repository's Decisions and Improvements method for every question, Decision, Assumption, Improvement and Request in refinement. It owns the IDs, register, templates, option letters, value comparison, Feasible notes, reply forms, "Read as" echo and resume display. Add only these rules.

\- End the Recommendation with "Decisions needed at planning", naming every open Decision, Assumption and unresolved condition that affects the proposed scope. Separate scope selection from approval to implement a finished plan.\
\- At the end of the display, show open Decisions and Improvements, then Requests rN beside them, each in full. After a restart, a context loss or a partial reply, show open refinement items in the resume display under "Blocks now" and "Blocks later".\
\- Accept numbered scope replies such as "approve 1-13", "all but 6", "1-10 and 12" or "all as recommended". A number selects every card in that execution group.\
\- When the owner pastes lines instead, a line that matches the first characters of an item's displayed text selects the whole item. A shortened copy is not an omission. Only pasted text that does not match the item's text is directional text. Record it verbatim and apply it as an instruction. Ask only if it is ambiguous or a line matches more than one item. An item that no pasted line matches becomes a Y/N Assumption before planning. Start the reply with the reading, for example "Scope read as: groups 1 to 3; F-21 with the added direction 'start with the viewer role'".\
\- Include an item the owner requests after the Recommendation automatically, without a Decision, unless the request asks for one. Give it the placement rule "owner request", an estimate and a delta line for information: "Base was X, now Y; capacity Z; over by W at the high end". Keep the scope's change history in the refinement record. Raise a make-room Decision naming the lowest-priority items that could move out only when the request asks for one or a binding rule, such as a hard capacity cap set by the owner, requires it.

If the repository has no Decisions method yet, use these essentials. Give one item per independent choice, numbered dN, iN and rN separately per planning period and saved before display. Put the recommendation and its reason directly below the title, or say why none applies. Offer fixed letters: a now and b in the backlog for the best approach, c and d for the second, e through i for other choices, j to measure first, k to skip and track, l to skip without follow-up. A Request offers no options and never asks for a secret value. Silence grants no approval. After a partial reply, show every open item again in full.

## Display the complete refinement

Show the result in chat and always save the same complete display to a file. Put a clickable full file URL to that file in the status line before the display: the absolute native path with its file URI for local readers, or a stable repository URL for remote readers. Only narrow scope when explicitly requested for this session. For a request such as "next 10", show that many if available and say how many were omitted. For long outputs, continue in consecutive messages without dropping detail. Keep complete cards and choices together.

1. **Recommendation.** Lead with why these items now, their total development estimate versus the prior sprint on the same basis and fit to capacity. Label missing history. Number execution groups only. Put always-included items first in their own group marked "not scored". Give each group a reason and indent one bullet per card with ID, title, description, value, estimate, platform, readiness and priority. Name the placement rule on each card it moved and the card each carrier finishes. End with two left-aligned bullets for departures from past direction and decisions needed at planning, including every unresolved condition.
2. **All backlog items.** Show one unnumbered bullet per active item in dependency-adjusted priority order. Give ID, title, estimate, platform and readiness. Mark always-included items not scored, name the rule on each moved item and place each carrier directly after its card. Follow with HOLD items under their own heading, each with its reason.
3. **Details.** Give each active item a level-four heading and the nine separate fields below, in summary order. Then do the same for every held item under HOLD details. Keep acceptance criteria and dependencies complete. For a partly delivered card, list its met criteria and point to the carrier, whose own fields carry the remaining ones. State the blocker and any premise check in Readiness. End with open Decisions, Improvements and Requests in full, shown as the Decisions method requires. The Summary and Scope / Acceptance must let a person outside the coding team recall what the item is about, decide whether to include it and confirm its priority.

Use level-three section headings with one blank line between sections and none inside. Use a literal ASCII hyphen followed by one space (`- `) for every list marker, including indented recommendations, detail fields, options, Pros, Cons and replies. Keep the execution group numbers. Indent each recommended card by three spaces and each Pros or Cons line by two. Trim trailing spaces only.

On Markdown surfaces, put the full on-screen refinement, including any Decisions, Improvements and Requests, in a fenced plain-text block labeled `text` as shown below. For a multi-message display, close and reopen the block at a complete item boundary. On plain-text surfaces, send the contents directly. Ordinary Markdown lists can display round bullets even when the source uses hyphens. Optional aligned plain-text tables may supplement the lists. Omit borders and divider rows. Keep clickable links outside the block in the preceding status. For files named on screen, verify the file and show the full native path in code as the link text with its encoded file URI. Use HTTPS for web links and relative paths in stored records.

Send the reconciliation status, with the full file URL, before presenting candidates. Start the candidate display with the recommendation. Keep any incomplete inventory warning explicit. When a source cannot be reached, prepare the verified subset for recovery and continue other work without presenting it as the full backlog.

## Worked display for a fictional export service

Use this as a test fixture. The sample has a dependency bot and no issue tracker. The file path is a placeholder, so the file check does not apply here.

Saved the complete display below to [`C:\path\to\example-repo\planning\SPRINT_5_REFINEMENT.md`](file:///C:/path/to/example-repo/planning/SPRINT_5_REFINEMENT.md).

~~~text
### Reconciliation
Local plan current. One dependency update, age 1 of 2 planning cycles. Five open cards: priorities 10, 12 and 14, one carrier and one HOLD. F-19 is partly delivered. Zero stale, one blocked. No issues closed. No tracker configured.
Placement rules (product owner, May 2): 1 owner commitment, 2 always included, 3 prerequisites first, 4 remaining work beside its card, 5 periodic reviews.

### Recommendation
Fix the library flaw and prevent unsafe exports before adding downloads. Plan 100 development minutes, 10 of them not scored, against 90 last sprint and 110 available.
1. Always included, not scored.
   - D-3. Update csv-writer to 4.2.3, proposed 4.2.1, registry resolved 4.2.3, removes a formula injection flaw, ~10m, API, Ready, rule 2
2. Establish which records a user can export.
   - F-21. Filter export rows, apply permissions to prevent disclosure, ~45m, API, Ready, 10
3. Offer downloads once filtering is in place.
   - F-24. Download CSV, export the permitted rows to save manual copying, ~30m, Web, Ready after F-21 and d1, 12
4. Finish the audit trail F-19 started.
   - F-30. Finish F-19 audit retention, keep export logs 90 days for auditors, ~15m, API, Ready, recorded 40, carrier for F-19, rule 4
- Departs from: None.
- Decisions needed at planning: d1 sets the roles F-24 serves. r1 concerns held work only.

### All backlog items
- D-3. Update csv-writer to 4.2.3, ~10m, API, Ready, not scored, rule 2
- F-21. Filter export rows, ~45m, API, Ready
- F-24. Download CSV, ~30m, Web, Ready after F-21 and d1
- F-19. Audit export requests, API, partly delivered, closes when F-30 lands
- F-30. Finish F-19 audit retention, ~15m, API, Ready, rule 4

### HOLD items
- F-28. Translate download help, ~20m, Docs, waiting for a translation date

### Details
#### D-3. Update csv-writer to 4.2.3
- Priority: Not scored, always included (rule 2)
- Estimate: ~10m
- Phase: Maintenance
- Platform: API
- Issue: None
- Summary: Remove a known formula injection flaw from the library that writes export files.
- Scope / Acceptance: Install 4.2.3, the newest version the internal registry serves that includes the proposed 4.2.1. Existing export tests pass.
- Depends on: None
- Readiness: Ready. Age 1 of 2 planning cycles.
#### F-21. Filter export rows
- Priority: 10
- Estimate: ~45m
- Phase: Access
- Platform: API
- Issue: None
- Summary: Protect records outside the user's permissions.
- Scope / Acceptance: Return only permitted rows. Return zero rows when no records are permitted.
- Depends on: None
- Readiness: Ready. Premise verified May 2: a viewer account still exports restricted rows.
#### F-24. Download CSV
- Priority: 12
- Estimate: ~30m
- Phase: Export
- Platform: Web
- Issue: None
- Summary: Let users download permitted rows without manual copying.
- Scope / Acceptance: Download the filtered rows once with headers for the roles d1 names. Show an empty state when no rows qualify.
- Depends on: F-21 filtering
- Readiness: Ready after F-21 and d1
#### F-19. Audit export requests
- Priority: 14
- Estimate: Delivered except F-30
- Phase: Access
- Platform: API
- Issue: None
- Summary: Let auditors see who exported which records.
- Scope / Acceptance: Met: each export logs the user, time and row count. Remaining, in F-30: keep the logs 90 days.
- Depends on: F-30
- Readiness: Partly delivered. Closes when F-30 lands.
#### F-30. Finish F-19 audit retention
- Priority: 40, placed after F-19 by rule 4
- Estimate: ~15m
- Phase: Access
- Platform: API
- Issue: None
- Summary: Keep the export logs F-19 records long enough for a quarterly audit.
- Scope / Acceptance: Keep each export log 90 days, then delete it. A log 89 days old remains.
- Depends on: F-19 logging, delivered
- Readiness: Ready

### HOLD details
#### F-28. Translate download help
- Priority: HOLD
- Estimate: ~20m
- Phase: Release
- Platform: Docs
- Issue: None
- Summary: Give French readers accurate download instructions.
- Scope / Acceptance: Publish the reviewed translation with a working download example.
- Depends on: F-24 and a confirmed translation date
- Readiness: Blocked until the translation date is confirmed. r1 asks the documentation lead.

### Decisions
#### d1. Which roles may download CSV files?
No recommendation applies. The access policy names export roles but not download roles.
- F-24 needs the roles for its acceptance tests. D-3, F-21 and F-30 can proceed through planning.
#### Options
- e. Name the roles in a short written answer.
- k. Track this with the product owner at planning. F-24 waits.
- l. Skip this question without follow-up. F-24 leaves this sprint.
- Reply d1.e with the roles, d1.k or d1.l.

### Requests
#### r1. Confirm the translation date in the release calendar
Only the documentation lead can book the translator.
- Action. Book the French translation and enter its date in the release calendar.
- Who. The documentation lead.
- What waits. F-28 only. All other items continue.
- Verify. The agent reads the date from the calendar and shows F-28 for the owner's release decision at the next refinement.
- Follow up. At the next release meeting if not done.
- Reply r1 done, or a short status.

### Scope reply
- Reply by group number, for example approve 1-4, all but 3, 1-2 and 4, or all as recommended. Pasted lines also work.
~~~

Suppose the owner pastes these three lines.

~~~text
D-3. Update csv-wri
F-21. Filter export rows, ~45m, API, Ready, start with the viewer role
F-24. Download CSV
~~~

The next message starts with the reading. The first and third lines are prefix matches. Only the end of the second line is direction. No line matches F-30.

~~~text
Scope read as: D-3, F-21 and F-24; F-21 with the added direction "start with the viewer role".

### Decisions
#### d2. Assumption: leave F-30 out of this sprint?
- Y. Plan D-3, F-21 and F-24, 85 minutes. F-30 stays beside F-19 in the backlog.
- N. Add F-30, 15 minutes. F-19 closes when it lands.
- Reply d2 Y or d2 N.
[d1 and r1 follow in full.]
~~~

## Verify and hand off

\- Reconcile the complete set of open IDs against the summaries and then the detail headings in both directions. Verify unique IDs within and across groups, order, matching fields, HOLD membership, prerequisite order, recommendation totals and register links. Verify that the saved file equals the chat display and the status line links to it. Verify that each moved item names its rule, always-included items form their own not scored group within the age limit with the resolved version recorded, and each carrier sits directly after its open card. Check the rendered text for literal hyphens, including nested lines, and reject round bullets or extra blank lines. Verify that a non-coding reader can explain each item and judge its priority from the summary and acceptance criteria.\
\- Prove the checks catch a missing issue page, delivered card still active, duplicate ID with matching details, missing field, swapped prerequisite, moved HOLD heading, broken register link, file-only response, saved file that differs from the chat, moved item with no rule, scored or overdue always-included item and carrier away from its card. Prove the scope reading: a shortened pasted line selects the whole item, only non-matching text is recorded as direction, an item absent from the paste becomes an Assumption, and a late addition is included with a delta line and no Decision unless asked. Accept distinct new cards, renamed IDs and changed priorities. Use role and position to construct tests so valid edits keep working. Report which checks require a person.\
\- Record the owner's selections with the "Scope read as" line, late additions with their delta lines, departures, deferrals, outstanding components and next actions. Update the authoritative backlog and linked tracker within scope. Preserve closure evidence. At planning, remeasure each selected claim and append a dated result and source to the backlog before creating the sprint card. Carry its scope, criteria, dependencies and tests forward. Obtain plan approval through the local workflow before executing sprint work. Feed measured actuals back into future estimates.\
\- Return the changed locations, evidence, checks run, failures, remaining uncertainties and how to request the next session. Run the first refinement with real authorized data if reconciliation succeeds. Keep this handoff before the displayed recommendation so the owner's choices remain last.

## Additional recommendations to evaluate with the coding team

Treat these as proposals. Evaluate long-term value before making them policy.

\- Generate the summary and detail views from one set of records. Compare them against an independently collected source inventory. A missing candidate can otherwise disappear from both views.\
\- For each disputed priority, explain which higher-value item would move out, who bears the delay and the cheapest reversible alternative. Ask only when that trade-off needs a person.\
\- At the next retrospective, compare missed work, reopened decisions and time spent preparing refinement. Retire fields that add cost without changing a decision or protecting a requirement. Keep required evidence intact.

## End of prompt
