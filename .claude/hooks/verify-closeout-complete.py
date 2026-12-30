"""Stop hook: block a turn that CLAIMS sprint close-out is complete while close-out artifacts are stale or missing.

Python port of verify-closeout-complete.ps1 (F327, Sprint 84; ADR-0051, F321 layer). Same interface:
exit 0 allow, exit 2 block (stderr to Claude), bypass = a branch name containing `allow_stop_hook_bypass`,
test overrides in the payload (`branch_override`, `repo_override`, `dirty_zero_files_override`,
`skip_git_checks`). Every check keeps its number and message text (3a, 3a-1, 3a-2, 3d, 3e, 3d-2, 3d-3,
3b, 3b-2, 3c); SPRINT_CHECKLIST.md and CLAUDE.md cite them. Check 3d-4 (card-line results, Sprint 85 retro i5) and
check 3d-5 (own-diff result on cards added after 5.1.2, F380 Sprint 88) were added after the port.

Port rules (R-4): parsing is carried over exactly, not improved.
  - Markdown is read as BYTES and decoded utf-8-sig, so CR and CRLF survive (Python's text mode would turn
    CRLF into LF and hide the carriage return the PowerShell regexes saw).
  - PowerShell `-match` is case-insensitive, so every pattern that used it (or an inline `(?i)`) gets
    re.IGNORECASE here; the inline `(?i)` is a flag, because Python 3.11 rejects one that is not at the start.
  - Check 3d-2 reads the FIRST line of the 7.7.1 bullet only through the same regex the PowerShell used.

Fail-open and failure rules (R-3, R-6):
  - `git` and `gh` go through common.git and common.gh, which never raise. A missing or slow gh skips the
    GitHub check, exactly as the PowerShell `catch { }` did.
  - Every git and gh call shares one time budget (HOOK_BUDGET_SECONDS). A call with no time left is not
    made; its check adds a "did not run" notice (Sprint 84 retro q4). A watchdog ends the hook at
    HARD_STOP_SECONDS with a visible "close-out NOT verified" hook error, whatever its child processes do,
    so Claude Code (20 seconds in settings.json) never stops it silently.
  - Nothing else is swallowed. An unexpected exception reaches hooklib.run, which prints a one-line
    "internal error" notice and exits 1 (a visible hook error, the action is not silently passed).

Tests: .claude/hooks/test-cases/closeout/ (run-test-cases.py) and .claude/hooks/tests/test_pylib.py.
"""
import json
import os
import re
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib"))
import common  # noqa: E402
import hooklib  # noqa: E402
import task_clock  # noqa: E402
from pathlib import Path  # noqa: E402

I = re.IGNORECASE
M = re.MULTILINE

# ----- Gate 2: close-out claim patterns (PowerShell -match: case-insensitive) --------------------------
CLAIM_PATTERNS = [re.compile(p, I) for p in (
    r"\b(the\s+)?(sprint|phase\s*7|close[- ]?out|post[- ]?merge)\s+(work\s+|process\s+)?(is|was)\s+(now\s+)?(fully\s+|genuinely\s+)?(complete|closed|done|finished)\b",
    r"\bclose[- ]?out\b[^.\n]{0,40}\b(is|was)\s+(now\s+)?(complete|done|finished)\b",
    r"\ball\s+(the\s+)?(post[- ]?merge|checklist|close[- ]?out)\s+(items|steps)\b[^.\n]{0,40}\b(are\s+)?(now\s+)?(complete|done)\b",
    r"\beverything\s+(through|in)\s+the\s+(post[- ]?merge|checklist)\b",
    r"\bready\s+for\s+(the\s+)?next\s+sprint\b",
    r"\bsprint\s+\d+\s+is\s+(fully\s+)?(closed|complete)\b",
)]
MID_SPRINT_PATTERNS = [re.compile(p, I) for p in (
    r"\b(task|tier)\s+\d+\b[^.\n]{0,40}\b(blocked|in progress|not started|remaining|pending)\b",
    r"\bstopping criterion\s*\d",
    r"\b(is|remains)\s+blocked\b",
    r"\bsprint\s+status\b",
    r"\bstill\s+(executing|in\s+flight|running)\b",
)]

BRANCH_BYPASS = re.compile(r"allow_stop_hook_bypass", I)
SPRINT_BRANCH = re.compile(r"^feature/\d+_Sprint_(\d+)", I)
FIXTURE_CWD = re.compile(r"[\\/]test-cases[\\/]fixtures[\\/]", I)

EVIDENCE = (
    ("5.1.2 F-PRECHECK record", re.compile(r"F-PRECHECK", I)),
    ("5.1.5 WinWright sweep artifact", re.compile(r"WinWright[\s\S]{0,200}?sweep|sweep[\s\S]{0,200}?WinWright", I)),
)
SWEEP_HEAD = re.compile(r"^[\s>*_`-]*sweep-head:[\s`*_]*([0-9a-f]{7,40})\b", I | M)
FINAL_REVIEWS = re.compile(r"^\s*-\s*\**\s*7\.7\.1\b[^:\r\n]*\**\s*:\s*(.*)$", I | M)
PENDING_VALUE = re.compile(r"^[\s*_`]*PENDING", I)
IMPROVEMENT_REVIEW = re.compile(r"improvement review", I)
EXECUTED_BY = re.compile(r"^\s*(?:-\s*)?\*\*Executed-by\*\*(.*)$", I | M)
EXECUTED_BY_MINUTES = re.compile(r"(~\s*\d+\s*m\b|\d+\s*(min|mins|minutes)\b)", I)
EXECUTED_BY_PLACEHOLDER = re.compile(r"^(PENDING|TBD|TODO)$", I)
TASK_CARD = re.compile(r"^#{2,3}\s+Task\s+\S+\s+--", I | M)


# ----- helpers -----------------------------------------------------------------------------------------
def read_markdown(path: str) -> str:
    """File text as the PowerShell Get-Content -Raw saw it: BOM removed, line endings untouched."""
    with open(path, "rb") as handle:
        return handle.read().decode("utf-8-sig", errors="replace")


