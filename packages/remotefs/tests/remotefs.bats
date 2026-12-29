#!/usr/bin/env bats
# remotefs — offline: a temp HOME, and every program it drives is a stub on PATH. `sshfs` records
# its arguments and adds the mountpoint to $MOUNTED, which is what the stubbed mount table
# (findmnt on Linux, mount on macOS) reads; `ssh` and `df` answer as $SSH_RC and $DF_RC say.
#
#   bats packages/remotefs/tests/remotefs.bats

# not <command> [args...]: succeeds when the command fails. A bare `! command` fails a test only as
# its last line (bash's errexit ignores a negated command); a call to not fails it anywhere.
not() { ! "$@"; }

unset ANFS_JOB _ANFS_JOB_SAID  # a person's ANFS_JOB never reaches a test (lib/anfs/job.sh)

setup() {
  RFS="$BATS_TEST_DIRNAME/../home/.local/bin/remotefs"
  local lib="${ANFS_TEST_LIB:-${ANFS_LIB:-$(a=$(command -v anfs) && a=$(readlink -f "$a") && echo "${a%/*/*}/lib/anfs")}}"
  [[ -f "$lib/bash.sh" && -f "$lib/table.sh" ]] || skip "anfs's libraries are not installed at $lib"
  command -v yq >/dev/null || skip "yq is not installed"
  BIN="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$BATS_TEST_TMPDIR/home/.local/lib" "$BIN"
  ln -s "$(cd "$lib" && pwd -P)" "$BATS_TEST_TMPDIR/home/.anfs-lib"
  export ANFS_LIB="$(cd -P "$BATS_TEST_TMPDIR/home/.anfs-lib" && pwd)"
  HOME=$(cd "$BATS_TEST_TMPDIR/home" && pwd -P)
  XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share"
  XDG_STATE_HOME="$HOME/.local/state" XDG_CACHE_HOME="$HOME/.cache"
  unset ANFS_REMOTEFS_CONFIG ANFS_REMOTEFS_MOUNT_DIR ANFS_REMOTEFS_DEFAULT_OPTIONS ANFS_REMOTEFS_SSHFS ANFS_DEBUG ANFS_JSON
  unset ANFS_REMOTEFS_CONFIG_HOME ANFS_REMOTEFS_DATA_HOME ANFS_REMOTEFS_STATE_HOME ANFS_REMOTEFS_CACHE_HOME
  export HOME XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME XDG_CACHE_HOME
  export ANFS_LOG=off _ANFS_TABLE=tsv ANFS_REMOTEFS_MOUNT_TIMEOUT=2 ANFS_REMOTEFS_STAT_TIMEOUT=1
  export MOUNTED="$BATS_TEST_TMPDIR/mounted" ARGV="$BATS_TEST_TMPDIR/argv" OS=Linux
  : > "$MOUNTED"; : > "$ARGV"
  CONFIG="$XDG_CONFIG_HOME/anfs/tools/remotefs/mounts.yml"

  stub uname 'echo "$OS"'
  stub ssh 'echo "ssh $*" >> "$ARGV"; [ "${SSH_RC:-0}" = 0 ] || echo "Permission denied (publickey)." >&2; exit "${SSH_RC:-0}"'
  stub df 'exit "${DF_RC:-0}"'
  stub sshfs 'echo "sshfs $*" >> "$ARGV"
[ -z "${SSHFS_HANG:-}" ] || exec sleep 30
[ "${SSHFS_RC:-0}" = 0 ] || exit "$SSHFS_RC"
echo "$2" >> "$MOUNTED"'
  stub findmnt 'grep -qxF "$3" "$MOUNTED"'
  stub mount 'while read -r p; do echo "fuse-t:/x on $p (nfs, nodev)"; done < "$MOUNTED"'
  local un='[ "${UMOUNT_RC:-0}" = 0 ] || { echo "umount: $p: Resource busy" >&2; exit "$UMOUNT_RC"; }
echo "$0 $*" >> "$ARGV"
grep -vxF "$p" "$MOUNTED" > "$MOUNTED.tmp"; mv "$MOUNTED.tmp" "$MOUNTED"'
  stub fusermount3 'for p; do :; done'"
$un"
  stub umount 'for p; do :; done'"
$un"
  PATH="$BIN:$PATH"
  cd "$HOME"
}

# A stub on PATH: <name> <sh body>
stub() {
  printf '#!/bin/sh\n%s\n' "$2" > "$BIN/$1"
  chmod +x "$BIN/$1"
}

# A row of an action's plan or run (log.sh's anfs_change: THING CHANGE STATUS DETAIL) in $output:
# has_row <thing> <change> <status> [<detail, a glob>]
has_row() {
  local line t c st d
  while IFS= read -r line; do
    read -r t c st d <<< "$line" || true
    # shellcheck disable=SC2053 # the detail is a glob
    [[ "$t" == "$1" && "$c" == "$2" && "$st" == "$3" && ( -z "${4:-}" || "$d" == $4 ) ]] && return 0
  done <<< "$output"
  echo "no row: $*" >&2
  echo "$output" >&2
  return 1
}

MNT='~/.local/share/anfs/tools/remotefs/mnt'

@test "help lists the commands, and an unknown one is a usage error; the old names are gone" {
  run "$RFS" help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Commands:"* ]]
  [[ "$output" == *"up  "*"Mount what is not mounted yet"* ]]
  # a summary is one line; the rest is the command's own --help
  [[ "$output" == *"create, new  "*"Define a mount"$'\n'* ]]
  [[ "$output" == *"cd  "*"Go to a mountpoint, mounting it first"$'\n'* ]]
  [[ "$output" == *"remotefs help mounts"* ]]
  run "$RFS" up -h
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage: remotefs up [FLAGS] [LABEL…]"* ]]
  [[ "$output" == *"-a, --all"* ]]
  run "$RFS" help mounts
  [ "$status" -eq 0 ]
  [[ "$output" == *"Definitions:"*"States:"*"ANFS_REMOTEFS_SSHFS"* ]]
  run "$RFS" bogus
  [ "$status" -eq 64 ]
  for old in add mount umount; do
    run "$RFS" "$old" web1
    [ "$status" -eq 64 ]
  done
}

@test "create: the label is the host, the mountpoint is <label> in XDG data (remotefs/mnt)" {
  run "$RFS" create web1
  [ "$status" -eq 0 ]
  has_row '~/.config/anfs/tools/remotefs/mounts.yml' create done "no mounts were defined"
  has_row web1 create done "web1: at $MNT/web1, options reconnect*"
  [[ "$output" == *"Defined web1"*"next: remotefs up web1" ]]
  run "$RFS" list
  [ "$output" = "web1"$'\t'"web1:"$'\t'"$MNT/web1"$'\t'"unmounted" ]
  run env -u _ANFS_TABLE "$RFS" ls --json
  [ "$output" = "[{\"label\":\"web1\",\"remote\":\"web1:\",\"mountpoint\":\"$HOME/.local/share/anfs/tools/remotefs/mnt/web1\",\"state\":\"unmounted\"}]" ]
}

@test "list takes the list flags: a pattern over LABEL, a filter, --columns" {
  "$RFS" create web1 >/dev/null
  "$RFS" new db1 db1:/srv >/dev/null
  run "$RFS" ls 'web*'
  [ "$output" = "web1"$'\t'"web1:"$'\t'"$MNT/web1"$'\t'"unmounted" ]
  run "$RFS" ls --remote='*:/srv' --columns=label,state
  [ "$output" = "db1"$'\t'"unmounted" ]
  run "$RFS" ls --state=mounted
  [ "$status" -eq 0 ] && [ -z "$output" ]
  run "$RFS" ls --sort=label --columns=label
  [ "$output" = $'db1\nweb1' ]
}

@test "~/mnt, the old default, while it is a directory and the XDG place is not there; else XDG" {
  mkdir "$HOME/mnt"
  run env -u _ANFS_TABLE "$RFS" path
  [ "$output" = "$HOME/mnt" ]
  mkdir -p "$XDG_DATA_HOME/anfs/tools/remotefs/mnt"
  run env -u _ANFS_TABLE "$RFS" path
  [ "$output" = "$XDG_DATA_HOME/anfs/tools/remotefs/mnt" ]
}

@test "ANFS_REMOTEFS_MOUNT_DIR=~/remote in remotefs.local.env: the loader expands the ~" {
  mkdir -p "$XDG_CONFIG_HOME/anfs/tools/remotefs"
  printf 'ANFS_REMOTEFS_MOUNT_DIR=~/remote\n' > "$XDG_CONFIG_HOME/anfs/tools/remotefs/remotefs.local.env"
  run "$RFS" create web1
  [ "$status" -eq 0 ]
  run env -u _ANFS_TABLE "$RFS" ls --json
  [[ "$output" == *"\"mountpoint\":\"$HOME/remote/web1\""* ]]
}

@test "create: a remote, a mountpoint kept with its ~, options, no defaults" {
  run "$RFS" create web1-logs web1:/var/log "$HOME/logs" -o ro -o Port=2222 --no-defaults
  [ "$status" -eq 0 ]
  [ "$(yq -r '.web1-logs.mountpoint' "$CONFIG")" = "~/logs" ]
  run "$RFS" show web1-logs
  [ "$output" = "Name: web1-logs
Remote: web1:/var/log
Mountpoint: ~/logs
State: unmounted
Command: sshfs web1:/var/log ~/logs -o ro -o Port=2222

Options:
  - ro
  - Port=2222" ]
  # --json: the list's keys, then options, command and its words, paths whole
  run "$RFS" show web1-logs --json
  [ "$(yq -p json -o json -I0 'keys' <<< "$output")" = '["label","remote","mountpoint","state","options","command","argv"]' ]
  [ "$(yq -p json -r '.mountpoint' <<< "$output")" = "$HOME/logs" ]
  [ "$(yq -p json -r '.argv[2]' <<< "$output")" = "$HOME/logs" ]
  [ "$(yq -p json -r '.options | join(",")' <<< "$output")" = "ro,Port=2222" ]
}

@test "create refuses a label that exists, one that is not a label, a remote that is not one" {
  "$RFS" create web1
  run "$RFS" create web1
  [ "$status" -eq 73 ]
  run "$RFS" create Web/1
  [ "$status" -eq 64 ]
  run "$RFS" create web2 nocolon
  [ "$status" -eq 64 ]
}

@test "up: checks ssh first, then sshfs with the reconnect options; again is kept" {
  "$RFS" create web1 admin@web1:/srv -o Port=2222 -o ro
  run "$RFS" up web1
  [ "$status" -eq 0 ]
  has_row web1 update done "mounted admin@web1:/srv at $MNT/web1"
  [[ "$output" == *"Mounted 1 mount"*"next: remotefs down web1" ]]
  [ "$(sed -n 1p "$ARGV")" = "ssh -o BatchMode=yes -o ConnectTimeout=5 -o ServerAliveInterval=15 -o ServerAliveCountMax=3 -o Port=2222 admin@web1 true" ]
  [ "$(sed -n 2p "$ARGV")" = "sshfs admin@web1:/srv $HOME/.local/share/anfs/tools/remotefs/mnt/web1 -o reconnect -o ServerAliveInterval=15 -o ServerAliveCountMax=3 -o Port=2222 -o ro" ]
  run "$RFS" list
  [[ "$output" == *$'\t'"mounted" ]]
  run "$RFS" up web1
  [ "$status" -eq 0 ]
  has_row web1 keep done "mounted at $MNT/web1 already"
  [ "$(grep -c '^sshfs' "$ARGV")" -eq 1 ]
}

@test "up: a host that cannot be logged in to never reaches sshfs" {
  "$RFS" create web1
  SSH_RC=255 run "$RFS" up web1
  [ "$status" -eq 1 ]
  has_row web1 update failed "cannot log in to web1 over ssh: Permission denied*"
  not grep -q '^sshfs' "$ARGV"
  [ ! -d "$HOME/.local/share/anfs/tools/remotefs/mnt/web1" ]
}

@test "up: sshfs failing, or never returning, is a failed row and leaves no directory" {
  "$RFS" create web1
  SSHFS_RC=1 run "$RFS" up web1
  [ "$status" -eq 1 ]
  has_row web1 update failed "sshfs could not mount web1: (exit 1)"
  SSHFS_HANG=1 run "$RFS" up web1
  [ "$status" -eq 1 ]
  has_row web1 update failed "sshfs did not finish mounting within 2s"
  [ ! -d "$HOME/.local/share/anfs/tools/remotefs/mnt/web1" ]
}

@test "up --all: one that fails does not stop the rest; an unknown label is refused" {
  "$RFS" create web1
  "$RFS" create web2
  stub ssh 'case "$*" in *web1*) exit 255 ;; esac'
  run "$RFS" up --all
  [ "$status" -eq 1 ]
  has_row web1 update failed
  has_row web2 update done "mounted web2: at*"
  run "$RFS" up
  [ "$status" -eq 64 ]
  run "$RFS" up nope
  [ "$status" -eq 1 ]
  has_row nope skip refused "no mount named nope*"
}

@test "up: no sshfs is 69; under -n a refused row" {
  "$RFS" create web1
  ANFS_REMOTEFS_SSHFS=no-sshfs run "$RFS" up web1
  [ "$status" -eq 69 ]
  [[ "$output" == *"no-sshfs is required"* ]]
  ANFS_REMOTEFS_SSHFS=no-sshfs run "$RFS" up -n web1
  [ "$status" -eq 1 ]
  has_row web1 skip refused "no-sshfs is not here*"
}

@test "stale: mounted but not answering; up refuses it, down clears it" {
  "$RFS" create web1
  "$RFS" up web1
  DF_RC=1 run "$RFS" list
  [[ "$output" == *$'\t'"stale" ]]
  DF_RC=1 run "$RFS" up web1
  [ "$status" -eq 1 ]
  has_row web1 skip refused "*not answering: remotefs down web1 clears it"
  DF_RC=1 run "$RFS" down web1
  [ "$status" -eq 0 ]
  run "$RFS" list
  [[ "$output" == *$'\t'"unmounted" ]]
}

@test "down: fusermount3 on Linux, -z with --force, and the default mountpoint goes; again is kept" {
  "$RFS" create web1
  "$RFS" up web1
  UMOUNT_RC=1 run "$RFS" down web1
  [ "$status" -eq 1 ]
  has_row web1 update failed "could not unmount $MNT/web1: Resource busy (-f to force)"
  run "$RFS" down web1 -f
  [ "$status" -eq 0 ]
  has_row web1 update done "unmounted from $MNT/web1 (fusermount -uz), its empty mountpoint removed"
  [[ "$output" == *"Unmounted 1 mount"*"next: remotefs up web1" ]]
  grep -q "fusermount3 -uz $HOME/.local/share/anfs/tools/remotefs/mnt/web1" "$ARGV"
  [ ! -d "$HOME/.local/share/anfs/tools/remotefs/mnt/web1" ]
  run "$RFS" down web1
  [ "$status" -eq 0 ]
  has_row web1 keep done "not mounted"
}

@test "macOS: the volume is named after the label, and down is umount" {
  export OS=Darwin
  "$RFS" create web1
  run "$RFS" up web1
  [ "$status" -eq 0 ]
  grep -q -- "-o volname=web1" "$ARGV"
  run "$RFS" list
  [[ "$output" == *$'\t'"mounted" ]]
  run "$RFS" down --all
  [ "$status" -eq 0 ]
  has_row web1 update done "unmounted from $MNT/web1 (umount)*"
  grep -q "umount $HOME/.local/share/anfs/tools/remotefs/mnt/web1" "$ARGV"
}

@test "remove: refused while mounted, unless forced" {
  "$RFS" create web1
  "$RFS" up web1
  run "$RFS" remove web1
  [ "$status" -eq 1 ]
  has_row web1 skip refused "mounted at $MNT/web1: unmount it first (remotefs down web1), or -f"
  [ "$(yq -r '.web1.remote' "$CONFIG")" = "web1:" ]
  run "$RFS" rm -f web1
  [ "$status" -eq 0 ]
  has_row web1 update done "unmounted from*"
  has_row web1 remove done "its entry: web1: at $MNT/web1"
  [[ "$output" == *"Forgot 1 mount"* ]]
  [ ! -s "$MOUNTED" ]
  run "$RFS" path web1
  [ "$status" -eq 1 ]
}

@test "path and completion" {
  "$RFS" create web1
  "$RFS" create web1-logs web1:/var/log
  run "$RFS" path web1-logs
  [ "$output" = "$HOME/.local/share/anfs/tools/remotefs/mnt/web1-logs" ]
  run "$RFS" __complete up ""
  [ "$output" = "web1"$'\n'"web1-logs" ]
}

@test "path with no label is where mounts go" {
  run "$RFS" path
  [ "$output" = "$HOME/.local/share/anfs/tools/remotefs/mnt" ]
}

@test "--json: the rows, a result per label, the summary and the next, and nothing else (JSON Lines)" {
  local m="$HOME/.local/share/anfs/tools/remotefs/mnt"
  run env -u _ANFS_TABLE "$RFS" create web1 --json
  [ "$status" -eq 0 ]
  [ "$(yq -p json -o tsv 'select(.item) | [.item, .change, .status]' <<< "$output" | tail -1)" = $'web1\tcreate\tdone' ]
  [[ "$output" == *"{\"result\":{\"label\":\"web1\",\"remote\":\"web1:\",\"mountpoint\":\"$m/web1\"}}"* ]]
  "$RFS" create web2
  run "$RFS" up --all --json
  [ "$(yq -p json -o tsv 'select(.item) | [.item, .status, .undo]' <<< "$output")" = $'web1\tdone\tremotefs down web1\nweb2\tdone\tremotefs down web2' ]
  [[ "$output" == *"{\"result\":{\"label\":\"web1\",\"mountpoint\":\"$m/web1\",\"state\":\"mounted\"}}"* ]]
  [[ "$output" == *"{\"result\":{\"label\":\"web2\",\"mountpoint\":\"$m/web2\",\"state\":\"mounted\"}}"* ]]
  # nothing but JSON
  yq -p json -o json '.' <<< "$output" >/dev/null
  run "$RFS" down web1 --json
  [[ "$output" == *"{\"result\":{\"label\":\"web1\",\"mountpoint\":\"$m/web1\",\"state\":\"unmounted\"}}"* ]]
  run "$RFS" remove web2 -f --json
  [[ "$output" == *"{\"result\":{\"label\":\"web2\",\"removed\":true}}"* ]]
  [ "$(yq -p json -o tsv 'select(.item) | [.change, .status]' <<< "$output")" = $'update\tdone\nremove\tdone' ]
}

@test "cd: the shell function mounts and changes directory; the command alone cannot" {
  run "$RFS" cd web1
  [ "$status" -eq 69 ]
  [[ "$output" == *'remotefs cd needs the shell function: open a new shell (zsh: zsrc), or: cd "$(remotefs path web1)"'* ]]
  "$RFS" create web1
  mkdir -p "$HOME/.local/bin"
  ln -s "$RFS" "$HOME/.local/bin/remotefs"
  # core's shell init: anfs_complete reads remotefs's cd from its __schema; _anfs_cd does the cd
  local sh="$ANFS_LIB/../../packages/core/home/.config/sh/10-lib"
  [[ -f "$sh/anfs.sh" ]] || skip "anfs/core's shell library is not beside $ANFS_LIB"
  INIT="PATH=\"\$HOME/.local/bin:\$PATH\" ANFS_CLI_SHELL=bash _ANFS_SHELL_LIB='$ANFS_LIB'; . '$sh/anfs-shell.sh'; . '$sh/anfs.sh'"
  # The stubbed sshfs mounts nothing, so the mountpoint is the empty directory up made; -q: the
  # cd is all there is to see
  run bash -c "$INIT; source '$BATS_TEST_DIRNAME/../home/.config/sh/20-tools/remotefs.sh'; remotefs cd web1 && pwd; remotefs cd && pwd"
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "$HOME/.local/share/anfs/tools/remotefs/mnt/web1" ]
  [ "${lines[1]}" = "$HOME/.local/share/anfs/tools/remotefs/mnt" ]
  [ "${#lines[@]}" -eq 2 ]
  grep -qxF "$HOME/.local/share/anfs/tools/remotefs/mnt/web1" "$MOUNTED"
  # a mount that fails says why, and there is no cd
  SSH_RC=255 run bash -c "$INIT; source '$BATS_TEST_DIRNAME/../home/.config/sh/20-tools/remotefs.sh'; cd /; remotefs down web1 >/dev/null; remotefs cd web1 && pwd"
  [ "$status" -eq 1 ]
  [[ "$output" == *"cannot log in to web1 over ssh"* ]]
}

@test "remotefs config: list, set and get on a temp home (core's lib/anfs/config.sh)" {
  [[ -f "$HOME/.anfs-lib/config.sh" ]] || skip "this core's lib/anfs has no config.sh"
  mkdir -p "$XDG_CONFIG_HOME/anfs/tools/remotefs"
  cp "$BATS_TEST_DIRNAME/../home/.config/anfs/tools/remotefs/remotefs.env" "$XDG_CONFIG_HOME/anfs/tools/remotefs/"
  run "$RFS" config list
  [ "$status" -eq 0 ]
  [[ "$output" == *"ANFS_REMOTEFS_SSHFS"$'\t'"sshfs"$'\t'"default"* ]]
  run "$RFS" config set ANFS_REMOTEFS_SSHFS=/opt/sshfs
  [ "$status" -eq 0 ]
  grep -qx "ANFS_REMOTEFS_SSHFS=/opt/sshfs" "$XDG_CONFIG_HOME/anfs/tools/remotefs/remotefs.local.env"
  run "$RFS" config show ANFS_REMOTEFS_SSHFS
  [ "$output" = "/opt/sshfs" ]
}

# Everything under HOME but the lists' cache, with mounts.yml's contents and the mount table
snapshot() { (cd "$HOME" && find . -path ./.cache -prune -o -print | LC_ALL=C sort; cat "$CONFIG" "$MOUNTED" 2>/dev/null || true); }

@test "-n on create, up, down and remove: the plan's rows, nothing changed, no sshfs, ssh or umount run" {
  local before
  before=$(snapshot)
  run "$RFS" create -n web1 -o Port=2222
  [ "$status" -eq 0 ] || { echo "$output"; return 1; }
  has_row '~/.config/anfs/tools/remotefs/mounts.yml' create plan "no mounts are defined yet"
  has_row web1 create plan "web1: at $MNT/web1, options reconnect ServerAliveInterval=15 ServerAliveCountMax=3 Port=2222; nothing is mounted"
  [[ "$output" == *"Would define web1; nothing is changed (-n)"*"next: remotefs create web1 -o Port=2222" ]]
  [ "$(snapshot)" = "$before" ]

  "$RFS" create web1 >/dev/null
  "$RFS" create db1 db1:/srv >/dev/null
  before=$(snapshot)
  : > "$ARGV"
  run "$RFS" up -n web1
  [ "$status" -eq 0 ] || { echo "$output"; return 1; }
  has_row web1 update plan "web1: at $MNT/web1, the mountpoint made, once ssh logs in to web1 without asking: sshfs web1: $MNT/web1 -o reconnect*"
  [[ "$output" == *"Would mount 1 mount; nothing is changed (-n)"* ]]
  [ "$(snapshot)" = "$before" ]
  [ ! -s "$ARGV" ]

  "$RFS" up web1 >/dev/null
  before=$(snapshot)
  : > "$ARGV"
  run "$RFS" up --dry-run --all
  has_row web1 keep plan "mounted at $MNT/web1 already"
  has_row db1 update plan "db1:/srv at $MNT/db1*"
  run "$RFS" down -n --all
  [ "$status" -eq 0 ]
  has_row web1 update plan "unmounted from $MNT/web1 (fusermount -u), the mountpoint removed when empty (remotefs made it)"
  not has_row db1 keep plan 2>/dev/null
  run "$RFS" down -n db1
  [ "$status" -eq 0 ]
  has_row db1 keep plan "not mounted"
  run "$RFS" remove -n web1 db1
  [ "$status" -eq 1 ]
  has_row web1 skip refused "mounted at $MNT/web1: unmount it first (remotefs down web1), or -f"
  has_row db1 remove plan "its entry: db1:/srv at $MNT/db1"
  run "$RFS" rm -n -f web1
  [ "$status" -eq 0 ]
  has_row web1 update plan "unmounted from $MNT/web1 (fusermount -uz)* (-f: it is mounted)"
  has_row web1 remove plan "its entry: web1: at $MNT/web1"
  [ "$(snapshot)" = "$before" ]
  [ ! -s "$ARGV" ]
}
