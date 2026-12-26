# Shared setup for pjm's tests.
#
# Every test runs the script straight out of the package, with HOME and the XDG dirs inside the
# per-test temp directory. anfs's libraries are the installed ones, linked into the test HOME.
# Nothing here reaches the network: curl is a stub that answers from $CURL_ANSWER and logs what it
# was given, and firstmate is a stub that logs the notes it is handed.

pjm_setup() {
  PJM="$BATS_TEST_DIRNAME/../home/.local/bin/pjm"
  local lib="${PJM_TEST_ANFS_LIB:-$HOME/.local/lib/anfs}"
  [[ -f "$lib/bash.sh" && -f "$lib/log.sh" ]] || skip "anfs's libraries are not installed at $lib"
  command -v jq >/dev/null 2>&1 || skip "jq is not installed"
  mkdir -p "$BATS_TEST_TMPDIR/home" "$BATS_TEST_TMPDIR/bin"
  HOME=$(cd "$BATS_TEST_TMPDIR/home" && pwd -P)
  XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share"
  XDG_STATE_HOME="$HOME/.local/state" XDG_CACHE_HOME="$HOME/.cache"
  unset ANFS_CONFIG_HOME ANFS_DATA_HOME ANFS_CACHE_HOME ANFS_STATE_HOME ANFS_DEBUG ANFS_JSON
  unset PJM_CONFIG_HOME PJM_DATA_HOME PJM_STATE_HOME PJM_CACHE_HOME PJM_IN_FNOX TYPESAFE_API_KEY
  export HOME XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME XDG_CACHE_HOME
  export ANFS_LOG=off   # no log file from tests (lib/anfs/log.sh)
  mkdir -p "$HOME/.local/lib"
  ln -s "$(cd "$lib" && pwd -P)" "$HOME/.local/lib/anfs"

  CONF="$XDG_CONFIG_HOME/anfs/tools/pjm"
  STATE="$XDG_STATE_HOME/anfs/tools/pjm"
  mkdir -p "$CONF"
  cp "$BATS_TEST_DIRNAME/../home/.config/anfs/tools/pjm/questions.json" "$CONF/questions.json"
  printf 'projects:\n  acme/dev: widget\n' > "$CONF/config.yml"

  export CURL_LOG="$BATS_TEST_TMPDIR/curl.log" CURL_ANSWER="$BATS_TEST_TMPDIR/answer.json"
  export CURL_CODE="$BATS_TEST_TMPDIR/code" FM_LOG="$BATS_TEST_TMPDIR/firstmate.log"
  : > "$CURL_LOG"; : > "$FM_LOG"; echo 200 > "$CURL_CODE"
  # curl: the body from stdin and the header file go to the log; $CURL_ANSWER goes to -o
  cat > "$BATS_TEST_TMPDIR/bin/curl" <<'STUB'
#!/usr/bin/env bash
out="" url="" header=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -o) out="$2"; shift 2 ;;
    -H) [[ "$2" == @* ]] && header=$(cat "${2#@}"); shift 2 ;;
    -w|-X|--max-time|--data-binary) shift 2 ;;
    -*) shift ;;
    *) url="$1"; shift ;;
  esac
done
{ echo "url $url"; echo "header $header"; echo "body $(cat)"; } >> "$CURL_LOG"
cp "$CURL_ANSWER" "$out" 2>/dev/null || : > "$out"
printf '%s 0.1' "$(cat "$CURL_CODE")"
STUB
  cat > "$BATS_TEST_TMPDIR/bin/firstmate" <<'STUB'
#!/usr/bin/env bash
[[ "$1" == note ]] || exit 0
{ echo "note $2"; cat "$2"; } >> "$FM_LOG"
[[ ! -e "$FM_LOG.fail" ]]
STUB
  chmod +x "$BATS_TEST_TMPDIR/bin"/*
  PATH="$BATS_TEST_TMPDIR/bin:$PATH"
  cd "$HOME" || return 1
}

pjm() { "$PJM" "$@"; }

# Pull items the way a source prints them: one "<file>|<line>|<text>[|<tags>]" per argument, all
# in the space acme/dev under the heading Work
pull() {
  local spec file line text tags json="["
  for spec in "$@"; do
    IFS='|' read -r file line text tags <<< "$spec"
    json+=$(jq -n -c --arg f "$file" --arg l "$line" --arg t "$text" --arg tags "$tags" \
      '{vault_id: "vvvvvvvvvv", vault: "notes", file: $f, line: $l, doc: null, space: "acme/dev",
        section: "Work", parent: null, tags: ($tags | split(" ") | map(select(. != ""))), text: $t}'),
  done
  printf '%s' "${json%,}]" | pjm pull --stdin >/dev/null
}

# What Jev says next: <kind> <confidence> <ready> <target> <owner>
answer() {
  jq -n --arg k "$1" --argjson c "$2" --argjson r "$3" --argjson t "$4" --argjson o "$5" \
    '{model: "jev-test", usage: {input_tokens: 100, output_tokens: 10},
      answers: {kind: {type: "choice", choice: $k, confidence: $c},
                ready: {type: "score", score: $r},
                names_target: {type: "noul", noul: $t},
                needs_owner: {type: "noul", noul: $o}}}' > "$CURL_ANSWER"
}

# The lane of the item whose text is <text>
lane() { pjm list --json | jq -r --arg t "$1" '.[] | select(.text == $t) | .lane'; }
