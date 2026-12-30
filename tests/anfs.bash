# anfs.bash: where anfs's own sources are, for the tests of a package over one of anfs's
# (rjayroach/reference-zsh over anfs/zsh, rjayroach/reference-nvim over anfs/nvim). HERE is this
# checkout, STACK anfs's extensions (anfs/extensions) and ANFS_TEST_CORE anfs's kernel.
# ANFS_TEST_EXTENSIONS and ANFS_TEST_CORE (or ANFS_TEST_LIB, the kernel's distro/lib/anfs) override
# them; else the checkouts in the sources' layout beside this one (sources/<org>/<label>:
# ../../anfs/<label>), else the installed ones (sources/anfs/<label> under XDG_DATA_HOME).
#   load ../../../tests/anfs        (from packages/<name>/tests)
HERE="$(cd "$BATS_TEST_DIRNAME/../../.." && pwd)"
_anfs_source() {
  local d
  for d in "$HERE/../../anfs/$1" "${XDG_DATA_HOME:-$HOME/.local/share}/anfs/sources/anfs/$1"; do
    [ -d "$d/packages" ] && { (cd "$d" && pwd); return; }
  done
  echo "$d"
}
STACK="${ANFS_TEST_EXTENSIONS:-$(_anfs_source extensions)}"
if [ -z "${ANFS_TEST_CORE:-}" ] && [ -n "${ANFS_TEST_LIB:-}" ]; then ANFS_TEST_CORE="$(cd "$ANFS_TEST_LIB/../../.." && pwd)"; fi
ANFS_TEST_CORE="${ANFS_TEST_CORE:-$(_anfs_source kernel)}"
export ANFS_TEST_CORE
