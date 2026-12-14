#!/usr/bin/env bash
# Makes sure the mojo-syntax skill is loaded before Claude edits Mojo code.
#   PostToolUse on Skill:      records that mojo-syntax was loaded this session.
#   PreToolUse on file edits:  for a .mojo / .🔥 file, the first edit in a session
#                              without the skill is denied with an instruction to
#                              load it. Denies only once per session, so it can't loop.
set -euo pipefail
input=$(cat)
sid=$(jq -r '.session_id // "unknown"' <<<"$input")
dir="${TMPDIR:-/tmp}/kiln-mojo-skill"
mkdir -p "$dir"
marker="$dir/$sid"

case "$(jq -r '.hook_event_name // ""' <<<"$input")" in
  PostToolUse)
    if jq -r '.tool_input.skill // ""' <<<"$input" | grep -q 'mojo-syntax'; then
      touch "$marker"
    fi
    ;;
  PreToolUse)
    f=$(jq -r '.tool_input.file_path // .tool_input.notebook_path // ""' <<<"$input")
    case "$f" in
      *.mojo|*.🔥) ;;
      *) exit 0 ;;
    esac
    [ -e "$marker" ] && exit 0
    touch "$marker"
    jq -n '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny",
      permissionDecisionReason: "Load the mojo-syntax skill (Skill tool, mojo-skills:mojo-syntax) before editing Mojo: this repo tracks nightly Mojo and training data is stale. Then check this edit against it and retry."}}'
    ;;
esac
