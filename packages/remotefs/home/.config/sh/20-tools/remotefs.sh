# remotefs.sh — remotefs's completion and `remotefs cd` (anfs/remotefs), in either shell.

anfs_complete remotefs

# Wrapper to handle `remotefs cd` since subshells can't change parent directory. With a label it
# mounts what is not mounted yet, so `remotefs cd web1` is all it takes to be there.
remotefs() {
  if [[ "${1:-}" == "cd" ]]; then
    shift
    local dir
    if [[ $# -eq 0 ]]; then
      dir=$(command remotefs path) || return $?
    else
      # -q: only a row that failed or was refused, and on stderr, so the cd is all you see
      command remotefs up -q "$1" >&2 || return $?
      dir=$(command remotefs path "$1") || return $?
    fi
    builtin cd "$dir"
  else
    command remotefs "$@"
  fi
}
