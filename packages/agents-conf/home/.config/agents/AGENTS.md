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