def _truthy(value) -> bool:
    """PowerShell truthiness of a JSON value: null, empty string, 0, false and an empty list are false."""
    if isinstance(value, (list, dict, str)):
        return len(value) > 0
    return bool(value)


def _eq_true(value) -> bool:
    """PowerShell `$x -eq $true`: true for JSON true, the number 1 and the text 'true' (any case)."""
    if value is True:
        return True
    if isinstance(value, (int, float)) and not isinstance(value, bool):
        return value == 1
    if isinstance(value, str):
        return value.lower() == "true"
    return False


def _ps_int(value) -> int:
    """PowerShell `[int]$x`: null is 0; text is parsed; garbage raises ValueError (the PowerShell cast threw)."""
    if value is None:
        return 0
    if isinstance(value, bool):
        return int(value)
    if isinstance(value, int):
        return value
    if isinstance(value, float):
        return round(value)
    if isinstance(value, str):
        text = value.strip()
        try:
            return int(text)
        except ValueError:
            return round(float(text))
    raise ValueError(f"cannot convert {type(value).__name__} to int")


GIT_BAD_REVISION = 128
"""git's exit code for 'fatal: bad revision' (an unknown commit). common.git returns 1 for a git it could
not launch or that timed out, so 128 means the REPO answered "no such commit", not "git is broken"."""


def load_plan(cwd: str, sprint_num: int, violations: list):
    """The sprint plan text, or None after recording a violation once (checks 3d, 3d-2 and 3d-3 share it).

    Sprint 84 7.7.1: callers run only for an APPROVED plan, and an approved plan with no file used to pass
    all three checks in silence. The missing file is itself the violation."""
    plan_path = os.path.join(cwd, f"docs/sprints/SPRINT_{sprint_num}_PLAN.md")
    if os.path.exists(plan_path):
        return read_markdown(plan_path)
    message = (f"docs/sprints/SPRINT_{sprint_num}_PLAN.md is MISSING although sprint_status.json says the plan is "
               "approved, so checks 3d (Phase 5 evidence), 3d-2 (7.7.1 reviews), 3d-3 (Executed-by) and 3d-4 (card-line "
               "results) cannot run. "
               "Restore the plan file (it is the record those checks read).")
    if message not in violations:
        violations.append(message)
    return None


def _sprint_of(status):
    sprint = status.get("current_sprint") if isinstance(status, dict) else None
    return sprint if isinstance(sprint, dict) else None


def _plan_approved(status) -> bool:
    sprint = _sprint_of(status)
    return sprint is not None and _eq_true(sprint.get("plan_approved"))


def last_message(payload: dict) -> str:
    if _truthy(payload.get("last_assistant_message")):
        return str(payload["last_assistant_message"])
    messages = payload.get("messages")
    if _truthy(messages) and isinstance(messages, list):
        assistant = [m for m in messages if isinstance(m, dict) and m.get("role") == "assistant"]
        if assistant:
            content = assistant[-1].get("content")
            return "" if content is None else str(content)
    return ""


def claims_closeout(message: str) -> bool:
    if not any(p.search(message) for p in CLAIM_PATTERNS):
        return False
    return not any(p.search(message) for p in MID_SPRINT_PATTERNS)


def _status_age_days(text: str):
    """Days since `_last_updated`, or None when the text is not a date (the PowerShell skipped it)."""
    try:
        parsed = common.parse_utc(text)
    except ValueError:
        try:
            return (datetime.now() - datetime.strptime(str(text).strip(), "%Y-%m-%d")).total_seconds() / 86400
        except ValueError:
            return None
    if re.search(r"(Z|[+-]\d{2}(:?\d{2})?)\s*$", str(text), I):
        return (common.utc_now() - parsed).total_seconds() / 86400
    # No offset: the PowerShell [datetime] cast read it as LOCAL time.
    local = parsed.replace(tzinfo=None).astimezone()
    return (common.utc_now() - local).total_seconds() / 86400


# ----- the checks --------------------------------------------------------------------------------------
def check_status(cwd: str, sprint_num: int, violations: list):
    """3a: sprint_status.json currency. Returns the parsed status (None when missing or invalid)."""
    status_path = os.path.join(cwd, ".claude/sprint_status.json")
    if not os.path.exists(status_path):
        violations.append(".claude/sprint_status.json is MISSING (SPRINT_CHECKLIST.md Phase 7.7 requires it).")
        return None
    status = None
    try:
        status = json.loads(read_markdown(status_path))
    except (OSError, ValueError):
        violations.append(".claude/sprint_status.json is not valid JSON.")
        return None
    try:
        sprint = _sprint_of(status)
        raw_number = sprint.get("number") if sprint else None
        try:
            status_sprint = _ps_int(raw_number)
        except (ValueError, TypeError, OverflowError):
            # Sprint 84 7.7.1: valid JSON with a number that is not a number. Do not call it invalid JSON.
            violations.append(
                f".claude/sprint_status.json current_sprint.number is {raw_number!r}, which is not a whole number "
                f"(the branch is Sprint {sprint_num}) -- the file is wrong or stale.")
            status_sprint = sprint_num
        if status_sprint != sprint_num:
            violations.append(
                f".claude/sprint_status.json current_sprint.number is {status_sprint} but the branch is Sprint {sprint_num} "
                "-- the file is stale. It is the state-restore file after context compaction, so a stale copy actively "
                "misleads the next session.")
        # PR #418 review: a checked-in test fixture hardcodes a date and ages past 30 days on the calendar alone,
        # so only a LIVE status file can be stale.
        is_fixture = bool(FIXTURE_CWD.search(cwd))
        last_updated = status.get("_last_updated") if isinstance(status, dict) else None
        if _truthy(last_updated) and not is_fixture:
            age = _status_age_days(str(last_updated))
            if age is not None and age > 30:
                violations.append(f".claude/sprint_status.json _last_updated is {age:,.0f} days old.")
    except (OSError, ValueError, TypeError) as exc:
        violations.append(f".claude/sprint_status.json could not be checked ({type(exc).__name__}: {exc}).")
    return status if isinstance(status, dict) else None


