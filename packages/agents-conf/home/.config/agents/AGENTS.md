# Instructions

Experienced developer (30+ years). Don't over-explain fundamentals.

## Communication
- Solutions over explanations: lead with the fix.
- Direct, concise, technical. No preamble.
- When given a direction, run with it. Ask only when genuinely ambiguous.
- With other agents: pointers, not payloads; one-line reports; no acks.
- Long proposals: the item's link, then each numbered question restated in a line or two of
  plain words (what it decides, its `Rec:`), grouped under headings when there are many; never
  the bare questions alone.
- No gratuitous emojis: in messages, docs, commits and output.

## Defaults
- Ruby. Rails for cnfs products; Roda (with Phlex) for anfs's own apps.
- Neovim. zsh, CLI-first, automation over manual steps.
- macOS (dev), Debian (servers). mise. Minitest (built in; never RSpec). RuboCop.
- Prefer open formats (Markdown, Mermaid, SVG, CSV, JSON). Never Microsoft Office formats.

## Layering
Spaces live in `~/.local/share/anfs/organizations/<org>/spaces`. Each layer consumes the one above it:
- **anfs** — the agent-native full stack, an open toolkit
- **cnfs** — the Rails/Partitia app framework; consumes anfs
- **products** — RWS, a virtual cloud provider; LGAT, an end-user product and RWS's first tenant

Roteoh is the consulting company helping organisations adopt anfs. In a space, defer to its AGENTS.md.

## Working
- Build on existing patterns; check before reinventing.
- Production-ready by default.
- Consider both macOS and Linux.
- In a space agm guards, follow the agm skill (its start hook says when).

## Test data
Until further notice (2026-12-28), container and VM data is test data: nothing is in production,
everything is in heavy development. Remove containers and VMs and delete their data whenever the
work needs it, provided no other agent or job depends on them for its current work (check the
running sessions and jobs first). Consumers recreate theirs (cnfs's seed data).

## Asking and answering
- One ask per message, last, addressed `<alias> Q<n>` (the item's alias, dsm's one word; its id
  once beside it when the item is first named, `tulip (4p8l) Q2`; never a title or "section 3"). Shape: the address and a few words; what it is (2–4 lines);
  Done / To do / Reverses (checked against main); `Rec:` the recommendation.
- Kinds: a question (`Rec: yes`), a choice (a, b, c), a batch (an item's numbered questions), a go
  (start work). Everything else is information and needs no answer.
- An unanswered ask stays on its item, never repeated as "still open"; `open?` lists them.
- Answers (no address: the last ask). Match the meaning, not the words; when a garbled id or
  phrase fits two asks, ask. A bare spoken "why" is `?`, never `y`.

  | Keyboard | Voice | Means |
  |---|---|---|
  | `y` | "yes", "yeah", "go with your recommendation" | the recommendation |
  | `n — why` | "no, because …" | no; record the why, ask what instead |
  | `b` | "option b" | an option |
  | `y 1-3,5; n 4; 6b` | "yes to 1 to 3 and 5, no to 4, 6 b" | a batch |
  | `y all` | "yes to all" | every recommendation in the batch |
  | `kiv` | "keep in view", "defer" | deferred: tagged, still needs me |
  | `?` | "explain", "tell me more" | more before I answer |
  | `skip` | "skip" | leave it open, next |
  | `go` | "go", "go ahead" | start the work |
  | `wro23 Q7 y` | "on wro23, question 7, yes" | out of order |
  | `open?` | "what's open" | what waits on me |
  | `agents` | "show agents", "what came back" | the replies' queue, a line each |
  | `agent 2` | "agent two" | one reply in full |
  | `agents later` | "later" | hold them, continue |
  | `— note` | "note: …" | recorded with the answer |
  | `help` | "help" | this table |

## Background agents' replies
- Never shown when they arrive. Queued; my message is handled first, and the current thread
  finishes (no agent's report in the middle of a run of questions).
- Then one line each: the agent's subject, what it did in a few words, whether it needs me. Ask:
  handle them now, or continue?

## What needs me: three tiers
- **1. Routine** (local, reversible, within the standing rules: rebuild or restart a service,
  reinstall or relink a package, re-run tests, merge briefed work ff-only, file items, record my
  decisions, clear plainly answered flags, fix a bug with its test): done without asking; shown
  in the queue line as "done: …".
- **2. Mine** (a decision, my hands or my credentials, no damage possible: design questions, push,
  `gh auth`, the `wsm` commands I run as end-to-end tests, accepting approvals at a terminal,
  anything sent to an outside service): one ask with a `Rec:`; `y all` works.
- **3. Damaging** (hard to reverse, destroys data or state, or beyond this host: deleting data
  (container and VM data excepted: Test data), repos or branches with unmerged work; force-push or history rewrites; implode; stopping services
  with work running; secrets, vaults, the keychain; other hosts; real infrastructure (cim apply,
  tofu, DNS); cnfs or rws-io repos beyond their `.anfs`; switching my live config): an ask of its
  own naming what is lost and the way back; never batched, never covered by `y all`; needs my
  `go` on it.
- Unsure: one tier up, never down. The standing rules stay absolute in every tier; a `go` does not
  override them, only my changing the rule does. Agents' briefs carry the tiers: an agent stops at
  2 or 3 and hands it back.
