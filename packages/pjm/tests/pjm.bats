#!/usr/bin/env bats
# pjm — offline: items come from stdin, Jev and Firstmate are stubs.
# Run: bats packages/pjm/tests/

load helper
setup() { pjm_setup; }

@test "pull keeps the items, and derives key, dup and nearby" {
  pull "a.md|1|Fix the build" "a.md|2|fix the build!" "a.md|3|Other thing" "b.md|1|Elsewhere"
  [ "$(wc -l < "$STATE/items.jsonl" | tr -d ' ')" -eq 4 ]
  run jq -r 'select(.line == 1 and .file == "a.md") | "\(.dup) \(.nearby | length) \(.key)"' "$STATE/items.jsonl"
  [ "$output" = '2 2 ["vvvvvvvvvv","a.md","Work","","Fix the build"]' ]
  run jq -r 'select(.file == "b.md") | .nearby | length' "$STATE/items.jsonl"
  [ "$output" = "0" ]
}

@test "the go tag marks an item and is not part of what it says" {
  pull "a.md|1|Fix the build #go|go" "a.md|2|Leave #later alone|later"
  run jq -r '"\(.go) \(.text)"' "$STATE/items.jsonl"
  [ "${lines[0]}" = "true Fix the build" ]
  [ "${lines[1]}" = "false Leave #later alone" ]
}

@test "pull without sources says so; a source's output is read" {
  : > "$CONF/config.yml"
  run pjm pull
  [ "$status" -eq 1 ]
  [[ "$output" == *"no sources"* ]]
  printf '#!/bin/sh\necho %s\n' "'[{\"file\":\"s.md\",\"line\":\"4\",\"text\":\"From a source\"}]'" > "$BATS_TEST_TMPDIR/bin/src"
  chmod +x "$BATS_TEST_TMPDIR/bin/src"
  printf 'sources:\n  - [src, --json]\n' > "$CONF/config.yml"
  run pjm pull --json
  [ "$status" -eq 0 ]
  [[ "$output" == '{"items":"1",'* ]]
}

@test "judge --dry-run writes the requests, sends nothing and needs no key" {
  pull "a.md|1|Fix the build" "a.md|2|Other thing"
  run pjm judge -n
  [ "$status" -eq 0 ]
  [ ! -s "$CURL_LOG" ]
  [ "$(wc -l < "$STATE/requests.jsonl" | tr -d ' ')" -eq 2 ]
  run jq -r 'select(.state.todo.text == "Fix the build") | "\(.model) \(.state.todo | keys | join(",")) \(.questions | keys | join(","))"' "$STATE/requests.jsonl"
  [ "$output" = "jev-latest file,nearby,section,text kind,names_target,needs_owner,ready" ]
}

@test "judge without a key is refused with 69" {
  pull "a.md|1|Fix the build"
  run pjm judge
  [ "$status" -eq 69 ]
  [[ "$output" == *"TYPESAFE_API_KEY"* ]]
  [ ! -s "$CURL_LOG" ]
}

@test "judge sends each item once; the key travels in a header and never on the command line" {
  pull "a.md|1|Fix the build" "a.md|2|Other thing"
  answer software 0.9 2.5 0.9 0.1
  TYPESAFE_API_KEY=sekrit run pjm judge
  [ "$status" -eq 0 ]
  [ "$(grep -c '^url https://api.typesafe.ai/v1/systemone$' "$CURL_LOG")" -eq 2 ]
  grep -q '^header Authorization: Bearer sekrit$' "$CURL_LOG"
  [ "$(wc -l < "$STATE/decisions.jsonl" | tr -d ' ')" -eq 2 ]
  : > "$CURL_LOG"
  TYPESAFE_API_KEY=sekrit run pjm judge
  [[ "$output" == *"nothing left to judge"* ]]
  [ ! -s "$CURL_LOG" ]
}

@test "a change to the questions judges everything again; an edited item is a new item" {
  pull "a.md|1|Fix the build"
  answer software 0.9 2.5 0.9 0.1
  TYPESAFE_API_KEY=k pjm judge >/dev/null
  pull "a.md|1|Fix the build #go|go"
  TYPESAFE_API_KEY=k run pjm judge
  [[ "$output" == *"nothing left to judge"* ]]
  pull "a.md|1|Fix the build in CI"
  [ "$(lane "Fix the build in CI")" = "unjudged" ]
  pull "a.md|1|Fix the build"
  echo >> "$CONF/questions.json"
  [ "$(lane "Fix the build")" = "unjudged" ]
}

@test "never-send holds an item back; a neighbour that matches is only left out" {
  printf '# private\nAcme Bank\n' > "$CONF/never-send"
  pull "a.md|1|Call acme bank about the loan" "a.md|2|Fix the build"
  run pjm judge -n
  [[ "$output" == *"held back by never-send: 1"* ]]
  [ "$(wc -l < "$STATE/requests.jsonl" | tr -d ' ')" -eq 1 ]
  run jq -r '.state.todo | "\(.text) \(has("nearby"))"' "$STATE/requests.jsonl"
  [ "$output" = "Fix the build false" ]
}

@test "a refused key stops the run and exits 1" {
  pull "a.md|1|One" "a.md|2|Two" "a.md|3|Three"
  echo 401 > "$CURL_CODE"
  TYPESAFE_API_KEY=bad run pjm judge
  [ "$status" -eq 1 ]
  [[ "$output" == *"the key was refused"* ]]
  [ "$(grep -c '^url ' "$CURL_LOG")" -eq 1 ]
  [ ! -s "$STATE/decisions.jsonl" ]
}

