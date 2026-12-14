#!/bin/sh
# Put omni-stove's shared setup into the repo this runs in, by calling each kit's own
# installer: skill-kit (skills, hooks, and through its init skill the mise + make layer)
# and omni-stove/.github (the shared workflows, labels and ruleset). Nothing is copied
# from this repo, so the result is always what the kits currently generate, and running
# it again brings an existing repo up to date.
# Usage: curl -fsSL https://raw.githubusercontent.com/omni-stove/starter/main/install.sh | sh -s -- [domain] [options]
set -eu

SKILL_KIT_INSTALL="https://raw.githubusercontent.com/${SKILL_KIT_REPO_SLUG:-omni-stove/skill-kit}/main/install.sh"
WORKFLOWS_INSTALL="https://raw.githubusercontent.com/${OMNI_STOVE_GITHUB_REPO:-omni-stove/.github}/main/install.sh"

usage() {
	cat <<'USAGE'
usage: install.sh [domain] [--no-workflows] [options for omni-stove/.github install.sh]

  domain           skill-kit domain: code (default) | game | story | music.
                   A repo synced before keeps its domain when none is given.
  --no-workflows   leave .github/workflows alone (skill-kit and mise + make only)
  -h, --help       this help

  Every other option goes to omni-stove/.github's install.sh as written, e.g.
  --review --fix --auto-merge --issue-worker --unblock --ruleset. Its --help lists them:
    curl -fsSL https://raw.githubusercontent.com/omni-stove/.github/main/install.sh | bash -s -- --help
USAGE
}

die() { echo "starter: $*" >&2; exit 1; }
step() { printf '\n==> %s\n' "$1"; }

domain=""
workflows=true
case "${1:-}" in
code | game | story | music) domain=$1; shift ;;
esac
# The remaining arguments are rebuilt in place so that the ones meant for the workflow
# installer reach it with their quoting intact.
n=$#
while [ "$n" -gt 0 ]; do
	arg=$1
	shift
	n=$((n - 1))
	case $arg in
	--no-workflows) workflows=false ;;
	-h | --help) usage; exit 0 ;;
	*) set -- "$@" "$arg" ;;
	esac
done

command -v git >/dev/null 2>&1 || die "git is not installed"
command -v curl >/dev/null 2>&1 || die "curl is not installed"
if [ "$workflows" = true ]; then
	command -v bash >/dev/null 2>&1 || die "bash is not installed (omni-stove/.github's install.sh needs it; pass --no-workflows to skip it)"
fi

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
	git init -q
	echo "created	.git"
fi
cd "$(git rev-parse --show-toplevel)"

[ -n "$domain" ] || domain=$(cat .agents/refs/domain 2>/dev/null || true)
[ -n "$domain" ] || domain=code

# Each installer is saved before it runs: piped straight into a shell, a failed download
# would run as an empty script and pass.
script=$(mktemp)
trap 'rm -f "$script"' EXIT

step "skill-kit ($domain)"
export PATH="${SKILL_KIT_BIN:-$HOME/.local/bin}:$PATH"
# The installer pulls an existing checkout, so this also brings the kit up to date.
curl -fsSL "$SKILL_KIT_INSTALL" >"$script"
sh "$script"
skill-kit "$domain" sync

step "mise + make (skill-kit's init)"
sh .agents/skills/init/scripts/init.sh

if [ "$workflows" = true ]; then
	step "workflows (omni-stove/.github)"
	curl -fsSL "$WORKFLOWS_INSTALL" >"$script"
	bash "$script" "$@"
fi

step "next"
command -v mise >/dev/null 2>&1 || echo "todo	install mise — https://mise.jdx.dev/getting-started.html"
echo "todo	resolve the lines above that start with todo, target or tool"
echo "todo	run make setup, then commit"
echo "With a coding agent in this repo, the init skill finishes the mise side and the automation skill the workflow side."
