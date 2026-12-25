#!/usr/bin/env bash
# GitHub Actions without gh. Uses the github.com token git already stores
# (fine-grained PAT for this repo: Contents, Actions and Workflows read/write).
#
#   scripts/ci.sh run [ref] [screens] [language] [export] [device]
#                                     dispatch ci-apple.yml (screens: core, ios, watch, all or none; language: en cs de fr es pl;
#                                     export: true uploads the compiler-extracted strings) and print the new run id
#                                     APPEARANCE=light for light-mode iPhone screenshots
#                                     TEXT_SIZE=large, accessibility (AX3) or accessibility_max (AX5) for Dynamic Type screenshots
#                                     TESTS=yes also runs the iPhone persistence tests; TESTS=ui-iphone or ui-watch runs only
#                                     the UI tests of that app (UI_ONLY="CheckInTests SessionsTests/testDelete" for some of them)
#                                     PAID_RUN=true allows a (billed) macOS run once the repository is private
#                                     DEVICE=duo (iPhone Duo, Xcode 27.1) or DEVICE=ipad (regular-width proxy)
#                                     EXTRA_SCREENS="score recovery watch:referee" adds demo screens to the chosen set
#                                     (a watch screen as watch:name, any other word is an iPhone screen)
#   scripts/ci.sh latest [workflow]   newest run of a workflow (default ci-apple.yml)
#   scripts/ci.sh wait <run-id>       poll until the run finishes, print its conclusion; gives up (exit 1) after
#                                     WAIT_MAX_ERRORS (15) failed polls in a row or WAIT_MAX_MINUTES (120) in total
#   scripts/ci.sh logs <run-id>       error lines and tail of each failed job (full logs in ci-logs/)
#   scripts/ci.sh shots <run-id> [dir] [artifact]  download an artifact (default screenshots) into ci-screenshots/
set -euo pipefail

PY=python3
"$PY" -c '' 2>/dev/null || PY=python

# pwd -W gives a Windows path in Git Bash, which native python and curl can open.
ROOT=$(cd "$(dirname "$0")/.." && { pwd -W 2>/dev/null || pwd; })
REPO=$(git -C "$ROOT" remote get-url origin | sed -E 's#^(https://github\.com/|git@github\.com:)##; s#\.git$##')
API="https://api.github.com/repos/$REPO"
TOKEN=$(printf 'protocol=https\nhost=github.com\npath=%s.git\n\n' "$REPO" | GIT_TERMINAL_PROMPT=0 git credential fill 2>/dev/null |
    sed -n 's/^password=//p' | tr -d '\r')
[ -n "$TOKEN" ] || { echo "No github.com token in git credentials" >&2; exit 1; }

api() {
    printf 'header = "Authorization: Bearer %s"\n' "$TOKEN" |
        curl -fsSL --connect-timeout 15 --max-time 60 -K - -H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28" "$@"
}

json() {
    "$PY" -c "import json, sys; d = json.load(sys.stdin); $1" | tr -d '\r'
}

newest_run() {
    api "$API/actions/workflows/$1/runs?per_page=1${2:+&branch=$2}" |
        json "r = d['workflow_runs']; print(r[0]['id'] if r else 0)"
}

