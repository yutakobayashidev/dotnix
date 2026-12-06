#!/usr/bin/env zsh

# ghq の remote URL に合わせて配置を点検・移動する。
function gqm() {
  emulate -L zsh
  local mode=dry-run arg repos repo output label destination notes
  local -a missing_remotes collisions other_errors candidates
  local -i report=0
  local -i planned=0 moved=0 unchanged=0 skipped=0 failed=0
  for arg in "$@"; do
    if [[ "$arg" == -h || "$arg" == --help ]]; then
      print -r -- 'Usage: gqm [--dry-run | --apply]

Organize ghq repositories by their remote URLs.
  No flags   Show the inspection report in a terminal.
  --dry-run  Print plain-text inspection results.
  --apply    Move eligible repositories without prompting.
  -h, --help Show this help.

Existing destinations are preserved. Linked worktrees and submodules are skipped.
Exit codes: 0 success, 1 inspection or move errors, 2 invalid arguments.'
      return 0
    fi
  done
  if (( $# > 1 )); then
    print -u2 -- 'gqm: choose either --dry-run or --apply.'
    return 2
  fi
  case "${1:-}" in
    '')
      if [[ -t 1 && -t 2 ]]; then
        report=1
      fi
      ;;
    --dry-run) ;;
    --apply) mode=apply ;;
    *) print -u2 -- "gqm: unknown argument: $1 (see gqm --help)"; return 2 ;;
  esac
  if ! repos=$(command ghq list -p); then
    print -u2 -- 'gqm: could not list repositories.'
    return 1
  fi
  # 一覧を先に確定し、移動中の列挙変化や stdin の消費を避ける。
  for repo in "${(@f)repos}"; do
    [[ -n "$repo" ]] || continue
    label=${repo/#"$HOME"\//\~\/}
    if [[ -f "$repo/.git" ]]; then
      (( report )) || print -r -- "SKIP (linked checkout): $repo"
      (( skipped += 1 ))
      continue
    fi
    if output=$(command ghq migrate --dry-run "$repo" 2>&1); then
      (( planned += 1 ))
      if (( report )); then
        destination=${${output%%$'\n'*}#"Would migrate $repo to "}
        destination=${destination/#"$HOME"\//\~\/}
        notes=${output#*$'\n'}
        candidates+=("  $label"$'\n'"    → $destination")
        if [[ "$notes" != "$output" ]]; then
          candidates+=("    ${notes//$'\n'/$'\n    '}")
        fi
      else
        print -r -- "$output"
      fi
      if [[ "$mode" == apply ]]; then
        if [[ "$PWD" == "$repo" || "$PWD" == "$repo/"* ]]; then
          print -u2 -- "gqm: repository contains the current directory: $repo (cd outside it and retry)"
          (( failed += 1 ))
        elif command ghq migrate -y "$repo"; then
          (( moved += 1 ))
        else
          (( failed += 1 ))
        fi
      fi
    elif [[ "$output" == *'repository is already at the correct location:'* ]]; then
      # ghq は配置済みでも非ゼロ終了するため、通常の点検結果として扱う。
      (( unchanged += 1 ))
    else
      if (( report )); then
        case "$output" in
          *'failed to get remote URL: no remotes found')
            missing_remotes+=("  $label")
            ;;
          *'destination directory '*' already exists')
            destination=${output#*'destination directory '}
            destination=${destination%' already exists'}
            destination=${destination#'"'}
            destination=${destination%'"'}
            destination=${destination/#"$HOME"\//\~\/}
            collisions+=("  $label"$'\n'"    → $destination")
            ;;
          *)
            other_errors+=("  $label"$'\n'"    ${output//$'\n'/$'\n    '}")
            ;;
        esac
      else
        print -u2 -r -- "gqm: $repo" "$output"
      fi
      (( failed += 1 ))
    fi
  done
  if (( report )); then
    local title='' cyan='' yellow='' red='' dim='' reset=''
    if [[ -z "${NO_COLOR:-}" && "${TERM:-dumb}" != dumb ]]; then
      title=$'\e[1;30;46m'
      cyan=$'\e[1;36m'
      yellow=$'\e[1;33m'
      red=$'\e[1;31m'
      dim=$'\e[2m'
      reset=$'\e[0m'
    fi
    print -r -- "${title} gqm ${reset}  ${cyan}$planned to move${reset}  ·  ${yellow}$failed to review${reset}  ·  ${dim}$unchanged in place  ·  $skipped skipped${reset}"
    if (( ${#collisions} )); then
      print -rl -- '' "${red}── Destination already exists (${#collisions})${reset}" "${collisions[@]}"
    fi
    if (( ${#missing_remotes} )); then
      print -rl -- '' "${yellow}── No remote configured (${#missing_remotes})${reset}" "${missing_remotes[@]}"
    fi
    if (( ${#other_errors} )); then
      print -rl -- '' "${red}── Other errors (${#other_errors})${reset}" "${other_errors[@]}"
    fi
    if (( planned )); then
      print -rl -- '' "${cyan}── Moves available ($planned)${reset}" "${candidates[@]}"
    fi
  else
    print -r -- "mode=$mode candidates=$planned moved=$moved unchanged=$unchanged skipped=$skipped errors=$failed"
  fi
  (( failed == 0 ))
}
