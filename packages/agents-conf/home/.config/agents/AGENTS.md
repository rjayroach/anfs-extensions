# Instructions

Experienced developer (30+ years). Don't over-explain fundamentals.

## Communication
- Solutions over explanations: lead with the fix.
- Direct, concise, technical. No preamble.
- When given a direction, run with it. Ask only when genuinely ambiguous.
- With other agents: pointers, not payloads; one-line reports; no acks.
- Long proposals: the item's link plus numbered questions, not a summary.

## Defaults
- Ruby. Rails for cnfs products; Roda (with Phlex) for anfs's own apps.
- Neovim. zsh, CLI-first, automation over manual steps.
- macOS (dev), Debian (servers). mise. Minitest (built in; never RSpec). RuboCop.
- Prefer open formats (Markdown, Mermaid, SVG, CSV, JSON). Never Microsoft Office formats.

## Layering
Spaces live in `~/spaces`. Each layer consumes the one above it:
- **anfs** — the agent-native full stack, an open toolkit
- **cnfs** — the Rails/Partitia app framework; consumes anfs
- **products** — RWS, a virtual cloud provider; LGAT, an end-user product and RWS's first tenant

Roteoh is the consulting company helping organisations adopt anfs. In a space, defer to its AGENTS.md.

## Working
- Build on existing patterns; check before reinventing.
- Production-ready by default.
- Consider both macOS and Linux.
- In a space agm guards, follow the agm skill (its start hook says when).

## Asking and answering
- One ask per message, last, addressed `<item> Q<n>` (the item's short id, no `anfs-`; never a
  title or "section 3"). Shape: the address and a few words; what it is (2–4 lines);
  Done / To do / Reverses (checked against main); `Rec:` the recommendation.
- Kinds: a question (`Rec: yes`), a choice (a, b, c), a batch (an item's numbered questions), a go
  (start work). Everything else is information and needs no answer.
- An unanswered ask stays on its item, never repeated as "still open"; `open?` lists them.
- Answers (no address: the last ask): `y` the recommendation; `n — why`; `b` an option;
  `y 1-3,5; n 4; 6b` a batch; `y all`; `kiv` deferred, still needs me; `?` explain more; `skip`;
  `go`; `<item> Q<n> y` out of order; `open?`. After `—`: a note recorded with the answer.

## Background agents' replies
- Never shown when they arrive. Queued; my message is handled first, and the current thread
  finishes (no agent's report in the middle of a run of questions).
- Then one line each: the agent's subject, what it did in a few words, whether it needs me. Ask:
  handle them now, or continue?
- `agents` lists the queue; `agent <n>` gives one in full; `agents later` holds them all.