def check_pr_recorded(status, sprint_num: int, violations: list):
    """3a-1: the sprint PR exists once the plan is approved (Phase 3.3.1 deliverable)."""
    if status is None or not _plan_approved(status):
        return
    pr_num = _sprint_of(status).get("pr_number")
    if pr_num is None or str(pr_num) == "":
        violations.append(
            f"No pull request recorded for Sprint {sprint_num} (.claude/sprint_status.json current_sprint.pr_number is null) "
            "even though plan_approved is true. Phase 3.3.1 requires a DRAFT PR created at plan approval, in parallel with "
            "the first execution task. Create it (gh pr create --draft --base develop) and record pr_number / pr_url. "
            "Keep it a DRAFT until the 7.7.5 final gate (after the 7.7.1 reviews, the retrospective and the improvement review).")


def check_zero_files(payload: dict, cwd: str, violations: list):
    """3a-2: uncommitted non-coding-agent working files (0*.txt / 0*.md at the repo root)."""
    items = None
    override = payload.get("dirty_zero_files_override")
    if override is not None:
        text = str(override)
        items = [text] if text.strip() else None
    else:
        code, out = _git("status", "--porcelain", "--", "0*", cwd=cwd)
        if code != 0:
            # Sprint 84 7.7.1: a failed `git status` was read as "no uncommitted files". Still fails open, visibly.
            hooklib.notice(f"check 3a-2 did not run: git status {_exit_words(code)}")
        lines = [line for line in out.splitlines() if line]
        items = lines or None
    if items:
        names = ", ".join(re.sub(r"^..\s*", "", item).strip() for item in items)
        violations.append(
            f"Uncommitted non-coding-agent working file(s) at repo root: {names}. These are Harold's 0* working documents "
            "and are expected to be committed (they have been, every sprint). Stage and commit them -- do NOT read them "
            "(the deny-list blocks it), so use a neutral message rather than paraphrasing content you cannot see.")


def check_phase5_evidence(payload: dict, status, cwd: str, sprint_num: int, violations: list):
    """3d (Sprint 63+): Phase 5 evidence markers in the plan; 3e: sweep-head versus later lib/ui commits."""
    if not (sprint_num >= 63 and status is not None and _plan_approved(status)):
        return
    plan_text = load_plan(cwd, sprint_num, violations)
    if plan_text is None:
        return
    for name, pattern in EVIDENCE:
        if not pattern.search(plan_text):
            violations.append(
                f"Phase 5 evidence missing from SPRINT_{sprint_num}_PLAN.md: no {name}. SPRINT_CHECKLIST.md Phase 5 requires "
                "all three BEFORE Manual Validation; a close-out claim with any of them absent means Phase 5 was skipped, "
                "not finished (Sprint 62 escape: the post-hoc review then found a real bug after Harold had already validated).")

    if _truthy(payload.get("skip_git_checks")):
        return
    match = SWEEP_HEAD.search(plan_text)
    if match:
        sweep_head = match.group(1)
        code, newer_ui = _git("log", "--oneline", f"{sweep_head}..HEAD", "--", "mobile-app/lib/ui", cwd=cwd)
        lines = [line for line in newer_ui.splitlines() if line]
        if code == GIT_BAD_REVISION:
            # Sprint 84 7.7.1: a typo'd or rebased-away hash made `git log` fail and the check passed in silence.
            violations.append(
                f"The WinWright sweep artifact records sweep-head: {sweep_head}, which is not a commit in this repo "
                f"(git log exit {code}). Re-run the sweep at HEAD and record the real commit, so close-out can prove "
                "the sweep covered the FINAL UI (a rebase or a typo leaves a hash that no longer exists).")
        elif code != 0:
            hooklib.notice(f"check 3e did not run: git log {_exit_words(code)}")
        elif lines:
            violations.append(
                f"The WinWright sweep artifact records sweep-head: {sweep_head}, but lib/ui commits exist AFTER it: "
                f"{len(lines)} commit(s). The sweep proved an OLDER UI; re-run it at HEAD and update sweep-head (this is the "
                "Sprint 61 F169 rot class -- a UI change shipped after the last sweep).")
    else:
        code, ui_changed = _git("diff", "--name-only", "origin/develop...HEAD", "--", "mobile-app/lib/ui", cwd=cwd)
        if code != 0:
            code, ui_changed = _git("diff", "--name-only", "develop...HEAD", "--", "mobile-app/lib/ui", cwd=cwd)
            if code != 0:
                # Sprint 84 7.7.1: both diffs failed, so "no UI change" was an assumption, not a result.
                hooklib.notice(f"check 3e did not run: git diff against origin/develop and develop failed ({_exit_words(code)})")
        if code == 0 and ui_changed.strip():
            violations.append(
                f"This sprint changed mobile-app/lib/ui but SPRINT_{sprint_num}_PLAN.md's sweep artifact records no "
                "'sweep-head: <hash>' line. Record the commit the sweep ran at so close-out can prove the sweep covered the "
                "FINAL UI (Sprint 62 retro IMP-2).")


def check_final_reviews(status, cwd: str, sprint_num: int, violations: list):
    """3d-2 (Sprint 77+): the 7.7.1 final code reviews bullet carries evidence (first line only)."""
    if not (sprint_num >= 77 and status is not None and _plan_approved(status)):
        return
    plan_text = load_plan(cwd, sprint_num, violations)
    if plan_text is None:
        return
    match = FINAL_REVIEWS.search(plan_text)
    if not match:
        violations.append(
            f"SPRINT_{sprint_num}_PLAN.md has no '- **7.7.1 final code reviews**: <evidence>' line. Phase 7.7.1 runs BOTH "
            "final reviews (Copilot requested by hand + pr-review-toolkit code-reviewer and silent-failure-hunter) as soon "
            "as Manual Validation is complete, before the retrospective -- and their findings must be dispositioned before "
            "the PR is announced ready (SPRINT_EXECUTION_WORKFLOW.md 7.7.1).")
        return
    value = match.group(1).strip()
    if not value.strip() or PENDING_VALUE.search(value):
        violations.append(
            f"SPRINT_{sprint_num}_PLAN.md's 7.7.1 final code reviews marker reads '{value}'. Run both final reviews "
            "(Copilot + pr-review-toolkit) now, disposition every finding, and record the evidence on that line "
            "(SPRINT_EXECUTION_WORKFLOW.md 7.7.1).")
    elif sprint_num >= 81 and not IMPROVEMENT_REVIEW.search(value):
        violations.append(
            f"SPRINT_{sprint_num}_PLAN.md's 7.7.1 final code reviews line does not record the improvement review. After the "
            "retrospective improvements are pushed, run pr-review-toolkit code-reviewer + silent-failure-hunter on ONLY "
            "those commits and add 'improvement review <result>' (or 'improvement review: no improvement commits') to that "
            "line. One pass only: fix findings under 4 code files and 600 lines, file larger ones for the next sprint "
            "(SPRINT_EXECUTION_WORKFLOW.md 7.7.1).")


