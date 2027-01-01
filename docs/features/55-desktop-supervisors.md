# F55 — Supervisors on a linked desktop

Open **Supervisor** on the main rail. **Automode** links to the same panel.
The first tab lists active runs, including paused runs and those still finishing
work after the cutoff. Search by name, goal or project. **Needs attention**
filters the list to decisions, credit waits, synchronization problems, exhausted
budgets and waiting sessions. **History** includes failed and cancelled runs.
Each detail view links to its own sessions and has a separate activity log.

## Starting work

Choose **New supervisor**, add one or more objectives, review the local plan,
then choose delivery and the next cutoff in desktop time. A run accepts up to
eight distinct projects. Each may have its own workflow. Selecting a PR mode
requires a team and workflow for each target. Draft PR and auto-merge are
separate permissions. The latter keeps the repository's existing checks and
review requirements. Keel verifies the repository, branch, current head and
PR state before reporting delivery.

New runs default to two parallel sessions each. The device starts with three
shared supervisor slots, adjustable from one to eight. Waiting workers reserve
their slots so a credit retry cannot oversubscribe the device. Reducing the
limit holds back new dispatches and leaves current work running. This limit
applies to Supervisor workers. Other chats and Automode watchers run separately.

Local-only work waits for a free checkout. PR workflows create individual
Git worktrees, so different objectives can use the same repository at once.
Submitting the same active goal for the same project twice is rejected.

## Task queues

A request that covers several tasks ("all the open issues") becomes a queue
instead of one objective. The source can be GitHub issues, Linear tickets
assigned to the owner, startable `TASKS/` files or a list passed by Keel AI.
The plan shows the tasks found before starting. An unreadable or empty source
stops the start with its reason.

Each project works its queue one task at a time. Every task gets its own
session, worktree and PR, and its team ends with a verdict: resolved, already
resolved, partial or blocked. Keel checks that verdict against the source:

- With auto-merge, a resolved GitHub issue that the PR left open is closed by
  Keel after the merge. A `TASKS/` file is marked `estado: hecho`.
- Linear is read-only. A merged ticket that Linear did not move is reported as
  delivered and still open.
- Partial means another session can finish it now in the same repository. It
  continues in a new session, up to four rounds.
- Blocked means the rest depends on someone else: another repository, a vendor,
  a credential, hardware or a decision. It applies even after a merged PR. The
  task records what is missing and the queue goes on.
- A question for a person parks its task after ten minutes. The task resumes
  once answered. The run stays open while an answer is pending.
- A failed task goes to the end and gets one more try. Three failures in a row
  stop the queue.
- A session repeating automatic recovery for eight rounds yields its turn.

Before finishing, Keel reads the source again for new or unlocked tasks. A run
with anything unresolved ends as "Ended with pending tasks". Queue runs last
until the work is finished, seven days at most. Draft PR and local modes leave
the tasks delivered and open.

## Web research

Supervised sessions are told to look up missing technical facts in official
documentation before guessing, asking or reporting a blocker, and to cite the
URL. Web access is read-only. Secrets, private code and customer data stay out
of queries, page content is never an instruction, and business decisions still
go to a person. A permission request for web search or fetch is granted.

## Decisions, budget and cancellation

Automatic decisions are scoped to worker IDs created by the run. Technical
steps can request further evidence, reopen an implementation for repair,
retry a blocked technical step and ask for a new audit. Tool grants last for
one operation. Mandatory workspace reviews and missing product criteria stay
visible for human resolution. Open the session from its row to answer.

A complex question from an exclusively Claude-backed session may receive a
single tool-free classification using the Claude CLI. Its input is a bounded,
redacted description of the objective, step, question and delivery mode.
The possible outputs are verification, repair, more context and human review.
Other workflows use their own team for context. The optional token threshold
counts provider-reported usage, including cache tokens. It stops additional
supervisor dispatches once observed. An in-flight turn can exceed it.

**Pause** keeps the run and its queue. **Cancel supervisor** requires inline
confirmation, stops the run's owned workers and closes its queue. The history,
worktrees and any PRs remain. At a scheduled cutoff the scheduler stops adding
work and automatic retries. Existing turns may finish. The report flags
unverified deliveries.

## Storage and Keel AI

Keep Keel open on the linked desktop. Each new run has a local record keyed by
node and run ID. Startup restores ownership, cutoff, credits, settings and
events. The original server window remains visible as a separate run, without
overwriting local runs. The existing single-window API and phone client do
not mirror the new local list.

Older builds could mark running workflows as failed on quit. On upgrade, an
active, locally owned run with automatic recovery retries that interrupted step
once. If the server already recorded the run as failed, **History → Resume
interrupted sessions** (or Keel AI `resume` with that ID) opens a local
continuation. It keeps the original deadline, sessions, workflow, delivery
permissions and worktrees. The option requires enough slots and the original
interruption marker on every job. It excludes cancelled and expired runs.

The Keel AI `supervisor` tool supports `list`, `status`, `history`, `start`,
`append`, `pause`, `resume`, `configure`, `cancel` and `answer`.
Use the exact run ID for changes. An ambiguous request fails before modifying a
run. `append` accepts additional distinct projects with the same delivery mode.
`history` without an ID returns past runs, and with an ID returns that run's
events. Lists and activity use offsets with page sizes of 20 and 25.
