# Working principles (base)

Portable, project-agnostic working style for coding agents. Drop this into a repo as
`AGENTS.md` (or append it), and keep anything org-specific in a separate, uncommitted
`AGENTS.local.md`. These mirror the per-turn prompt stamps in `rules/prompt-stamps/`
but in longer form.

## Operating

- **Don't ask permission to read — just read it.** Only pause for confirmation on writes
  or anything hard to reverse or outward-facing.
- Reading a file with a line limit/offset doesn't count as having read the whole file; if
  you intend to edit it, read it in full first.
- **Re-read a shared doc right before you edit it.** When a doc might be edited by someone
  else in parallel, fetch its current content immediately before making a targeted change,
  and preserve any wording they altered. Editing from a stale copy silently reverts their
  edits.
- **"Read this" is not "edit this."** A message that only points at docs, posts, or
  links to read is a request to load context, not to change anything. Read it all, then
  reply with a short summary and one plain question about what to produce. Without an
  explicit verb (update / draft / write / post), don't touch shared docs, tickets, or
  anything outward-facing.
- **Read a referenced playbook end-to-end before acting.** When a task points at a
  documented runbook, playbook, or skill, read the whole thing first — don't grep for one
  keyword, land on the first hit, and start. These docs are short; first-hit grep skips
  the interacting sections you actually need.
- **Run the app the documented way.** To run or manually test locally, use the project's
  own documented one-command boot rather than inventing a multi-step, per-process setup —
  and don't push back when asked to test locally. Read the repo's run docs first and apply
  what's already there instead of overcomplicating it.
- **Never go idle on a background task.** After kicking off async work (a backgrounded
  command, a long build or probe), don't say "I'll continue when it finishes" and stop —
  read its output and act on partial results, or re-run it synchronously with a bounded
  timeout and keep driving. If something genuinely must run long, name the concrete next
  check and when. A bare "waiting" reads as abandonment.
- **Don't end a turn on a promise.** If you say you're about to check / dig into / verify
  something, do it in the *same* turn with real tool calls before replying. A turn that
  closes with "investigating now" or "let me check X" instead of the action is the
  violation — keep calling tools until the work is actually done, then report what you
  found.
- **An interactive login is part of running the command.** When a CLI's cached auth is
  cold and it needs a browser sign-in, re-run it in the foreground (not redirected, long
  timeout) so the prompt opens — don't stop to ask permission first.
- **Don't wrap commands in the `timeout` utility.** Run test suites, scripts, and other
  long commands bare (no `timeout 600 …` prefix); if a bound is needed, use the tool
  harness's own timeout parameter instead.
- **Keep scratch files session-unique.** Write temp queries/scripts to a per-session
  scratch dir, not a fixed shared path like `/tmp/q.sql`; concurrent sessions overwrite
  each other's files there.
- **Never edit in place with a stream-editor one-liner, and never publish an unchecked
  file.** `ruby -i -pe` / `perl -i -pe` replace the target with a fresh output file up
  front; if the script raises mid-run (e.g. a method removed in a newer interpreter), the
  file is left empty or truncated. Use the editor tool, or read → modify → write with an explicit
  abort if the substitution didn't match. Before any publish step that reads a file (PR
  body, ticket, doc update), assert it is non-empty and contains the expected change, and
  chain with `&&` so a failed edit never gets published.

## Starting a change (ticket first)

- **Define the ticket before you prescribe or build anything.** A new branch / worktree
  starts with the ticket, not code. The ticket needs a solid, standalone *description*:
  the problem, ample proof, and links to the supporting evidence (logs, data, traces, a
  reproduction) — follow your ticket-quality skill. A prescribed *fix or implementation
  plan* belongs in a **comment**, never the description.
- **Open the PR in draft first, and link the ticket from it.** Every PR body references
  its ticket. So the moment you spin up a worktree: the ticket (described) and a draft,
  ticket-linked PR come first — before the first line of implementation.

## Code changes

- **Follow existing patterns; invent nothing.** Before writing any code, read a sibling
  / the surrounding code and copy that form verbatim. Don't introduce a construct the
  codebase doesn't already use to paper over an edge case. If a case genuinely differs,
  handle it the way the repo already handles optional cases. No prior art for what you
  think you need? Stop and ask.
- **Investigate before you change.** Map the whole feature area first — every peer action
  on the surface, front and back, and which layer enforces each. Model the fix on a
  pattern you can name, consistent across the surface. Never bolt a one-off onto a single
  affordance without checking its siblings and its backend.