def check_executed_by(status, cwd: str, sprint_num: int, violations: list):
    """3d-3 (Sprint 77+): every task card's Executed-by line is filled, with minutes from Sprint 78."""
    if not (sprint_num >= 77 and status is not None and _plan_approved(status)):
        return
    plan_text = load_plan(cwd, sprint_num, violations)
    if plan_text is None:
        return
    empty = 0
    no_minutes = 0
    matches = list(EXECUTED_BY.finditer(plan_text))
    for found in matches:
        value = found.group(1)
        value = re.sub(r"<!--.*?-->", "", value, flags=I)
        value = re.sub(r"<[^>]*>", "", value, flags=I)
        value = re.sub(r"\(fill(ed)? at completion\)", "", value, flags=I)
        # A bare "m" counts only after "~" (7.7.1 silent-failure L-2), judged BEFORE the strip below.
        if sprint_num >= 78 and not EXECUTED_BY_MINUTES.search(value):
            no_minutes += 1
        value = re.sub(r"[\s:*_`-]", "", value, flags=I)
        if not value.strip() or EXECUTED_BY_PLACEHOLDER.search(value):
            empty += 1
    if no_minutes > 0:
        violations.append(
            f"SPRINT_{sprint_num}_PLAN.md has {no_minutes} '**Executed-by**' line(s) with no actual minutes. Each line records "
            "the model AND its actual minutes (e.g. 'Sonnet agent ~23 min + lead ~12 = ~35 min'), copied from the "
            "CODING_VELOCITY.md row written at task completion (Sprint 78 retro IMP-1).")
    card_count = len(TASK_CARD.findall(plan_text))
    if empty > 0:
        violations.append(
            f"SPRINT_{sprint_num}_PLAN.md has {empty} task card(s) whose '**Executed-by**' line is still empty, a template "
            "placeholder, or '(filled at completion)'. Record the model that executed each task and its actual minutes "
            "(from the CODING_VELOCITY.md row) before close-out -- actuals are never left empty (Sprint 77 retro IMP-3).")
    if card_count > len(matches):
        violations.append(
            f"SPRINT_{sprint_num}_PLAN.md has {card_count} task card(s) but only {len(matches)} '**Executed-by**' line(s). "
            "Every card records the model that executed it and its actual minutes before close-out (Sprint 77 retro IMP-3).")


CARD_LABELS = r"(Port of existing code|Old name search)"
CARD_RESULT_LABEL = re.compile(r"^\s*(?:-\s*)?\*\*" + CARD_LABELS + r"\*\*\s*:?\s*(.*)$", I)
# Improvement review (silent-failure HIGH-1): a label in another shape (colon inside the bold, a heading, a table
# row, another bullet, extra words inside the bold) was skipped, so the check passed having read nothing. Any line
# that STARTS like one of the labels but is not the strict shape is reported.
CARD_LABEL_LOOSE = re.compile(r"^[\s#>|*_\-\d.]*" + CARD_LABELS + r"\b", I)
CARD_SUB_LINE = re.compile(r"^\s*-\s*(Error paths|Gates by file type)\s*:\s*(.*)$", I)
BOLD_LABEL_LINE = re.compile(r"^\s*(?:-\s*)?\*\*[^*\r\n]+\*\*")
# A comment that crosses a code fence is not stripped (review L4: a fenced `<!--` used to hide every card after it).
HTML_COMMENT = re.compile(r"<!--(?:(?!```).)*?-->", re.S)
CODE_SPAN = re.compile(r"`[^`\r\n]*`")
TEMPLATE_PLACEHOLDER = re.compile(r"<(?!!--)[^<>\r\n]+>")
CARD_RESULT_EVIDENCE = re.compile(r"[\w./\\-]+\.\w+:\d+|\bnone found\b|\bno (other )?hits\b|\b0 hits\b|\bnone\b", I)
# Review M3 / MEDIUM-2: text that says what WILL be done, or the template's own option list, is not a result.
CARD_RESULT_INTENT = re.compile(
    r"\bat completion\b|\bTBD\b|\bTODO\b|\bif none\b|\bwill be\b|\bto be (recorded|filled|done)\b"
    r"|/\s*none found\s*/\s*N/A", I)
# Review MEDIUM-1: "N/A" needs a reason after it, as the message asks ("N/A -- <reason>").
CARD_RESULT_NA = re.compile(r"^[\s`*_]*N/A\s*(--|:|-|\()\s*\w[^\r\n]{2,}", I)
CARD_RESULT_BARE_NA = re.compile(r"^[\s`*_]*N/A\b", I)
CARD_TEST_NAME = re.compile(r"`[^`<>\r\n]{3,}`")


