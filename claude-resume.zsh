# A session that ran a clodex model only resumes through `clodex claude`, while herdr, the
# session parker and hand-typed resumes all run plain `claude` in an interactive shell.
# clodex starts the claude binary itself, never this function, so it cannot recurse.
claude() {
  if (( $+commands[clodex] )) && _claude_resume_needs_clodex "$@"; then
    clodex claude "$@"
  else
    command claude "$@"
  fi
}

# True when the arguments resume a session with a non-Claude turn, or one that cannot be
# identified up front (picker, search term, --continue); clodex passes Claude models through.
_claude_resume_needs_clodex() {
  local id resuming=0
  while (( $# )); do
    case $1 in
      --) break ;;
      -c|--continue) resuming=1 ;;
      -r|--resume) resuming=1; [[ $2 != -* ]] && id=$2 ;;
      --resume=*) resuming=1; id=${1#*=} ;;
    esac
    shift
  done
  (( resuming )) || return 1
  [[ -n $id ]] || return 0

  local -a transcripts
  transcripts=(${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects/*/$id.jsonl(N))
  (( $#transcripts )) || return 0

  jq -en 'any(inputs | select(.type == "assistant") | .message.model // empty;
    . != "<synthetic>" and (contains("claude") | not))' $transcripts >/dev/null 2>&1
  # 1 is jq's "no such turn"; an unreadable transcript goes through clodex too.
  (( $? != 1 ))
}