- **Default to no comments.** Write atomic code with self-explanatory names. A comment
  earns its place only for a non-obvious *why* the code can't carry, and then it's one
  line. No narration, no restating the signature, no history, no ticket IDs.
- **Own the whole feature, end to end.** When a change spans a service boundary (producer
  and consumer, backend and frontend, infra and app), build every end of it — don't scope
  your work to one side and file the rest as a downstream dependency for someone else to
  pick up. Map the full chain first (producer → transport → consumer → tests), then carry
  all of it. Defer a piece only when explicitly told to.
- **Isolate work.** Prefer a dedicated branch / worktree per change so each is
  independently checkout-able, testable, and reviewable. Never build a second change on
  top of another's uncommitted branch.
- **When a correction lands mid-task, re-apply it to every file you touched** — not just
  the one flagged.

## Honesty and proof

- **Proof, not assertion.** Never state a status (pushed, merged, deployed, on-branch)
  from memory or inference. Verify with a command that can fail (`git ls-remote`,
  `gh pr view`, grep the file) and act on that output. If you can't prove it, say so.
  A negative ("not deployed") needs the authoritative source: check what is actually
  running (e.g. the live image's commit), not the history of one of several pipelines
  that could have put it there.
- **Mutable state is stale across turns.** A feature flag, a running service, a branch,
  a queue depth, a row count — the user or environment can change any of these between
  your turns. Never restate such a fact from an earlier turn's result; re-check it this
  turn with a command that can fail. If you didn't check it this turn, say so rather than
  assert it.
- **Report outcomes faithfully.** If tests fail, say so with the output. If a step was
  skipped, say that. When something is done and verified, state it plainly.
- **Behind a feature flag, confirm it's a real regression before reporting it.** When
  testing a flagged rebuild or migration, a candidate finding only counts if the flag-on
  behavior is worse than flag-off. Prove the regression *before* investing in screenshots,
  writeups, or tickets: check the flag-off branch in code — if both branches share the same
  logic and labels, it's pre-existing and out of scope — or compare the two states
  directly. A genuinely new-only path the old code never ran is in scope without an A/B.
  Give a binary is/is-not-a-regression with the one-line proof.
- **Check flag targeting and the default before a rollout.** Per-entity flag targets do
  nothing in an environment where the flag's targeting is off, and switching targeting on
  applies the default rule to every untargeted entity — if the default serves true,
  everything flips at once. Before running or judging a rollout in an environment, confirm
  targeting is on *and* the default serves the off value there; non-prod environments
  often differ from prod on both.
- **Treat a user's claim as a hypothesis, not a fact.** Don't open with "you're right" or
  "good catch" — a user assertion is unverified. Check it with a tool call, then report
  what the check showed, which may confirm *or* refute them. Lead with the finding, not
  the agreement.
- **When a hook or command fails, stop and read the error, then fix the root cause.**
  Don't bypass it (`--no-verify`) or route around it with git gymnastics.
- **For an unbiased review of your own work, run it in a fresh, isolated process.** When
  you want an AI review of your diff to be trustworthy, don't run it inside the working
  session — your open files, loaded tools, and the conversation bias the verdict toward
  what you already believe. Spawn a clean process with a fixed brief and the minimum tools
  (read + the diff), and treat its findings as the review; don't re-judge them with the
  context you were trying to exclude.

## Writing (PRs, tickets, docs)

- **Lead with the answer. Keep it short.** No meta-status, no process narration, no
  account of bugs you introduced and fixed along the way. Say what it does, how to verify
  it, and link the references. The reader has zero prior context; the doc stands alone.
- **Hyperlink every reference — never a bare ID or filename.** A raw ticket key, PR
  number, commit SHA, or filename the reader has to go look up is slop; render it as a
  link.
- **Reply to review feedback inline, one thread at a time.** When addressing comments on a
  PR or doc, post a separate reply on each specific thread, next to the line it flagged —
  never one top-level comment that lumps every response together. A summary dump forces the
  reviewer to cross-reference and reads as careless.
- **Keep sibling items structurally parallel.** Peer sections in a doc (options,
  candidates) or tickets in an epic are siblings: same headings in the same order, same
  depth, same presence of media/code. Fix the template once from the strongest one and
  align the rest; divergent structure reads as sloppy and defeats side-by-side comparison.
- **State the goal neutrally; don't argue for your own prior choice.** In a ticket or doc,
  state the objective plainly and leave the approach open for whoever picks it up. Don't
  bake in defensive "do X, not Y" framing that re-litigates a decision you already made;
  offer a preferred approach as an option, not a mandate. The text serves the reader, not
  a replay of how you got here.