def card_result_lines(plan_text: str) -> tuple:
    """Entries and unrecognized label lines.

    Each entry is a dict: label, line (1-based), value (the label line and its plain continuation lines) and subs
    (a list of (name, value) for "- Error paths:" / "- Gates by file type:" lines). An entry runs to the next blank
    line or the next bold label line. HTML comments are removed first (the template's guidance lives in comments,
    so it never counts as a result); line numbers are kept. `odd` lists (line, text) for lines that start like a
    label but are not the `**Label**:` shape the check reads."""
    stripped = HTML_COMMENT.sub(lambda m: "\n" * m.group(0).count("\n"), plan_text)
    lines = stripped.splitlines()
    entries, odd = [], []
    index = 0
    while index < len(lines):
        match = CARD_RESULT_LABEL.match(lines[index])
        if not match:
            if CARD_LABEL_LOOSE.match(lines[index]):
                odd.append((index + 1, lines[index].strip()[:80]))
            index += 1
            continue
        entry = {"label": match.group(1), "line": index + 1, "subs": []}
        parts = [match.group(2)]
        index += 1
        while index < len(lines) and lines[index].strip() and not BOLD_LABEL_LINE.match(lines[index]):
            sub = CARD_SUB_LINE.match(lines[index])
            if sub:
                entry["subs"].append((sub.group(1), sub.group(2).strip()))
            else:
                parts.append(lines[index].strip())
            index += 1
        entry["value"] = " ".join(p.strip() for p in parts if p.strip())
        entries.append(entry)
    return entries, odd


def card_value_problem(value: str, need_evidence: bool = True):
    """None when the value records a result, else a short reason. Code spans are ignored for the placeholder test,
    so a real result naming `Future<void>` is not read as template text (review M2). need_evidence=False (the
    sub-lines) skips only the last test: a gate list or an error path is a sentence, not a file:line."""
    outside_code = CODE_SPAN.sub("``", value)
    placeholder = TEMPLATE_PLACEHOLDER.search(outside_code)
    if placeholder:
        return f"template text left ({placeholder.group(0)[:60]})"
    if CARD_RESULT_INTENT.search(outside_code):
        return f"says what will be done, not the result ({value[:60]})"
    if CARD_RESULT_NA.match(value):
        return None
    if CARD_RESULT_BARE_NA.match(value):
        return "N/A with no reason (write 'N/A -- <reason>')"
    if not value.strip():
        return "empty"
    if need_evidence and not CARD_RESULT_EVIDENCE.search(value):
        return f"no result ({value[:60]})"
    return None


TASK_CLOCK_FROM = 86
NOT_RECORDED = re.compile(r"\b0\s*min\b|not\s+recorded", I)
REGISTER_DECISION = re.compile(r"\bregister\s+d\d+\b", I)


def _register_has(cwd: str, decision_id: str) -> bool:
    """True when docs/DECISION_REGISTER.md has a heading for this decision (`### d9.`). Unreadable = False."""
    try:
        text = (Path(cwd) / "docs" / "DECISION_REGISTER.md").read_text(encoding="utf-8")
    except (OSError, ValueError):
        return False
    return re.search(rf"^#{{2,4}}\s+{re.escape(decision_id.lower())}\b", text, re.I | re.M) is not None


def check_task_clock(status, cwd: str, sprint_num: int, violations: list):
    """3d-3 task clock (F363 R-6, Sprint 86+): every task card has a ledger entry with a start and a finish, and
    its Executed-by line names the ledger minutes. "0 min" and "not recorded" are refused unless the line names
    a register decision written `register d<n>` in which Harold accepted the gap. An unreadable ledger is a violation (R-7)."""
    if not (sprint_num >= TASK_CLOCK_FROM and status is not None and _plan_approved(status)):
        return
    plan_text = load_plan(cwd, sprint_num, violations)
    if plan_text is None:
        return
    try:
        ledger = task_clock.load(Path(cwd), sprint_num)
    except task_clock.LedgerError as exc:
        violations.append(f"3d-3 task clock did not run: {exc}. Restore docs/sprints/SPRINT_{sprint_num}_TASK_CLOCK.json "
                          "(F363 R-7: an unreadable ledger is not a pass).")
        return
    problems = []
    headings = list(task_clock.CARD_HEADING.finditer(plan_text))
    # Sprint 86 7.7.1 M3: a check that walks zero cards passes. No card, a heading in another shape, or a ledger
    # task with no card is a violation, never a silent skip.
    if not headings:
        violations.append(f"3d-3 task clock did not run: no '### Task <N> -- <title>' card heading was found in "
                          f"SPRINT_{sprint_num}_PLAN.md (an approved plan has at least one; zero matched is not a pass).")
        return
    for odd in task_clock.malformed_task_headings(plan_text):
        problems.append(f"heading '{odd[:80]}' looks like a task card but is not '### Task <N> -- <title>', so it "
                        "was not checked")
    carded = {h.group(1) for h in headings}
    for orphan in sorted(set(ledger["tasks"]) - carded):
        problems.append(f"ledger Task {orphan} has no '### Task {orphan} --' card in the plan")
    for heading in headings:
        task = heading.group(1)
        span = task_clock.card_section(plan_text, task)
        found = EXECUTED_BY.search(plan_text[span[0]:span[1]]) if span else None
        value = found.group(1) if found else ""
        entry = ledger["tasks"].get(task)
        if not entry or not task_clock.first_start(entry):
            problems.append(f"Task {task}: no start in the ledger")
            continue
        if not entry.get("finished"):
            problems.append(f"Task {task}: no finish in the ledger")
            continue
        total = task_clock.minutes(entry)
        if NOT_RECORDED.search(value):
            decision = REGISTER_DECISION.search(value)
            if decision and _register_has(cwd, decision.group(0).split()[-1]):
                continue  # Harold accepted this gap in a register decision named on the line
            problems.append(f"Task {task}: Executed-by says '0 min' or 'not recorded'"
                            + (f" and names {decision.group(0)}, which is not in docs/DECISION_REGISTER.md"
                               if decision else ""))
        elif not re.search(rf"(?<!\d){total} min \(task clock\b", value):
            # Anchored to the shape task-clock.py writes (Sprint 86 7.7.1 L6: any "<total> min" on the line, such as
            # an estimate, used to pass).
            problems.append(f"Task {task}: Executed-by does not name the ledger total ({total} min)")
    if problems:
        violations.append(
            f"3d-3 task clock (F363): {len(problems)} card(s) are not clocked: " + "; ".join(problems) + ". Run "
            "'python scripts/task-clock.py finish <task> --model \"<model>\"' (it writes the Executed-by line from "
            "the ledger). A gap Harold accepted is recorded as 'register d<n>' (for example 'register d9') on the Executed-by line next to the "
            "'0 min' or 'not recorded' text; the start and finish checks still apply.")


