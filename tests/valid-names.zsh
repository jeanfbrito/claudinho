#!/usr/bin/env zsh
# Check _claudinho_valid. A name starts with a letter, digit, '_' or '-'.
# Later characters may also be '.'. Empty and a leading dot are rejected.
# A slash is rejected in every locale. Do not use a non-ASCII letter as a
# reject: [A-Za-z] can match it under en_US.utf8.
# Exit non-zero and print a diagnostic if any result diverges.
emulate zsh

script=${0:A}
root=${script:h:h}
src="$root/claudinho.zsh"
tmp=$(mktemp -d) || {
  print -r -- "FAIL: mktemp failed" >&2
  exit 1
}
trap 'rm -rf "$tmp"' EXIT
export CLAUDINHO_DIR="$tmp/config"

if [[ ! -r "$src" ]]; then
  print -r -- "FAIL: cannot read $src" >&2
  exit 1
fi
source "$src" || {
  print -r -- "FAIL: cannot source $src" >&2
  exit 1
}
if [[ $(whence -w _claudinho_valid) != '_claudinho_valid: function' ]]; then
  print -r -- "FAIL: _claudinho_valid is not a function after source" >&2
  exit 1
fi

typeset -i fails=0 checks=0

check() {
  emulate -L zsh
  local name="$1" want="$2" got=0 got_out got_err want_err=""
  local outf="$tmp/out" errf="$tmp/err"

  : >"$outf"
  : >"$errf"
  _claudinho_valid "$name" >"$outf" 2>"$errf" || got=$?
  got_out=$(<"$outf")
  got_err=$(<"$errf")
  if (( want != 0 )); then
    want_err="claudinho: bad provider name '${name}'. Use letters, digits, '.', '-' or '_'."
  fi
  checks+=1
  if (( got == want )) && [[ -z "$got_out" && "$got_err" == "$want_err" ]]; then
    return 0
  fi
  fails+=1
  print -r -- "FAIL: $(printf %q "$name") status=$got want=$want" >&2
  if [[ -n "$got_out" ]]; then
    print -r -- "  stdout=$(printf %q "$got_out")" >&2
  fi
  if [[ "$got_err" != "$want_err" ]]; then
    print -r -- "  stderr=$(printf %q "$got_err")" >&2
    print -r -- "  want=$(printf %q "$want_err")" >&2
  fi
  return 0
}

# One case for each stable boundary. A1_b-c.d9 covers upper case and '.'.
check a 0
check 7 0
check _ 0
check - 0
check 'A1_b-c.d9' 0
check '' 1
check .hidden 1
check a/b 1
check 'café' 1

if (( fails > 0 )); then
  print -r -- "FAIL: $fails of $checks checks diverged" >&2
  exit 1
fi
print -r -- "ok: $checks checks"
