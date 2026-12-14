#!/usr/bin/env bats
SCRIPT="${BATS_TEST_DIRNAME}/install.sh"

# curl and skill-kit are stubs: curl hands back a one-line installer for each kit, and
# skill-kit leaves the init script and the domain file a real sync would.
setup() {
  DIR="$(mktemp -d)"
  mkdir -p "$DIR/bin" "$DIR/repo"
  export LOG="$DIR/log"
  : > "$LOG"
  export SKILL_KIT_BIN="$DIR/bin"
  export PATH="$DIR/bin:$PATH"
  cat > "$DIR/bin/curl" <<'STUB'
#!/bin/sh
for url in "$@"; do :; done
case $url in
  */skill-kit/main/install.sh) echo 'echo "skill-kit-installer" >> "$LOG"' ;;
  */.github/main/install.sh) echo 'echo "workflows $#" >> "$LOG"; for a in "$@"; do echo "arg <$a>" >> "$LOG"; done' ;;
  *) echo "curl stub: unexpected $url" >&2; exit 22 ;;
esac
STUB
  cat > "$DIR/bin/skill-kit" <<'STUB'
#!/bin/sh
echo "skill-kit $*" >> "$LOG"
mkdir -p .agents/refs .agents/skills/init/scripts
echo "$1" > .agents/refs/domain
echo 'echo "init in $(basename "$PWD")" >> "$LOG"' > .agents/skills/init/scripts/init.sh
STUB
  chmod +x "$DIR/bin/curl" "$DIR/bin/skill-kit"
  cd "$DIR/repo" || exit
}

teardown() { rm -rf "$DIR"; }

@test "runs each kit's installer in order, in a directory that is not a repo yet" {
  run sh "$SCRIPT"
  [ "$status" -eq 0 ]
  [ -d .git ]
  [ "$(cat "$LOG")" = "skill-kit-installer
skill-kit code sync
init in repo
workflows 0" ]
}

@test "syncs the domain named first" {
  run sh "$SCRIPT" story
  [ "$status" -eq 0 ]
  grep -qx "skill-kit story sync" "$LOG"
}

@test "keeps the domain a previous sync recorded" {
  git init -q .
  mkdir -p .agents/refs
  echo game > .agents/refs/domain
  run sh "$SCRIPT" --review
  [ "$status" -eq 0 ]
  grep -qx "skill-kit game sync" "$LOG"
}

@test "passes every other option to the workflow installer as written" {
  run sh "$SCRIPT" code --review --provider codex --ref "feature x" --ruleset
  [ "$status" -eq 0 ]
  [ "$(grep -A5 '^workflows' "$LOG")" = "workflows 6
arg <--review>
arg <--provider>
arg <codex>
arg <--ref>
arg <feature x>" ]
  grep -qx "arg <--ruleset>" "$LOG"
}

@test "--no-workflows stops after the mise + make layer" {
  run sh "$SCRIPT" music --no-workflows
  [ "$status" -eq 0 ]
  grep -q "^init in" "$LOG"
  run grep -q "^workflows" "$LOG"
  [ "$status" -ne 0 ]
}

@test "runs from a subdirectory against the repo root" {
  git init -q .
  mkdir sub
  cd sub
  run sh "$SCRIPT" --no-workflows
  [ "$status" -eq 0 ]
  [ -f ../.agents/refs/domain ]
  [ ! -e .agents ]
}

@test "stops when a kit's installer fails" {
  printf '#!/bin/sh\nexit 1\n' > "$DIR/bin/skill-kit"
  run sh "$SCRIPT"
  [ "$status" -ne 0 ]
  run grep -q "^workflows" "$LOG"
  [ "$status" -ne 0 ]
}

@test "--help prints the usage and changes nothing" {
  run sh "$SCRIPT" --help
  [ "$status" -eq 0 ]
  [[ "$output" == usage:* ]]
  [ ! -s "$LOG" ]
  [ ! -d .git ]
}

@test "stops when an installer cannot be downloaded" {
  printf '#!/bin/sh\nexit 22\n' > "$DIR/bin/curl"
  run sh "$SCRIPT"
  [ "$status" -ne 0 ]
  [ ! -s "$LOG" ]
}