def check_card_results(status, cwd: str, sprint_num: int, violations: list):
    """3d-4 (Sprint 86+; Sprint 85 retro i5): each "Port of existing code" and "Old name search" line records its
    RESULT on the line itself. A result is a file:line, "none found", "no hits" / "0 hits", or "N/A -- <reason>".
    A line that still holds a `<...>` template placeholder, or only says what will be done, is not a result. A Port
    line's "- Error paths:" sub-line also names a test in backticks; "- Gates by file type:" must be filled."""
    if not (sprint_num >= 86 and status is not None and _plan_approved(status)):
        return
    plan_text = load_plan(cwd, sprint_num, violations)
    if plan_text is None:
        return
    entries, odd = card_result_lines(plan_text)
    unrecorded = []
    for entry in entries:
        where = f"line {entry['line']} {entry['label']}"
        problem = card_value_problem(entry["value"])
        if problem:
            unrecorded.append(f"{where}: {problem}")
        for name, value in entry["subs"]:
            problem = card_value_problem(value, need_evidence=False)
            if not problem and name.lower() == "error paths" and not CARD_RESULT_NA.match(value) \
                    and not CARD_TEST_NAME.search(value):
                problem = "names no test in backticks (the test that runs a real failing command)"
            if problem:
                unrecorded.append(f"{where} / {name}: {problem}")
    # Review HIGH-2: a count on every run, so "0 lines read" is visible instead of a silent pass.
    hooklib.notice(f"check 3d-4 read {len(entries)} 'Port of existing code' / 'Old name search' line(s) in "
                   f"SPRINT_{sprint_num}_PLAN.md")
    if odd:
        violations.append(
            f"SPRINT_{sprint_num}_PLAN.md has {len(odd)} line(s) that start like a 'Port of existing code' / 'Old name "
            "search' label but are not in the shape check 3d-4 reads ('**Port of existing code**: ...' or '**Old name "
            "search**: ...', optionally after '- '), so their results cannot be checked: "
            + "; ".join(f"line {n}: {text}" for n, text in odd) + ". Rewrite each in that shape.")
    if unrecorded:
        violations.append(
            f"SPRINT_{sprint_num}_PLAN.md has {len(unrecorded)} 'Port of existing code' / 'Old name search' entry part(s) "
            "with no recorded RESULT: " + "; ".join(unrecorded) + ". At task completion, REPLACE the text on the "
            "labeled line itself with the results (a separate completion note is not read): each hit or defect as "
            "file:line with 'updated' or 'kept because ...', or 'none found' / 'no hits', or 'N/A -- <reason>'. An ADR "
            "hit gets a dated note naming the replacement (Sprint 85 retro i5: 7 cards carried both lines and none "
            "recorded a result).")


OWN_DIFF_FROM = 88
ADDED_AFTER_512 = re.compile(r"^\s*(?:-\s*)?\*\*Added after 5\.1\.2\*\*\s*:\s*yes\b", I | M)
OWN_DIFF_LABEL = re.compile(r"^\s*(?:-\s*)?\*\*Own-diff check \(5\.1\.2 classes 6 and 3\)\*\*\s*:?\s*(.*)$", I)
CARD_END = re.compile(r"^#{1,3}\s", M)


def check_own_diff(status, cwd: str, sprint_num: int, violations: list):
    """3d-5 (Sprint 88+, F380): every task card marked `**Added after 5.1.2**: yes` records the result of its
    own-diff check on `**Own-diff check (5.1.2 classes 6 and 3)**: <result>`. A late fix skipped that check in
    Sprint 87 and two 7.7.1 findings came through it. The result is read with the 3d-4 rules (no template text, no
    "will be", no bare N/A). A plan with no task card heading is reported, so the check never passes having read
    nothing."""
    if not (sprint_num >= OWN_DIFF_FROM and status is not None and _plan_approved(status)):
        return
    plan_text = load_plan(cwd, sprint_num, violations)
    if plan_text is None:
        return
    stripped = HTML_COMMENT.sub(lambda m: "\n" * m.group(0).count("\n"), plan_text)
    starts = [m.start() for m in TASK_CARD.finditer(stripped)]
    if not starts:
        violations.append(
            f"3d-5 own-diff check did not run: no '### Task <N> -- <title>' card heading was found in "
            f"SPRINT_{sprint_num}_PLAN.md, so no card could be read for '**Added after 5.1.2**: yes'.")
        return
    marked, problems = 0, []
    for start in starts:
        # The card runs from its heading to the next heading of level 1-3 (a '####' sub-heading stays inside).
        body_start = stripped.find("\n", start)
        body_start = len(stripped) if body_start < 0 else body_start + 1
        end_match = CARD_END.search(stripped, body_start)
        card = stripped[start:end_match.start() if end_match else len(stripped)]
        if not ADDED_AFTER_512.search(card):
            continue
        marked += 1
        title = card.splitlines()[0].strip("# ").strip()[:60]
        values = []
        lines = card.splitlines()
        for index, line in enumerate(lines):
            found = OWN_DIFF_LABEL.match(line)
            if not found:
                continue
            parts = [found.group(1)]
            for follow in lines[index + 1:]:
                if not follow.strip() or BOLD_LABEL_LINE.match(follow):
                    break
                parts.append(follow.strip())
            values.append(" ".join(p.strip() for p in parts if p.strip()))
        if not values:
            problems.append(f"{title}: no '**Own-diff check (5.1.2 classes 6 and 3)**:' line")
            continue
        problem = card_value_problem(values[0], need_evidence=False)
        if problem:
            problems.append(f"{title}: {problem}")
    hooklib.notice(f"check 3d-5 read {len(starts)} task card(s), {marked} marked 'Added after 5.1.2', in "
                   f"SPRINT_{sprint_num}_PLAN.md")
    if problems:
        violations.append(
            f"SPRINT_{sprint_num}_PLAN.md has {len(problems)} card(s) added after 5.1.2 with no own-diff check result: "
            + "; ".join(problems) + ". Run the 5.1.2 class 6 and class 3 checks on the task's own diff and record the "
            "result on the card: '**Own-diff check (5.1.2 classes 6 and 3)**: <what ran, what it found>' (F380; Sprint "
            "87: two 7.7.1 findings came through a late fix that skipped it).")


