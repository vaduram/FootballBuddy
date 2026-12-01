#!/usr/bin/env bash
# GitHub Actions without gh. Uses the github.com token git already stores
# (fine-grained PAT for this repo: Contents, Actions and Workflows read/write).
#
#   scripts/ci.sh run [ref] [screens] [language] [export] [device]
#                                     dispatch ci-apple.yml (screens: core, ios, watch, all or none; language: en cs de fr es pl;
#                                     export: true uploads the compiler-extracted strings) and print the new run id
#                                     APPEARANCE=light for light-mode iPhone screenshots
#                                     TEXT_SIZE=large, accessibility (AX3) or accessibility_max (AX5) for Dynamic Type screenshots
#                                     TESTS=yes also runs the iPhone persistence tests
#                                     PAID_RUN=true allows a (billed) macOS run once the repository is private
#                                     DEVICE=duo (iPhone Duo, Xcode 27.1) or DEVICE=ipad (regular-width proxy)
#                                     EXTRA_SCREENS="score recovery" adds iPhone demo screens to the chosen set
#   scripts/ci.sh latest [workflow]   newest run of a workflow (default ci-apple.yml)
#   scripts/ci.sh wait <run-id>       poll until the run finishes, print its conclusion
#   scripts/ci.sh logs <run-id>       error lines and tail of each failed job (full logs in ci-logs/)
#   scripts/ci.sh shots <run-id> [dir] [artifact]  download an artifact (default screenshots) into ci-screenshots/
set -euo pipefail

PY=python3
"$PY" -c '' 2>/dev/null || PY=python

# pwd -W gives a Windows path in Git Bash, which native python and curl can open.
ROOT=$(cd "$(dirname "$0")/.." && { pwd -W 2>/dev/null || pwd; })
REPO=$(git -C "$ROOT" remote get-url origin | sed -E 's#^(https://github\.com/|git@github\.com:)##; s#\.git$##')
API="https://api.github.com/repos/$REPO"
TOKEN=$(printf 'protocol=https\nhost=github.com\n\n' | GIT_TERMINAL_PROMPT=0 git credential fill 2>/dev/null |
    sed -n 's/^password=//p' | tr -d '\r')
[ -n "$TOKEN" ] || { echo "No github.com token in git credentials" >&2; exit 1; }

api() {
    printf 'header = "Authorization: Bearer %s"\n' "$TOKEN" |
        curl -fsSL -K - -H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28" "$@"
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
    api -X POST "$API/actions/workflows/ci-apple.yml/dispatches" \
        -d "{\"ref\":\"$ref\",\"inputs\":{\"screens\":\"$screens\",\"language\":\"$language\",\"export_l10n\":\"$export_l10n\"${APPEARANCE:+,\"appearance\":\"$APPEARANCE\"}${TEXT_SIZE:+,\"text_size\":\"$TEXT_SIZE\"}${PAID_RUN:+,\"paid_run\":\"$PAID_RUN\"}${DEVICE:+,\"device\":\"$DEVICE\"}$extra}}" >/dev/null
    for _ in $(seq 1 20); do
        id=$(newest_run ci-apple.yml "$ref")
        if [ "$id" != "$before" ]; then
            echo "$id"
            exit 0
        fi
        sleep 3
    done
    echo "The dispatched run did not show up" >&2
    exit 1
    ;;
latest)
    api "$API/actions/workflows/${1:-ci-apple.yml}/runs?per_page=1" |
        json "r = d['workflow_runs'][0]; print(r['id'], r['status'], r['conclusion'] or '-', r['head_branch'], r['html_url'])"
    ;;
wait)
    id=${1:?run id}
    while :; do
        state=$(api "$API/actions/runs/$id" | json "print(d['status'], d['conclusion'] or '')") || { sleep 20; continue; }
        case $state in completed*) echo "$state"; break ;; esac
        sleep 20
    done
    ;;
logs)
    id=${1:?run id}
    mkdir -p "$ROOT/ci-logs"
    api "$API/actions/runs/$id/jobs?per_page=100" |
        json "[print(j['id'], j['name']) for j in d['jobs'] if j['conclusion'] not in ('success', 'skipped', None)]" |
        while read -r job name; do
            file="$ROOT/ci-logs/$id-$job.txt"
            api "$API/actions/jobs/$job/logs" >"$file"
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
    api -o "$dir/screenshots.zip" "$API/actions/artifacts/$artifact/zip"
    "$PY" -m zipfile -e "$dir/screenshots.zip" "$dir"
    rm "$dir/screenshots.zip"
    ls "$dir"
    ;;
*)
    sed -n '2,12p' "$0"
    exit 1
    ;;
esac
