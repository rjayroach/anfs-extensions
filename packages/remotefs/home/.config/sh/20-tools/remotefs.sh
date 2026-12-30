# remotefs.sh — remotefs's completion and `remotefs cd` (rjayroach/remotefs), in either shell.

anfs_complete remotefs

# remotefs's own function: with a label, `remotefs cd` mounts what is not mounted yet, so
# `remotefs cd web1` is all it takes to be there; the cd itself is core's (_anfs_cd_try: where
# `remotefs path` says)
remotefs() {
  if [ "${1:-}" = cd ] && [ $# -ge 2 ]; then
    # -q: only a row that failed or was refused, and on stderr, so the cd is all you see
    command remotefs up -q "$2" >&2 || return $?
  fi
  if _anfs_cd_try remotefs "$@"; then return "$_anfs_cd_rc"; fi
  command remotefs "$@"
}