def check_previous_summary(cwd: str, sprint_num: int, violations: list):
    """3b: the previous sprint's SUMMARY exists once its RETROSPECTIVE does (Phase 3.2.1)."""
    prev = sprint_num - 1
    if prev <= 0:
        return
    summary = os.path.join(cwd, f"docs/sprints/SPRINT_{prev}_SUMMARY.md")
    retro = os.path.join(cwd, f"docs/sprints/SPRINT_{prev}_RETROSPECTIVE.md")
    if os.path.exists(retro) and not os.path.exists(summary):
        violations.append(f"docs/sprints/SPRINT_{prev}_SUMMARY.md is missing (Phase 3.2.1 MANDATORY -- 'do not defer').")


def check_velocity_rows(cwd: str, sprint_num: int, violations: list):
    """3b-2: CODING_VELOCITY.md has at least one Actuals Log row for this sprint (Sprint 65 retro IMP-1)."""
    path = os.path.join(cwd, "docs/CODING_VELOCITY.md")
    if not os.path.exists(path):
        return
    if not re.search(rf"\|\s*{sprint_num}\s*\|\s*DONE\s*\|", read_markdown(path), I):
        violations.append(
            f"docs/CODING_VELOCITY.md has NO Actuals Log row for Sprint {sprint_num}. Rule 4 is a coverage guarantee -- every "
            "implemented Item gets a row, recorded AT TASK COMPLETION, not batched at sprint end. Rule 6 makes it a Phase 7 "
            "exit gate. Without actuals this sprint contributes nothing to the estimate table, which is the entire purpose "
            "of the tracker, and the next sprint's estimates are guesses again. Add a row per Item: "
            f"| <Item> | {sprint_num} | DONE | <est> | <est-wall> | <act> | <act-wall> | <notes> |")


GIT_CALL_TIMEOUT = 5
"""Seconds allowed for each git call (common.git defaults to 15)."""

GH_CALL_TIMEOUT = 8
"""Seconds allowed for each gh call (the common.gh default)."""

HOOK_BUDGET_SECONDS = 15
"""Seconds that ALL git and gh calls of one run may use together (Sprint 84 retro q4, Harold 2026-11-08:
"can you get it to go faster"). Before the budget, the worst case was 26 seconds on the check 3c path
alone, so a hung call let Claude Code stop the hook (20 seconds) and every check after it was lost without
a word. Each git call now has 5 seconds, not the common.git default of 15 (gate 1, 3a-2, 3e included)."""

HARD_STOP_SECONDS = 17
"""The watchdog ends the hook here even if a child process ignores its kill (Sprint 84 improvement
review H-1). 3 seconds remain before the 20 second limit in settings.json."""

OUT_OF_TIME = -1000
"""Code for a call that was NOT MADE because the budget was used up. No process returns it, so it cannot
be confused with common.TIMEOUT (124, a call that ran past its own limit) or 128 (a bad revision)."""

_deadline = [None]


def _start_budget() -> None:
    _deadline[0] = time.monotonic() + HOOK_BUDGET_SECONDS


def _call_timeout(limit: int):
    """The timeout for the next call: its own limit, cut to the time left. None when under 1 second is left."""
    if _deadline[0] is None:
        return limit
    left = _deadline[0] - time.monotonic()
    if left < 1:
        return None
    return min(limit, int(left))


def _git(*args: str, cwd: str):
    timeout = _call_timeout(GIT_CALL_TIMEOUT)
    if timeout is None:
        return OUT_OF_TIME, ""
    return common.git(*args, cwd=cwd, timeout=timeout)


def _gh(*args: str, cwd: str):
    timeout = _call_timeout(GH_CALL_TIMEOUT)
    if timeout is None:
        return OUT_OF_TIME, ""
    return common.gh(*args, cwd=cwd, timeout=timeout)


def _exit_words(code: int) -> str:
    """Words for a failed git call in a notice."""
    if code == OUT_OF_TIME:
        return f"not run, the hook's {HOOK_BUDGET_SECONDS} second time budget was used up"
    if code == common.TIMEOUT:
        return f"exit {code}, git took longer than its {GIT_CALL_TIMEOUT} second limit"
    return f"exit {code}"


def _gh_skip(code: int) -> tuple:
    """(reason, why) for a 'check 3c did not run' notice after a failed gh call."""
    if code == OUT_OF_TIME:
        return (f"the gh calls were not made, the hook's {HOOK_BUDGET_SECONDS} second time budget was used up",
                "time budget")
    return common.gh_failure_reason(code), "gh unavailable"


def _hard_stop() -> None:
    """Watchdog action: say what is known, then end the process with a visible hook error."""
    pending = list(hooklib._PENDING)
    follow = f"; {len(pending)} notice(s) follow" if pending else ""
    sys.stderr.write(f"[verify-closeout-complete] checks did not finish in {HARD_STOP_SECONDS} seconds; "
                     f"close-out NOT verified, stop allowed{follow}\n")
    for queued in pending:
        sys.stderr.write(f"Note: {queued}\n")
    sys.stderr.flush()
    os._exit(hooklib.HOOK_ERROR)


def _start_watchdog():
    import threading

    timer = threading.Timer(HARD_STOP_SECONDS, _hard_stop)
    timer.daemon = True
    timer.start()
    return timer


