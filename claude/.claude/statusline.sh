#!/usr/bin/env bash
# Claude Code status line: dir, git branch, model, context window %, context window tokens,
# and tokens used today right-aligned.

input=$(cat)
cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd')
dir=$(basename "$cwd")
branch=$(git -C "$cwd" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null)
model=$(echo "$input" | jq -r '.model.display_name')
used=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
window=$(echo "$input" | jq -r '.context_window.current_usage
  | select(. != null)
  | (.input_tokens // 0) + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0)')

human() {
  awk -v n="$1" 'BEGIN {
    if (n >= 1000000) printf "%.1fM", n / 1000000
    else if (n >= 1000) printf "%.0fk", n / 1000
    else printf "%d", n
  }'
}

# Sums input + cache writes + output across every transcript today (local time).
# Cache reads are excluded since they re-count the same context on every turn.
# Scanning transcripts is slow, so the result is cached for 60s.
daily_tokens() {
  local cache="${TMPDIR:-/tmp}/claude-statusline-daily"
  local today
  today=$(date +%Y-%m-%d)
  if [ -f "$cache" ]; then
    local age=$(( $(date +%s) - $(stat -f %m "$cache") ))
    local cached_day cached_total
    read -r cached_day cached_total < "$cache"
    if [ "$age" -lt 60 ] && [ "$cached_day" = "$today" ]; then
      echo "$cached_total"
      return
    fi
  fi

  local total
  total=$(find "$HOME/.claude/projects" -name '*.jsonl' -newermt "$today" -print0 2>/dev/null \
    | xargs -0 cat 2>/dev/null \
    | jq -nR --arg today "$today" '
        [inputs | fromjson? | select(.message.usage? and .timestamp?)
          | select((.timestamp | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601 | strflocaltime("%Y-%m-%d")) == $today)
          | {id: .message.id, usage: .message.usage}]
        | unique_by(.id)
        | map(.usage | (.input_tokens // 0) + (.cache_creation_input_tokens // 0) + (.output_tokens // 0))
        | add // 0')
  echo "$today ${total:-0}" > "$cache"
  echo "${total:-0}"
}

sep=$(printf ' \033[2m│\033[0m ')
left=$(printf '\033[1;32m➜\033[0m  \033[36m%s\033[0m' "$dir")
[ -n "$branch" ] && left+=$(printf '\033[1;34m(\033[31m%s\033[34m)\033[0m' "$branch")
left+="$sep"$(printf '\033[1;35mModel:\033[0m \033[93m%s\033[0m' "$model")
if [ -n "$used" ]; then
  # The usage value shifts green -> yellow -> red as the context window fills up.
  usage_color='92'
  [ "${used%.*}" -ge 50 ] && usage_color='93'
  [ "${used%.*}" -ge 80 ] && usage_color='91'
  left+="$sep"$(printf '\033[1;34mUsage:\033[0m \033[%sm%.0f%%\033[0m' "$usage_color" "$used")
fi
[ -n "$window" ] && left+="$sep"$(printf '\033[1;36mCurrent Window:\033[0m \033[38;5;208m%s\033[0m' "$(human "$window")")
right=$(printf '\033[2mToday: %s\033[0m' "$(human "$(daily_tokens)")")

# Claude Code pads the status line, so leave a small margin to keep it on one line.
margin=4
visible() {
  printf '%s' "$1" | sed $'s/\033\\[[0-9;]*m//g' | wc -m | tr -d ' '
}
gap=$(( ${COLUMNS:-80} - margin - $(visible "$left") - $(visible "$right") ))
[ "$gap" -lt 1 ] && gap=1
printf '%s%*s%s\n' "$left" "$gap" '' "$right"