cmd=${1:-}
shift || true
case "$cmd" in
run)
    ref=${1:-$(git -C "$ROOT" rev-parse --abbrev-ref HEAD)}
    screens=${2:-core}
    language=${3:-en}
    export_l10n=${4:-false}
    # Filter by branch: agents dispatch runs on other branches at the same time.
    before=$(newest_run ci-apple.yml "$ref")
    # Sent only when asked for: a branch without the `tests` input would reject the dispatch.
    extra=""
    [ -n "${TESTS:-}" ] && extra=",\"tests\":\"$TESTS\""
    [ -n "${EXTRA_SCREENS:-}" ] && extra="$extra,\"extra_screens\":\"$EXTRA_SCREENS\""
    [ -n "${UI_ONLY:-}" ] && extra="$extra,\"ui_only\":\"$UI_ONLY\""
    api -X POST "$API/actions/workflows/ci-apple.yml/dispatches" \
        -d "{\"ref\":\"$ref\",\"inputs\":{\"screens\":\"$screens\",\"language\":\"$language\",\"export_l10n\":\"$export_l10n\"${APPEARANCE:+,\"appearance\":\"$APPEARANCE\"}${TEXT_SIZE:+,\"text_size\":\"$TEXT_SIZE\"}${PAID_RUN:+,\"paid_run\":\"$PAID_RUN\"}${DEVICE:+,\"device\":\"$DEVICE\"}$extra}}" >/dev/null
    # A failed poll (network, bad JSON) must not end the script before the run id is known.
    polled=0
    for _ in $(seq 1 20); do
        if id=$(newest_run ci-apple.yml "$ref" 2>/dev/null) && [ -n "$id" ]; then
            polled=$((polled + 1))
            if [ "$id" != "$before" ]; then
                echo "$id"
                exit 0
            fi
        fi
        sleep 3
    done
    if [ "$polled" -eq 0 ]; then
        echo "The run was dispatched, but its id could not be read (the API did not answer); find it with: scripts/ci.sh latest" >&2
    else
        echo "The dispatched run did not show up" >&2
    fi
    exit 1
    ;;
latest)
    api "$API/actions/workflows/${1:-ci-apple.yml}/runs?per_page=1" |
        json "r = d['workflow_runs'][0]; print(r['id'], r['status'], r['conclusion'] or '-', r['head_branch'], r['html_url'])"
    ;;
wait)
    id=${1:?run id}
    max_errors=${WAIT_MAX_ERRORS:-15}
    deadline=$((SECONDS + ${WAIT_MAX_MINUTES:-120} * 60))
    errors=0
    while [ "$SECONDS" -lt "$deadline" ]; do
        if state=$(api "$API/actions/runs/$id" | json "print(d['status'], d['conclusion'] or '')"); then
            errors=0
            case $state in completed*) echo "$state"; exit 0 ;; esac
        else
            errors=$((errors + 1))
            if [ "$errors" -ge "$max_errors" ]; then
                echo "Giving up on run $id: $errors failed queries in a row (token expired, run deleted or no network?)" >&2
                exit 1
            fi
        fi
        sleep 20
    done
    echo "Giving up on run $id: still not finished after ${WAIT_MAX_MINUTES:-120} minutes" >&2
    exit 1
    ;;
logs)
    id=${1:?run id}
    mkdir -p "$ROOT/ci-logs"
    api "$API/actions/runs/$id/jobs?per_page=100" |
        json "[print(j['id'], j['name']) for j in d['jobs'] if j['conclusion'] not in ('success', 'skipped', None)]" |
        while read -r job name; do
            file="$ROOT/ci-logs/$id-$job.txt"
            api --max-time 300 "$API/actions/jobs/$job/logs" >"$file"
            echo "=== $name ($file)"
            grep -n -E 'error:|##\[error\]|BUILD FAILED' "$file" | head -60 || true
            echo "--- tail"
            tail -n 30 "$file"
        done
    ;;
shots)
    id=${1:?run id}
    dir=${2:-$ROOT/ci-screenshots}
    name=${3:-screenshots}
    artifact=$(api "$API/actions/runs/$id/artifacts" |
        json "print(next((a['id'] for a in d['artifacts'] if a['name'] == '$name'), ''))")
    [ -n "$artifact" ] || { echo "Run $id has no $name artifact" >&2; exit 1; }
    mkdir -p "$dir"
    api --max-time 900 -o "$dir/screenshots.zip" "$API/actions/artifacts/$artifact/zip"
    "$PY" -m zipfile -e "$dir/screenshots.zip" "$dir"
    rm "$dir/screenshots.zip"
    ls "$dir"
    ;;
*)
    sed -n '2,22p' "$0"
    exit 1
    ;;
esac