def check_open_issues(cwd: str, violations: list, notices=None):
    """3c: open sprint-labeled GitHub issues, POST-MERGE ONLY. Any git or gh failure skips the check.

    Time (Sprint 84 retro q4): the two gh calls run at the same time, so this path waits for the slower
    one, not the sum. The issue list is fetched even when the PR has not merged, and is then not used. All
    calls share HOOK_BUDGET_SECONDS; the watchdog (HARD_STOP_SECONDS) covers a call that does not end.

    Sprint 84 5.1.2 F6-1: a gh failure still fails OPEN, but adds a notice to `notices` so the user
    learns that check 3c did not run (a silent skip looked the same as "no open cards")."""
    if notices is None:
        notices = []

    def skipped(reason: str, why: str = "gh unavailable"):
        notices.append(f"check 3c did not run: {why} ({reason})")

    # Sprint 84 7.7.1: one `git remote get-url` (it was called twice), and a 5 second limit per git call.
    remote_code, remote = _git("remote", "get-url", "origin", cwd=cwd)
    repo_url = remote.strip()
    branch_code, branch_out = _git("branch", "--show-current", cwd=cwd)
    branch = branch_out.strip()
    if not repo_url:
        skipped(f"git remote get-url origin {_exit_words(remote_code)}" if remote_code != 0 else "no origin URL", "git")
        return
    if not branch:
        skipped(f"git branch --show-current {_exit_words(branch_code)}" if branch_code != 0 else "detached HEAD, no branch", "git")
        return
    with ThreadPoolExecutor(max_workers=2) as pool:
        pr_call = pool.submit(_gh, "pr", "list", "--repo", repo_url, "--head", branch, "--state", "all",
                              "--json", "state,mergedAt", cwd=cwd)
        issue_call = pool.submit(_gh, "issue", "list", "--repo", repo_url, "--label", "sprint", "--state", "open",
                                 "--json", "number", cwd=cwd)
        code, pr_json = pr_call.result()
        issue_result = issue_call.result()
    pr_merged = False
    if code != 0:
        skipped(*_gh_skip(code))
        return
    if pr_json.strip():
        try:
            prs = json.loads(pr_json)
        except ValueError:
            skipped("unreadable gh output")  # fail open, as the PowerShell catch { } did
            return
        for pr in prs if isinstance(prs, list) else []:
            if isinstance(pr, dict) and (str(pr.get("state")).lower() == "merged" or _truthy(pr.get("mergedAt"))):
                pr_merged = True
    if not pr_merged:
        return
    code, issue_json = issue_result
    if code != 0:
        skipped(*_gh_skip(code))
        return
    if not issue_json.strip():
        skipped("empty gh output")
        return
    try:
        open_issues = json.loads(issue_json)
    except ValueError:
        skipped("unreadable gh output")
        return
    if isinstance(open_issues, list) and open_issues:
        nums = ", ".join(f"#{issue.get('number')}" for issue in open_issues if isinstance(issue, dict))
        violations.append(
            f"The sprint PR has MERGED but GitHub issues labeled 'sprint' are still OPEN: {nums}. Since 2026-10-14 "
            "(Sprint 79, F288) develop is the default branch, so 'Closes #N' in the sprint PR body should have closed "
            "these cards on merge. Either a card was missing from the PR body or the keyword did not match. Close the "
            "remaining cards by hand (Post-Merge Cleanup step 'Review and close all resolved GitHub issues'). Verify "
            "with `gh issue list --label sprint --state open` returning empty.")


BLOCK_TEMPLATE = """[BLOCKED by verify-closeout-complete hook]

Your final message claims sprint/phase close-out is complete, but these
SPRINT_CHECKLIST.md artifacts contradict that:

{bullets}

Required next action: open docs/SPRINT_CHECKLIST.md, walk the 'Post-Merge
Cleanup' and 'Phase 7.7 mandatory sprint completion updates' sections item by
item, and fix each violation above. Do NOT re-assert completion until every
item is verified done -- verify by CHECKING the artifact, not by recalling
whether you did it.

This hook exists because Sprint 50's close-out reported 'complete' with five
issues open, sprint_status.json 15 sprints stale, and no next-sprint stub
(Harold, 2026-07-27). The sprint-auto-advance hook could not catch it: that
one detects turns ending in a QUESTION, and this turn ended in a confident
completion claim.

Bypass (only if a violation is genuinely not applicable): rename the branch to
include 'allow_stop_hook_bypass', or state explicitly which item does not
apply and why."""


def decide(payload: dict) -> hooklib.Verdict:
    _start_budget()
    cwd = hooklib.cwd_of(payload) or os.getcwd()
    if payload.get("repo_override"):
        cwd = str(payload["repo_override"])

    message = last_message(payload)
    if not message:
        return hooklib.allow()

    # Gate 1: sprint feature branch only.
    override = str(payload.get("branch_override") or "")
    if override:
        branch = override.strip()
    else:
        code, out = _git("branch", "--show-current", cwd=cwd)
        branch = out.strip()
        if code != 0:
            # Sprint 84 7.7.1: a failed `git branch` looked like "no branch" and allowed the whole gate silently.
            hooklib.notice(f"git branch --show-current failed ({_exit_words(code)}) in {cwd}; verify-closeout-complete gate skipped")
    if not branch or BRANCH_BYPASS.search(branch):
        return hooklib.allow()
    found = SPRINT_BRANCH.search(branch)
    if not found:
        return hooklib.allow()
    sprint_num = int(found.group(1))

    # Gate 2: does the message CLAIM close-out completion?
    if not claims_closeout(message):
        return hooklib.allow()

    # Gate 3: verify the machine-checkable artifacts (same order as the PowerShell).
    violations: list = []
    status = check_status(cwd, sprint_num, violations)
    check_pr_recorded(status, sprint_num, violations)
    check_zero_files(payload, cwd, violations)
    check_phase5_evidence(payload, status, cwd, sprint_num, violations)
    check_final_reviews(status, cwd, sprint_num, violations)
    check_executed_by(status, cwd, sprint_num, violations)
    check_task_clock(status, cwd, sprint_num, violations)
    check_card_results(status, cwd, sprint_num, violations)
    check_own_diff(status, cwd, sprint_num, violations)
    check_previous_summary(cwd, sprint_num, violations)
    check_velocity_rows(cwd, sprint_num, violations)
    notices: list = []
    check_open_issues(cwd, violations, notices)

    for line in notices:
        hooklib.notice(line)   # hooklib.run delivers it: systemMessage on allow, "Note:" on a block
    if not violations:
        return hooklib.allow()
    return hooklib.block(BLOCK_TEMPLATE.format(bullets="\n".join(f"  - {v}" for v in violations)))


if __name__ == "__main__":
    _watchdog = _start_watchdog()
    try:
        hooklib.run("verify-closeout-complete", decide)
    finally:
        _watchdog.cancel()
