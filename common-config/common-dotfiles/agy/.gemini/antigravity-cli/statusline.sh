#!/usr/bin/env bash
set -uo pipefail

input="$(cat)"

if [[ "${AGY_STATUSLINE_DEBUG:-0}" == "1" ]]; then
    printf '%s\n' "$input" > /tmp/agy-statusline-debug.json 2>/dev/null || true
fi

now="$(date +%s)"

read_payload() {
    jq -r --argjson now "$now" --arg pwd "$PWD" '
      def round_nn: (. + 0.5 | floor);
      def clamp_pct: if . < 0 then 0 elif . > 100 then 100 else round_nn end;
      def to_reset_secs($e):
        if ($e.reset_in_seconds // null) != null then
          ($e.reset_in_seconds | tonumber | floor)
        elif ($e.resets_at // null) != null then
          if ($e.resets_at | type) == "number" then
            ($e.resets_at - $now | floor)
          elif ($e.resets_at | type) == "string" then
            ((($e.resets_at | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601?) // 0) - $now | floor)
          else -1 end
        elif ($e.reset_time // null) != null then
          ((($e.reset_time | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601?) // 0) - $now | floor)
        else -1 end;
      def to_rem_pct($e):
        if ($e.remaining_fraction // null) != null then
          (($e.remaining_fraction | tonumber) * 100 | clamp_pct)
        elif ($e.remaining_percentage // null) != null then
          ($e.remaining_percentage | tonumber | clamp_pct)
        elif ($e.used_percentage // null) != null then
          ((100 - ($e.used_percentage | tonumber)) | clamp_pct)
        else -1 end;
      def pick_pool($entries; $family):
        if ($entries | length) == 0 then null
        else
          (
            if $family != "" then
              ($entries | map(select(.key | ascii_downcase | contains($family))) | .[0])
            else null end
          ) // $entries[0]
        end;

      ((.model.display_name // .model.id // "?") | tostring | gsub("[\r\n]"; " ")) as $model |
      (((.model.id // "") + " " + (.model.display_name // "")) | ascii_downcase) as $model_lc |
      (
        if ($model_lc | test("claude")) then "claude"
        elif ($model_lc | test("gemini")) then "gemini"
        elif ($model_lc | test("gpt|codex|\\bo[134]")) then "gpt"
        else "" end
      ) as $family |
      ((.workspace.current_dir // .cwd // $pwd) | tostring | gsub("[\r\n]"; " ")) as $cwd |

      (.context_window // {}) as $cw |
      ($cw.context_window_size // 0 | tonumber | floor) as $ctx_size |
      (
        if $cw.used_percentage != null then ($cw.used_percentage | tonumber)
        elif $ctx_size > 0 and $cw.current_usage != null then
          ((($cw.current_usage.input_tokens // 0) + ($cw.current_usage.cache_creation_input_tokens // 0) + ($cw.current_usage.cache_read_input_tokens // 0)) * 100 / $ctx_size)
        else 0 end
      ) as $used_pct_f |
      (
        if $cw.remaining_percentage != null then ($cw.remaining_percentage | tonumber)
        else (100 - $used_pct_f) end
      ) as $rem_pct_f |
      ($used_pct_f | clamp_pct) as $used_pct |
      ($rem_pct_f | clamp_pct) as $rem_pct |
      (
        if $ctx_size > 0 and $cw.used_percentage != null then
          (($ctx_size * $used_pct_f / 100) | round_nn)
        elif $cw.current_usage != null then
          (($cw.current_usage.input_tokens // 0) + ($cw.current_usage.cache_creation_input_tokens // 0) + ($cw.current_usage.cache_read_input_tokens // 0) | floor)
        else 0 end
      ) as $used_tokens |
      (if $ctx_size > 0 then ([$ctx_size - $used_tokens, 0] | max) else 0 end) as $rem_tokens |

      ((.quota // {}) | to_entries | map(select(.value | type == "object"))) as $q |
      (
        pick_pool(($q | map(select(.key | ascii_downcase | test("5h|five.?hour|5.?hour|short|rolling")))); $family)
        // pick_pool(($q | map(select((to_reset_secs(.value)) as $s | $s > 0 and $s <= 21600))); $family)
        // (if (.rate_limits.five_hour | type) == "object" then {key: "five_hour", value: .rate_limits.five_hour} else null end)
      ) as $p5 |
      (
        pick_pool(($q | map(select(.key | ascii_downcase | test("week|7d|seven.?day")))); $family)
        // pick_pool(($q | map(select((to_reset_secs(.value)) as $s | $s > 21600))); $family)
        // (if (.rate_limits.seven_day | type) == "object" then {key: "seven_day", value: .rate_limits.seven_day} else null end)
      ) as $p7 |

      (if $p5 != null then to_rem_pct($p5.value) else -1 end) as $q5_pct |
      (if $p5 != null then to_reset_secs($p5.value) else -1 end) as $q5_sec |
      (if $p7 != null then to_rem_pct($p7.value) else -1 end) as $q7_pct |
      (if $p7 != null then to_reset_secs($p7.value) else -1 end) as $q7_sec |

      $model,
      $cwd,
      $ctx_size,
      $used_tokens,
      $rem_tokens,
      $used_pct,
      $rem_pct,
      $q5_pct,
      $q5_sec,
      $q7_pct,
      $q7_sec
    ' 2>/dev/null
}

{
    IFS= read -r MODEL
    IFS= read -r CWD
    IFS= read -r CTX_SIZE
    IFS= read -r USED_TOKENS
    IFS= read -r REM_TOKENS
    IFS= read -r USED_PCT
    IFS= read -r REM_PCT
    IFS= read -r Q5_PCT
    IFS= read -r Q5_SEC
    IFS= read -r Q7_PCT
    IFS= read -r Q7_SEC
} < <(printf '%s' "$input" | read_payload || printf '?\n%s\n0\n0\n0\n0\n100\n-1\n-1\n-1\n-1\n' "$PWD")

: "${MODEL:=?}"
: "${CWD:=$PWD}"
: "${CTX_SIZE:=0}"
: "${USED_TOKENS:=0}"
: "${REM_TOKENS:=0}"
: "${USED_PCT:=0}"
: "${REM_PCT:=100}"
: "${Q5_PCT:=-1}"
: "${Q5_SEC:=-1}"
: "${Q7_PCT:=-1}"
: "${Q7_SEC:=-1}"

format_tokens() {
    local t=$1
    if (( t >= 1000000 )); then
        local whole=$(( t / 1000000 ))
        local frac=$(( (t % 1000000) / 100000 ))
        printf '%d.%dM' "$whole" "$frac"
    elif (( t >= 1000 )); then
        local whole=$(( t / 1000 ))
        local frac=$(( (t % 1000) / 100 ))
        printf '%d.%dk' "$whole" "$frac"
    else
        printf '%d' "$t"
    fi
}

format_reset() {
    local secs=$1
    if (( secs <= 0 )); then
        return
    fi
    if (( secs >= 86400 )); then
        local days=$(( secs / 86400 ))
        local hours=$(( (secs % 86400) / 3600 ))
        printf ' %dd%dh' "$days" "$hours"
    elif (( secs >= 3600 )); then
        local hours=$(( secs / 3600 ))
        local mins=$(( (secs % 3600) / 60 ))
        printf ' %dh%dm' "$hours" "$mins"
    else
        local mins=$(( (secs + 59) / 60 ))
        printf ' %dm' "$mins"
    fi
}

format_quota() {
    local label=$1
    local pct=$2
    local secs=$3
    if (( pct < 0 )); then
        printf '%s: \033[2m—\033[0m' "$label"
        return
    fi
    local reset_str
    reset_str="$(format_reset "$secs")"
    local val="${pct}% left${reset_str}"
    if (( pct <= 10 )); then
        printf '%s: \033[1;31m%s\033[0m' "$label" "$val"
    elif (( pct <= 25 )); then
        printf '%s: \033[33m%s\033[0m' "$label" "$val"
    else
        printf '%s: %s' "$label" "$val"
    fi
}

USED_FMT="$(format_tokens "$USED_TOKENS")"
REM_FMT="$(format_tokens "$REM_TOKENS")"

CTX_WARN_START=200000
CTX_WARN_FULL=400000
if (( CTX_SIZE > 0 )); then
    CTX_SEGMENT="ctx ${USED_FMT} used / ${REM_FMT} left (${USED_PCT}% / ${REM_PCT}%)"
else
    CTX_SEGMENT="ctx —"
fi

if (( USED_TOKENS >= CTX_WARN_FULL || USED_PCT >= 80 )); then
    CTX_SEGMENT=$'\033[1;38;2;255;0;0m'"${CTX_SEGMENT}"$'\033[0m'
elif (( USED_TOKENS >= CTX_WARN_START )); then
    green=$(( 255 - (USED_TOKENS - CTX_WARN_START) * 255 / (CTX_WARN_FULL - CTX_WARN_START) ))
    CTX_SEGMENT=$'\033[38;2;255;'"${green}"$';0m'"${CTX_SEGMENT}"$'\033[0m'
fi

Q5_SEGMENT="$(format_quota "5h" "$Q5_PCT" "$Q5_SEC")"
Q7_SEGMENT="$(format_quota "7d" "$Q7_PCT" "$Q7_SEC")"

SHOWN_PATH="$CWD"
if [[ "$CWD" == "$HOME" || "$CWD" == "$HOME"/* ]]; then
    SHOWN_PATH="~${CWD#"$HOME"}"
fi
LOCATION=$'\033[1;34m'"${SHOWN_PATH}"$'\033[0m'

# --no-optional-locks keeps frequent status refreshes from contending with git index.lock.
GIT_STATUS="$(git -C "$CWD" --no-optional-locks status --porcelain=v2 --branch 2>/dev/null || true)"
if [[ -n "$GIT_STATUS" ]]; then
    read -r BRANCH OID STAGED MODIFIED UNTRACKED CONFLICTED < <(printf '%s\n' "$GIT_STATUS" | awk '
        /^# branch\.head / { head = $3 }
        /^# branch\.oid / { oid = substr($3, 1, 7) }
        /^[12] / { if (substr($2, 1, 1) != ".") s++; if (substr($2, 2, 1) != ".") m++ }
        /^u / { c++ }
        /^\? / { u++ }
        END { print head, oid, s + 0, m + 0, u + 0, c + 0 }')
    if [[ "$BRANCH" == "(detached)" ]]; then
        BRANCH="detached@${OID}"
    fi
    LOCATION+=" "$'\033[35m'"⎇ ${BRANCH}"$'\033[0m'

    { read -r GIT_DIR; read -r COMMON_DIR; read -r TOPLEVEL; } < <(git -C "$CWD" rev-parse --path-format=absolute --git-dir --git-common-dir --show-toplevel 2>/dev/null || true)
    if [[ -n "${GIT_DIR:-}" && "$GIT_DIR" != "$COMMON_DIR" ]]; then
        LOCATION+=" "$'\033[33m'"worktree ${TOPLEVEL##*/}"$'\033[0m'
    fi

    CHANGES=""
    (( CONFLICTED > 0 )) && CHANGES+=" "$'\033[1;31m'"✖${CONFLICTED}"$'\033[0m'
    (( STAGED > 0 )) && CHANGES+=" "$'\033[32m'"+${STAGED}"$'\033[0m'
    (( MODIFIED > 0 )) && CHANGES+=" "$'\033[33m'"!${MODIFIED}"$'\033[0m'
    (( UNTRACKED > 0 )) && CHANGES+=" "$'\033[2m'"?${UNTRACKED}"$'\033[0m'
    LOCATION+="${CHANGES}"
fi

printf '%s\n' "$LOCATION"
printf '%s | %s | %s | %s\n' "$MODEL" "$CTX_SEGMENT" "$Q5_SEGMENT" "$Q7_SEGMENT"

SHEPHERDR_STATUSLINE="$HOME/.gemini/config/plugins/shepherdr/scripts/statusline.mjs"
if [[ -x "$SHEPHERDR_STATUSLINE" ]]; then
    SHEPHERDR_LINE="$(printf '%s' "$input" | "$SHEPHERDR_STATUSLINE" 2>/dev/null || true)"
    if [[ -n "$SHEPHERDR_LINE" ]]; then
        printf '%s\n' "$SHEPHERDR_LINE"
    fi
fi