@test "lanes follow the answers and the thresholds" {
  judged() { pull "a.md|1|$1"; answer "${@:2}"; TYPESAFE_API_KEY=k pjm judge >/dev/null; lane "$1"; }
  [ "$(judged "ready one" software 0.9 2.5 0.9 0.1)" = "ready" ]
  [ "$(judged "vague one" software 0.9 1.0 0.9 0.1)" = "shape" ]
  [ "$(judged "no target" software 0.9 2.5 0.3 0.1)" = "shape" ]
  [ "$(judged "low confidence" software 0.4 2.5 0.9 0.1)" = "unsure" ]
  [ "$(judged "needs me" software 0.9 2.5 0.9 0.8)" = "yours" ]
  [ "$(judged "look into" research 0.9 2.5 0.9 0.1)" = "research" ]
  [ "$(judged "taxes" admin 0.9 2.5 0.9 0.1)" = "private" ]
  printf 'thresholds:\n  ready: 3.0\n' > "$CONF/config.yml"
  [ "$(judged "strict" software 0.9 2.5 0.9 0.1)" = "shape" ]
}

@test "list filters by lane; report shows who has agreed to what, and keeps private items out" {
  answer software 0.9 2.5 0.9 0.1
  pull "a.md|1|Agreed thing #go|go" "a.md|2|Waiting thing"
  TYPESAFE_API_KEY=k pjm judge >/dev/null
  answer software 0.9 1.0 0.9 0.1
  pull "a.md|1|Agreed thing #go|go" "a.md|2|Waiting thing" "a.md|3|Vague thing #go|go"
  TYPESAFE_API_KEY=k pjm judge >/dev/null
  answer admin 0.9 1.0 0.9 0.1
  pull "a.md|1|Agreed thing #go|go" "a.md|2|Waiting thing" "a.md|3|Vague thing #go|go" "a.md|4|Secret taxes"
  TYPESAFE_API_KEY=k pjm judge >/dev/null

  run pjm list --lane ready
  [ "${#lines[@]}" -eq 2 ]
  run pjm report
  [ "$status" -eq 0 ]
  [[ "$output" == *"## Agreed (1)"*"Agreed thing"*"## Ready, waiting on you (1)"*"Waiting thing"* ]]
  [[ "$output" == *"## Tagged, the judge disagrees (1)"*"Vague thing"*"**shape**"* ]]
  [[ "$output" == *"## Private"* && "$output" != *"Secret taxes"* ]]
  [[ "$output" != *"- [ ]"* ]]
  run pjm report --out "$HOME/out/report.md"
  [ -s "$HOME/out/report.md" ]
}

@test "dispatch sends only what is ready and tagged, once, in a note Firstmate can read" {
  answer software 0.9 2.5 0.9 0.1
  pull "a.md|7|Agreed thing #go|go" "a.md|8|Waiting thing"
  TYPESAFE_API_KEY=k pjm judge >/dev/null

  run pjm dispatch -n
  [ "$status" -eq 0 ]
  [ ! -s "$FM_LOG" ]
  run cat "$STATE"/outbox/*.md
  [ "${lines[0]}" = "# Agreed thing (project widget)" ]
  [[ "$output" == *'Context: from the note a.md, under "Work".'* ]]
  [[ "$output" == *"Source: vault notes, line 7."* ]]
  [[ "$output" == *"Delivery: ship, local-only, yolo off."* ]]
  [[ "$output" != *"Waiting thing"* ]]

  run pjm dispatch </dev/null
  [ "$status" -eq 1 ]
  [[ "$output" == *"pass -y"* ]]
  run pjm dispatch -y --json
  [ "$status" -eq 0 ]
  [[ "$output" == *'"sent":"1"'* ]]
  [ "$(grep -c '^note ' "$FM_LOG")" -eq 1 ]
  [ "$(ls "$STATE/outbox/sent" | wc -l | tr -d ' ')" -eq 1 ]
  run pjm dispatch -y
  [[ "$output" == *"nothing to dispatch"* ]]
  [ "$(grep -c '^note ' "$FM_LOG")" -eq 1 ]
  run pjm list --json
  [[ "$output" == *'"sent":"yes"'* ]]
}

@test "dispatch leaves out an item with no project, and keeps a note Firstmate did not take" {
  answer software 0.9 2.5 0.9 0.1
  pull "a.md|1|Agreed thing #go|go"
  TYPESAFE_API_KEY=k pjm judge >/dev/null
  : > "$CONF/config.yml"
  run pjm dispatch -y
  [[ "$output" == *"no project for the space 'acme/dev'"* && "$output" == *"nothing to dispatch"* ]]

  printf 'projects:\n  acme/dev: widget\n' > "$CONF/config.yml"
  touch "$FM_LOG.fail"
  run pjm dispatch -y
  [ "$status" -eq 1 ]
  [ "$(ls "$STATE"/outbox/*.md | wc -l | tr -d ' ')" -eq 1 ]
  [ ! -s "$STATE/dispatched.jsonl" ]
}

@test "the options every tool takes, and an unknown command" {
  run pjm --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"dispatch"* && "$output" == *"The loop:"* ]]
  run pjm bogus
  [ "$status" -eq 64 ]
  run pjm judge --limit many
  [ "$status" -eq 64 ]
}
