---
description: |
  Automated issue triage for the Azure Verified Modules Bicep monorepo. Resolves the affected module from the issue, checks for duplicates, classifies issues with existing repo labels, discovers related pull requests, links clear fixes, closes issues that are conclusively resolved and published, and posts a triage summary comment on new, reopened, or manually selected issues. Bot-authored issues and bare `[Failed pipeline]` reports from deleted accounts are skipped.
network:
  allowed:
    - defaults
    - github
    - learn.microsoft.com
    - mcr.microsoft.com
    - azure.github.io
# Skip issues that carry nothing to triage:
# - Bot-authored issues, such as `[Failed pipeline]` reports from the AVM app.
# - Older `[Failed pipeline]` reports from a since-deleted account. GitHub
#   shows every deleted account as `ghost` (user ID 10137, typed `User`), so
#   these slip past the bot check. `ghost` also owns real issues from people
#   who deleted their accounts, so only a failure title plus a body that is
#   just the one-line `Failed run: <url>` is skipped. Expressions have no
#   escape sequences, so fromJSON builds the newline character.
# Every issue from a live human account is triaged, whatever its title or body.
# Manual dispatch always runs because a maintainer chose the issue deliberately.
if: >-
  github.event_name == 'workflow_dispatch' ||
  (github.event.issue.user.type != 'Bot' &&
   !(github.event.issue.user.id == 10137 &&
     startsWith(github.event.issue.title, '[Failed pipeline]') &&
     startsWith(github.event.issue.body, 'Failed run: https://github.com/') &&
     !contains(github.event.issue.body, fromJSON('"\n"'))))
# Run on new issues, reopened issues, allow manual reruns
"on":
  issues:
    types:
      - opened
      - reopened
  roles: all
  workflow_dispatch:
    inputs:
      issue_number:
        description: "Issue number to triage (required for on-demand manual runs)"
        required: true
        type: string
# The compiler-generated agent, output and conclusion jobs share a static
# concurrency group per workflow. `features.group-concurrency-queue: false`
# below strips `queue: max` from those groups, so Actions applies its default
# `single` queueing and keeps only the newest pending run — a third arrival
# discards the middle one. Fanning several issues out at once therefore lost
# conclusion jobs and their failure reports. Discriminating by issue number
# gives each dispatched run its own group. Stripped from the compiled lock.
concurrency:
  group: "gh-aw-${{ github.workflow }}-${{ github.event.inputs.issue_number || github.event.issue.number || github.run_id }}"
  job-discriminator: ${{ github.event.inputs.issue_number || github.event.issue.number || github.run_id }}
# Read-only permissions for triage
permissions:
  contents: read
  issues: read
  models: read
  pull-requests: read
  copilot-requests: write
features:
  group-concurrency-queue: false
engine:
  model: claude-sonnet-5
safe-outputs:
  # Bicep rollout: preview mode. Every run writes the comment, labels, issue
  # type, and closure it would perform to the Actions run summary instead of
  # the issue. Remove this line to let the workflow act on issues.
  staged: true
  add-comment:
    max: 1
    target: "*"
    hide-older-comments: true
  add-labels:
    max: 10
    target: "*"
    # Bicep: other automation owns most labels here (Class:, Needs: Triage,
    # Type: AVM, owner and orphan status). A trial run added
    # "Needs: Module Owner" to an owned module despite the prompt, so the
    # handler enforces the labels triage may add. Keep in sync with Step 3.
    allowed:
      - "Type: Bug :bug:"
      - "Type: Feature Request :heavy_plus_sign:"
      - "Type: Security Bug :lock:"
      - "Type: Question/Feedback :raising_hand:"
      - "Type: Documentation :page_facing_up:"
      - "Type: Duplicate :palms_up_together:"
      - "Type: CI :rocket:"
      - "Needs: Author Feedback :ear:"
      - "Needs: External Changes :hammer_and_pick:"
      - "Status: In PR :point_right:"
      - "Status: Awaiting Release To Be Cut :scissors:"
      - "Status: Fixed :white_check_mark:"
    # Opt out of issue-intent metadata (ADR-46207 flipped this default to on).
    # When enabled, labels are sent via the GraphQL `update_issue_suggestions`
    # path, where GitHub records anything below HIGH confidence as a suggestion
    # instead of applying it — while gh-aw still logs "Successfully added N
    # labels". Forcing the REST path applies every label the agent selects.
    issue-intent: false
  set-issue-type:
    allowed:
      - Bug
      - Feature
      - Task
    max: 1
    target: "*"
    issue-intent: false
  close-issue:
    max: 1
    target: "*"
    # List form lets the agent pick the reason per closure.
    # gh aw v0.89.21 drops the per-closure state_reason because the
    # close_issue validation config doesn't declare it. Every closure uses
    # the first entry.
    # completed goes first so fix-confirmed closures are correct. Duplicates
    # close as completed with a "Duplicate of #N" body.
    # Restore agent choice once upstream declares the field.
    state-reason:
      - completed
      - duplicate
  update-pull-request:
    title: false
    body: true
    operation: append
    footer: false
    max: 1
    target: "*"
  threat-detection:
    # Same workaround as the agent job below; custom `steps:` only inject into
    # the agent job, so the detection job needs its own copy. A failed detection
    # install yields conclusion=warning, which blocks every non-reviewable safe
    # output (add-labels, set-issue-type, close-issue) under policy WTD3.
    steps:
      - name: Force Copilot CLI download (workaround github/gh-aw#52327)
        run: sudo rm -rf /opt/hostedtoolcache/copilot-cli || true
steps:
  # Workaround for github/gh-aw#52327: when the installer finds a cached
  # copilot-cli within its 14-day TTL it only prepends the cache dir to PATH and
  # never writes /usr/local/bin/copilot, but the agent harness spawns that exact
  # path and fails with ENOENT. Removing the cache forces the download branch,
  # which does write /usr/local/bin/copilot. Remove once upstream is fixed.
  - name: Force Copilot CLI download (workaround github/gh-aw#52327)
    run: sudo rm -rf /opt/hostedtoolcache/copilot-cli || true
  - env:
      GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
    name: Fetch label definitions
    run: |
      mkdir -p /tmp/gh-aw/agent
      LABELS_FILE=/tmp/gh-aw/agent/repo-labels.json
      gh api "repos/${{ github.repository }}/labels?per_page=100" | jq '[.[] | {name, description}]' > "$LABELS_FILE" || echo '[]' > "$LABELS_FILE"
  - name: Resolve target issue number
    env:
      ISSUE_NUMBER: ${{ github.event.inputs.issue_number || github.event.issue.number }}
    run: |
      echo "${ISSUE_NUMBER}" > /tmp/gh-aw/agent/issue-number.txt
  - name: Fetch current issue type
    env:
      GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
      GH_AW_GITHUB_REPOSITORY: ${{ github.repository }}
      ISSUE_NUMBER: ${{ github.event.inputs.issue_number || github.event.issue.number }}
    run: |
      set -o pipefail
      TYPE_FILE=/tmp/gh-aw/agent/issue-type.txt
      RAW=$(mktemp)
      # The agent's issue-reading tool does not return the native issue type, and
      # the `Type: …` labels and the template's "### Issue Type?" field are not it.
      if gh api "repos/${GH_AW_GITHUB_REPOSITORY}/issues/${ISSUE_NUMBER}" \
        --jq '.type.name // "NONE"' > "${RAW}"; then
        tr -d '\r' < "${RAW}" | head -n 1 > "${TYPE_FILE}"
      else
        echo "UNKNOWN" > "${TYPE_FILE}"
      fi
      rm -f "${RAW}"
  # Bicep addition: a manual rerun, or a fix PR merging while the run is queued,
  # can leave the issue already closed when the agent starts. The agent then
  # must not report a closure it never performed.
  - name: Fetch current issue state
    env:
      GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
      GH_AW_GITHUB_REPOSITORY: ${{ github.repository }}
      ISSUE_NUMBER: ${{ github.event.inputs.issue_number || github.event.issue.number }}
    run: |
      set -o pipefail
      STATE_FILE=/tmp/gh-aw/agent/issue-state.json
      if ! gh api "repos/${GH_AW_GITHUB_REPOSITORY}/issues/${ISSUE_NUMBER}" \
        --jq '{loaded:true, state:(.state // "unknown"), state_reason:.state_reason, closed_at:.closed_at, closed_by:(.closed_by.login // null)}' \
        > "${STATE_FILE}"; then
        echo '{"loaded":false,"state":"unknown","state_reason":null,"closed_at":null,"closed_by":null}' > "${STATE_FILE}"
      fi
      cat "${STATE_FILE}"
  - name: Fetch issue close and reopen history
    env:
      GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
      GH_AW_GITHUB_REPOSITORY: ${{ github.repository }}
      ISSUE_NUMBER: ${{ github.event.inputs.issue_number || github.event.issue.number }}
    run: |
      set -o pipefail
      HISTORY_FILE=/tmp/gh-aw/agent/issue-state-history.json
      EVENTS_FILE=$(mktemp)
      if gh api --paginate "repos/${GH_AW_GITHUB_REPOSITORY}/issues/${ISSUE_NUMBER}/events?per_page=100" \
        | jq -s '[.[][] | select(.event == "closed" or .event == "reopened") | {
            event,
            created_at,
            actor: {
              login: .actor.login,
              type: .actor.type
            }
          }]' > "${EVENTS_FILE}"; then
        jq -n --slurpfile events "${EVENTS_FILE}" '{loaded: true, events: $events[0]}' > "${HISTORY_FILE}"
      else
        echo '{"loaded":false,"events":[]}' > "${HISTORY_FILE}"
      fi
      rm -f "${EVENTS_FILE}"
  # Bicep-only step. Terraform repositories hold one module each, so "the code"
  # is the whole repository. This monorepo holds every module, so each later step
  # needs to know which module directory an issue is about before it can scope
  # its searches and release lookups.
  - name: Resolve module scope for target issue
    env:
      GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
      GH_AW_GITHUB_REPOSITORY: ${{ github.repository }}
      ISSUE_NUMBER: ${{ github.event.inputs.issue_number || github.event.issue.number }}
    run: |
      set -o pipefail
      AGENT_DIR=/tmp/gh-aw/agent
      mkdir -p "${AGENT_DIR}"
      SCOPE_FILE="${AGENT_DIR}/module-scope.json"
      SCOPE_LINE="${AGENT_DIR}/triage-module-scope.md"
      REPO="${GH_AW_GITHUB_REPOSITORY}"
      NUM="${ISSUE_NUMBER}"
      ROOT="${GITHUB_WORKSPACE}"
      MODULE_RE='^avm/(res|ptn|utl)/[a-z0-9-]+/[a-z0-9-]+$'
      write_unresolved() {
        jq -n --arg reason "$1" --argjson mentioned "${2:-[]}" '{
            version:1, loaded:true, resolved:false, reason:$reason, source:null,
            module_path:null, child_module_path:null, mentioned_modules:$mentioned
          }' > "${SCOPE_FILE}"
        printf '%s\n' "- **Module scope:** not resolved ($1). Duplicate, PR, and release evidence fell back to repository-wide searches." > "${SCOPE_LINE}"
        echo "Module scope: unresolved ($1)"
      }
      # Map a mentioned path, file, or child path to the nearest directory that
      # holds a main.bicep. `avm/res/x/y/main.bicep` and `avm/res/x/y/z` both
      # walk up until they reach a real module directory.
      nearest_module() {
        local path="$1"
        while printf '%s' "${path}" | grep -Eq '^avm/(res|ptn|utl)/[a-z0-9-]+/[a-z0-9-]+'; do
          if [ -f "${ROOT}/${path}/main.bicep" ]; then printf '%s\n' "${path}"; return 0; fi
          path="${path%/*}"
        done
        return 1
      }
      write_unresolved "module scope step did not finish"
      if ! printf '%s' "${NUM}" | grep -Eq '^[1-9][0-9]*$'; then
        write_unresolved "invalid issue number"
        exit 0
      fi
      WORK_DIR=$(mktemp -d)
      trap 'rm -rf "${WORK_DIR}"' EXIT
      if ! gh api "repos/${REPO}/issues/${NUM}" > "${WORK_DIR}/issue.json"; then
        write_unresolved "issue metadata unavailable"
        exit 0
      fi
      jq -r '.title // ""' "${WORK_DIR}/issue.json" | tr -d '\r' > "${WORK_DIR}/title.txt"
      jq -r '.body // ""' "${WORK_DIR}/issue.json" | tr -d '\r' > "${WORK_DIR}/body.txt"
      # Issue forms write each answer on the first non-empty line under its
      # heading. Empty optional fields read `_No response_`.
      field() {
        awk -v heading="$1" '$0 == heading {f=1; next} f && /^### / {exit} f && NF {print; exit}' "${WORK_DIR}/body.txt" \
          | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' | { grep -v '^_No response_$' || true; }
      }
      # These values end up in a public comment, so keep only safe characters.
      DROPDOWN=$(field '### Module Name' | tr -cd 'a-z0-9/-' | head -c 120)
      REPORTED_VERSION=$(field '### (Optional) Module Version' | tr -cd '0-9A-Za-z.,_ -' | head -c 40)
      # Slash paths, plus the dotted form used in workflow names such as
      # `avm.res.key-vault.vault`.
      extract_paths() {
        { grep -oE 'avm/(res|ptn|utl)/[a-z0-9-]+(/[a-z0-9-]+)+' "$1" || true
          { grep -oE 'avm\.(res|ptn|utl)\.[a-z0-9-]+(\.[a-z0-9-]+)+' "$1" || true; } | tr '.' '/'
        } | sort -u
      }
      MENTIONED_JSONL="${WORK_DIR}/mentioned.jsonl"
      : > "${MENTIONED_JSONL}"
      for SRC in title body; do
        while IFS= read -r RAW; do
          [ -z "${RAW}" ] && continue
          RESOLVED=$(nearest_module "${RAW}" || true)
          jq -cn --arg raw "${RAW}" --arg resolved "${RESOLVED}" --arg src "${SRC}" \
            '{mentioned:$raw, source:$src, resolved:(($resolved | select(length > 0)) // null)}' >> "${MENTIONED_JSONL}"
        done < <(extract_paths "${WORK_DIR}/${SRC}.txt")
      done
      MENTIONED=$(jq -sc '.' "${MENTIONED_JSONL}" 2>/dev/null || echo '[]')
      # Precedence: the template's Module Name dropdown, then a path in the
      # title, then a path in the body.
      CANDIDATE=''
      SOURCE=''
      if [ -n "${DROPDOWN}" ]; then
        CANDIDATE=$(nearest_module "${DROPDOWN}" || true)
        SOURCE=template_module_name
      fi
      if [ -z "${CANDIDATE}" ]; then
        CANDIDATE=$(jq -r '[.[] | select(.source == "title" and .resolved != null) | .resolved][0] // empty' <<< "${MENTIONED}")
        SOURCE=title_path
      fi
      if [ -z "${CANDIDATE}" ]; then
        CANDIDATE=$(jq -r '[.[] | select(.source == "body" and .resolved != null) | .resolved][0] // empty' <<< "${MENTIONED}")
        SOURCE=body_path
      fi
      if [ -z "${CANDIDATE}" ]; then
        write_unresolved "no existing avm/res, avm/ptn, or avm/utl module path in the issue" "${MENTIONED}"
        exit 0
      fi
      # Every top-level module sits at depth four: avm/<res|ptn|utl>/<group>/<name>.
      TOP=$(printf '%s' "${CANDIDATE}" | cut -d/ -f1-4)
      if ! printf '%s' "${TOP}" | grep -Eq "${MODULE_RE}" || [ ! -f "${ROOT}/${TOP}/main.bicep" ]; then
        write_unresolved "resolved path ${CANDIDATE} has no top-level module" "${MENTIONED}"
        exit 0
      fi
      CHILD=''
      if [ "${CANDIDATE}" != "${TOP}" ]; then CHILD="${CANDIDATE}"; fi
      (cd "${ROOT}" && find "${TOP}" -name main.bicep -not -path '*/tests/*' -printf '%h\n') \
        | { grep -vx "${TOP}" || true; } | sort > "${WORK_DIR}/children.txt"
      (cd "${ROOT}" && find "${TOP}/tests/e2e" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' 2>/dev/null) \
        | sort > "${WORK_DIR}/scenarios.txt" || true
      (cd "${ROOT}" && find "${TOP}" -type f -name '*.bicep' -not -path '*/tests/*' -printf '%p\n') \
        | sort > "${WORK_DIR}/sources.txt" || true
      OWNERS=$(jq -c '(.owners // []) | map(select(type == "string"))' "${ROOT}/${TOP}/metadata.json" 2>/dev/null || echo 'null')
      MODULE_VERSION=$(jq -r '.version // empty' "${ROOT}/${TOP}/version.json" 2>/dev/null | tr -cd '0-9.' || true)
      COMMON_TYPES=$( (cd "${ROOT}" && { grep -rhoE "br/public:avm/utl/types/avm-common-types:[0-9.]+" "${TOP}" --include='*.bicep' || true; }) \
        | sed 's#.*:##' | sort -uV | jq -Rsc 'split("\n") | map(select(length > 0))')
      # Other modules pin a published version of this one. A fix here does not
      # reach them until they bump that pin. Test fixtures are excluded.
      (cd "${ROOT}" && { grep -rnoE "'br/public:${TOP}:[0-9]+\.[0-9]+\.[0-9]+'" avm --include='*.bicep' || true; }) \
        | { grep -v "^${TOP}/" || true; } | { grep -v '/tests/' || true; } \
        | sed -E "s#^([^:]+):([0-9]+):'br/public:[^:]+:([^']+)'#\1\t\2\t\3#" > "${WORK_DIR}/consumers.tsv"
      CONSUMERS=$(jq -Rsc 'split("\n") | map(select(length > 0) | split("\t") | {file:.[0], line:(.[1] | tonumber), version:.[2]})' "${WORK_DIR}/consumers.tsv")
      # Publishing creates one tag per module version: `<module_path>/<x.y.z>`.
      # The prefix also matches child-module tags, so keep exact versions only.
      latest_version() {
        local refs="${WORK_DIR}/refs-$(printf '%s' "$1" | tr '/' '_').txt"
        if ! gh api --paginate "repos/${REPO}/git/matching-refs/tags/$1/" --jq '.[].ref' > "${refs}"; then
          return 1
        fi
        sed -n "s#^refs/tags/$1/\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)\$#\1#p" "${refs}" | sort -V
      }
      TAGS_OK=true
      if ! latest_version "${TOP}" > "${WORK_DIR}/versions.txt"; then
        TAGS_OK=false
        : > "${WORK_DIR}/versions.txt"
      fi
      LATEST_VERSION=$(tail -n 1 "${WORK_DIR}/versions.txt")
      PUBLISHED_COUNT=$(grep -c . "${WORK_DIR}/versions.txt" || true)
      CHILD_LATEST=''
      if [ -n "${CHILD}" ]; then
        CHILD_LATEST=$(latest_version "${CHILD}" | tail -n 1 || true)
      fi
      if ! jq -n \
        --arg top "${TOP}" --arg child "${CHILD}" --arg source "${SOURCE}" --arg dropdown "${DROPDOWN}" \
        --arg reported "${REPORTED_VERSION}" --arg version "${MODULE_VERSION}" \
        --arg latest "${LATEST_VERSION}" --arg child_latest "${CHILD_LATEST}" \
        --argjson tags_ok "${TAGS_OK}" --argjson published_count "${PUBLISHED_COUNT:-0}" \
        --argjson owners "${OWNERS}" --argjson common_types "${COMMON_TYPES:-[]}" \
        --argjson consumers "${CONSUMERS:-[]}" --argjson mentioned "${MENTIONED}" \
        --rawfile children "${WORK_DIR}/children.txt" \
        --rawfile scenarios "${WORK_DIR}/scenarios.txt" \
        --rawfile sources "${WORK_DIR}/sources.txt" \
        '
          def lines: split("\n") | map(select(length > 0));
          def opt: if length > 0 then . else null end;
          {
            version: 1,
            loaded: true,
            resolved: true,
            reason: null,
            source: $source,
            module_path: $top,
            module_type: ($top | split("/")[1]),
            child_module_path: ($child | opt),
            child_latest_published_version: ($child_latest | opt),
            template_module_name: ($dropdown | opt),
            mentioned_modules: $mentioned,
            other_modules_mentioned: (
              [$mentioned[] | .resolved // empty | split("/")[0:4] | join("/")]
              | unique | map(select(. != $top))
            ),
            owners: $owners,
            version_file: ($version | opt),
            reported_version: ($reported | opt),
            published: {
              lookup_succeeded: $tags_ok,
              count: $published_count,
              latest_version: ($latest | opt)
            },
            child_modules: ($children | lines),
            e2e_scenarios: ($scenarios | lines),
            source_files: ($sources | lines | .[0:200]),
            source_files_truncated: (($sources | lines | length) > 200),
            avm_common_types_versions: $common_types,
            consumers: {
              count: ($consumers | length),
              pins: ($consumers | .[0:50]),
              truncated: (($consumers | length) > 50)
            }
          }
        ' > "${SCOPE_FILE}.tmp"; then
        write_unresolved "module scope assembly failed" "${MENTIONED}"
        exit 0
      fi
      mv "${SCOPE_FILE}.tmp" "${SCOPE_FILE}"
      jq -r '
        "- **Module scope:** `" + .module_path + "`"
        + (if .child_module_path then " (child `" + .child_module_path + "`)" else "" end)
        + ", from "
        + ({template_module_name:"the Module Name field", title_path:"a path in the title", body_path:"a path in the body"}[.source])
        + ". `version.json`: " + (.version_file // "missing")
        + "; latest published: "
        + (if .published.lookup_succeeded then (.published.latest_version // "none") else "lookup failed" end)
        + "; reported: " + (.reported_version // "not given")
        + "; " + (.child_modules | length | tostring) + " child module(s), "
        + (.e2e_scenarios | length | tostring) + " E2E scenario(s), "
        + (.consumers.count | tostring) + " pinned reference(s) from other modules."
        + (if (.other_modules_mentioned | length) > 0
           then " Also mentioned: " + (.other_modules_mentioned | map("`" + . + "`") | join(", ")) + "."
           else "" end)
      ' "${SCOPE_FILE}" > "${SCOPE_LINE}"
      cat "${SCOPE_LINE}"
  - name: Prefetch PR candidate evidence for target issue
    env:
      GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
      GH_AW_GITHUB_REPOSITORY: ${{ github.repository }}
      ISSUE_NUMBER: ${{ github.event.inputs.issue_number || github.event.issue.number }}
    run: |
      set -o pipefail
      mkdir -p /tmp/gh-aw/agent
      STATUS_FILE=/tmp/gh-aw/agent/pr-candidate-status.json
      INDEX_FILE=/tmp/gh-aw/agent/pr-candidate-screening-index.json
      INDEX_VERSION=1
      REPO="${GH_AW_GITHUB_REPOSITORY}"
      NUM="${ISSUE_NUMBER}"
      write_failure_contracts() {
        FAILURE_MESSAGE="$1"
        jq -n --arg issue "${NUM}" --arg repo "${REPO}" --arg error "${FAILURE_MESSAGE}" --argjson version "${INDEX_VERSION}" \
          '{
            version:$version,
            issue_number:($issue | tonumber? // $issue),
            repository:$repo,
            loaded:false,
            complete:false,
            success:false,
            errors:[$error],
            candidate_count:0,
            required_inspection:[],
            open_inventory_screening:[]
          }' > "${INDEX_FILE}"
        jq -n \
          --arg issue "${NUM}" \
          --arg repo "${REPO}" \
          --arg error "${FAILURE_MESSAGE}" \
          --arg index_path "${INDEX_FILE}" \
          --argjson index_version "${INDEX_VERSION}" \
          '{
            issue_number:($issue | tonumber? // $issue),
            repository:$repo,
            loaded:false,
            complete:false,
            success:false,
            errors:[$error],
            candidate_count:0,
            open_inventory_count:0,
            merged_inventory_count:0,
            required_inspection_count:0,
            required_inspection_numbers:[],
            exact_required_inspection_count:0,
            exact_required_inspection_numbers:[],
            timeline_required_inspection_count:0,
            timeline_required_inspection_numbers:[],
            commit_required_inspection_count:0,
            commit_required_inspection_numbers:[],
            screening_index_path:$index_path,
            index_version:$index_version
          }' > "${STATUS_FILE}"
      }
      if ! printf '%s' "${REPO}" | grep -Eq '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' \
        || ! printf '%s' "${NUM}" | grep -Eq '^[1-9][0-9]*$'; then
        write_failure_contracts "invalid repository or issue number"
        exit 0
      fi
      WORK_DIR=$(mktemp -d)
      CANDIDATES_JSONL="${WORK_DIR}/candidates.jsonl"
      ERRORS_FILE="${WORK_DIR}/errors.txt"
      : > "${CANDIDATES_JSONL}"
      : > "${ERRORS_FILE}"
      COMPLETE=true
      # Conservative fallback written up front: if this step dies before the final
      # write below, the agent still finds an honest "incomplete" file rather than a
      # stale or missing one, so it never treats a failed load as a false success.
      write_failure_contracts "prefetch step did not finish"
      record_error() {
        echo "$1" >> "${ERRORS_FILE}"
        COMPLETE=false
      }
      ISSUE_RAW="${WORK_DIR}/issue.json"
      if ! gh api "repos/${REPO}/issues/${NUM}" > "${ISSUE_RAW}" 2>>"${ERRORS_FILE}"; then
        echo '{"title":"","body":""}' > "${ISSUE_RAW}"
        record_error "issue metadata: gh api fetch failed for issue #${NUM}"
      fi
      # Source 1: issue timeline - cross-referenced PRs, including non-closing mentions.
      TIMELINE_RAW="${WORK_DIR}/timeline.jsonl"
      if gh api --paginate "repos/${REPO}/issues/${NUM}/timeline?per_page=100" > "${TIMELINE_RAW}" 2>>"${ERRORS_FILE}"; then
        jq -c -s --arg repo "${REPO}" '
          add // []
          | .[]
          | select(.event == "cross-referenced")
          | (.source.issue? // empty)
          | select(.repository_url == ("https://api.github.com/repos/" + $repo))
          | select(.pull_request != null)
          | {
              number: .number,
              title: .title,
              url: .html_url,
              state: (.state // "unknown" | ascii_upcase),
              draft: (.draft // false),
              merged: (.pull_request.merged_at != null),
              body: (.body // ""),
              source: "timeline_cross_reference",
              detail: "Timeline cross-reference on the issue (includes non-closing mentions)"
            }
        ' "${TIMELINE_RAW}" >> "${CANDIDATES_JSONL}" 2>>"${ERRORS_FILE}" || record_error "timeline: jq processing failed for issue #${NUM}"
      else
        record_error "timeline: gh api fetch failed for issue #${NUM}"
      fi
      # Bicep: the module directory resolved by the module-scope step. Empty means
      # unresolved, and the inventories below fall back to repository-wide scans.
      MODULE_PATH=$(jq -r 'select(.resolved == true) | .module_path // empty' /tmp/gh-aw/agent/module-scope.json 2>/dev/null || true)
      if ! printf '%s' "${MODULE_PATH}" | grep -Eq '^avm/(res|ptn|utl)/[a-z0-9-]+/[a-z0-9-]+$'; then
        MODULE_PATH=''
      fi
      ISSUE_CREATED=$(jq -r '.created_at // empty' "${ISSUE_RAW}" 2>/dev/null || true)
      OWNER_NAME="${REPO%%/*}"
      REPO_NAME="${REPO##*/}"
      # Source 2: exact-reference PR scan across every PR state. It provides exact
      # title/body matches and commit references. This repository has thousands of
      # PRs, so the scan walks PRs newest-updated first and stops after the first
      # page that reaches PRs last updated before the issue was created. A PR that
      # names #N in its title, body, or a pushed commit was updated after issue #N
      # existed, so stopping there loses no exact reference.
      GRAPHQL_QUERY="${WORK_DIR}/pr-scan.graphql"
      cat > "${GRAPHQL_QUERY}" <<'GRAPHQL_EOF'
      query($owner: String!, $repo: String!, $endCursor: String) {
        repository(owner: $owner, name: $repo) {
          pullRequests(first: 50, after: $endCursor, states: [OPEN, CLOSED, MERGED], orderBy: {field: UPDATED_AT, direction: DESC}) {
            pageInfo { hasNextPage endCursor }
            nodes {
              number
              title
              url
              state
              isDraft
              merged
              body
              updatedAt
              commits(first: 100) {
                pageInfo { hasNextPage endCursor }
                nodes { commit { oid message } }
              }
            }
          }
        }
      }
      GRAPHQL_EOF
      PR_SCAN_RAW="${WORK_DIR}/pr-scan.jsonl"
      : > "${PR_SCAN_RAW}"
      if [ -z "${ISSUE_CREATED}" ]; then
        record_error "graphql pr scan: issue creation time unavailable, so the scan has no safe stopping point"
      else
        CURSOR=''
        PAGE=0
        MAX_PAGES=100
        while :; do
          PAGE=$((PAGE + 1))
          if [ "${PAGE}" -gt "${MAX_PAGES}" ]; then
            record_error "graphql pr scan: reached ${MAX_PAGES} pages before PRs older than the issue - results may be partial"
            break
          fi
          PAGE_FILE="${WORK_DIR}/pr-scan-page.json"
          ARGS=(-F query="@${GRAPHQL_QUERY}" -f owner="${OWNER_NAME}" -f repo="${REPO_NAME}")
          if [ -n "${CURSOR}" ]; then ARGS+=(-f endCursor="${CURSOR}"); fi
          if ! gh api graphql "${ARGS[@]}" > "${PAGE_FILE}" 2>>"${ERRORS_FILE}"; then
            record_error "graphql pr scan: page ${PAGE} fetch failed for repo ${REPO}"
            break
          fi
          cat "${PAGE_FILE}" >> "${PR_SCAN_RAW}"
          printf '\n' >> "${PR_SCAN_RAW}"
          HAS_NEXT=$(jq -r '.data.repository.pullRequests.pageInfo.hasNextPage // false' "${PAGE_FILE}")
          CURSOR=$(jq -r '.data.repository.pullRequests.pageInfo.endCursor // empty' "${PAGE_FILE}")
          OLDEST=$(jq -r '[.data.repository.pullRequests.nodes[]?.updatedAt] | min // empty' "${PAGE_FILE}")
          if [ "${HAS_NEXT}" != "true" ] || [ -z "${CURSOR}" ]; then break; fi
          if [ -n "${OLDEST}" ] && [[ "${OLDEST}" < "${ISSUE_CREATED}" ]]; then break; fi
        done
      fi
      if [ -s "${PR_SCAN_RAW}" ]; then
        jq -c -s --arg num "${NUM}" --arg repo "${REPO}" '
          ("#" + $num + "\\b") as $numRef
          | ($repo + "#" + $num + "\\b") as $qualRef
          | ("(?i)\\b(refs?|fixes?|closes?|resolves?)\\b[[:space:]]*#" + $num + "\\b") as $bodyRef
          | [.[].data.repository.pullRequests.nodes[]?] as $prs
          | $prs[]
          | . as $pr
          | (
              (if (($pr.title // "") | test($numRef) or (($pr.title // "") | test($qualRef))) then
                [{number:$pr.number, title:$pr.title, url:$pr.url, state:$pr.state, draft:$pr.isDraft, merged:$pr.merged, body:($pr.body // ""), source:"issue_number_search_title", detail:("PR title contains #" + $num + " or a repo-qualified reference")}]
              else [] end)
              +
              (if (($pr.body // "") | test($numRef) or (($pr.body // "") | test($qualRef))) then
                [{number:$pr.number, title:$pr.title, url:$pr.url, state:$pr.state, draft:$pr.isDraft, merged:$pr.merged, body:($pr.body // ""), source:"issue_number_search_body", detail:("PR body contains #" + $num + " or a repo-qualified reference")}]
              else [] end)
              +
              [
                ($pr.commits.nodes[]? | .commit
                 | select((.message | test($numRef)) or (.message | test($qualRef)))
                 | {
                     number: $pr.number, title: $pr.title, url: $pr.url, state: $pr.state, draft: $pr.isDraft, merged: $pr.merged, body: ($pr.body // ""),
                     source: (if (.message | test($bodyRef)) then "commit_body_refs" else "commit_message_reference" end),
                     sha: .oid, message: .message,
                     detail: ("Commit message references #" + $num)
                   }
                )
              ]
            )
          | .[]
        ' "${PR_SCAN_RAW}" >> "${CANDIDATES_JSONL}" 2>>"${ERRORS_FILE}" || record_error "graphql pr scan: jq processing failed for issue #${NUM}"
        # Bicep: bulk PRs here can exceed 100 commits (one had 238). Fetch the
        # remaining commits of each such PR instead of marking the whole evidence
        # load incomplete, which would block fix closure for most issues.
        COMMIT_QUERY="${WORK_DIR}/pr-commits.graphql"
        cat > "${COMMIT_QUERY}" <<'GRAPHQL_EOF'
      query($owner: String!, $repo: String!, $number: Int!, $endCursor: String) {
        repository(owner: $owner, name: $repo) {
          pullRequest(number: $number) {
            number
            title
            url
            state
            isDraft
            merged
            body
            commits(first: 100, after: $endCursor) {
              pageInfo { hasNextPage endCursor }
              nodes { commit { oid message } }
            }
          }
        }
      }
      GRAPHQL_EOF
        jq -r -s '
          [.[].data.repository.pullRequests.nodes[]? | select(.commits.pageInfo.hasNextPage == true)]
          | unique_by(.number) | .[] | "\(.number)\t\(.commits.pageInfo.endCursor // "")"
        ' "${PR_SCAN_RAW}" > "${WORK_DIR}/truncated-commits.tsv" 2>>"${ERRORS_FILE}" \
          || record_error "graphql pr scan: jq commit-pagination check failed"
        while IFS=$'\t' read -r LONG_PR COMMIT_CURSOR; do
          [ -z "${LONG_PR}" ] && continue
          if [ -z "${COMMIT_CURSOR}" ]; then
            record_error "graphql pr scan: PR #${LONG_PR} has more than 100 commits but no continuation cursor; commit-reference evidence is incomplete"
            continue
          fi
          COMMIT_PAGES=0
          while [ -n "${COMMIT_CURSOR}" ]; do
            COMMIT_PAGES=$((COMMIT_PAGES + 1))
            if [ "${COMMIT_PAGES}" -gt 20 ]; then
              record_error "graphql pr scan: PR #${LONG_PR} has more than 2100 commits; commit-reference evidence is incomplete"
              break
            fi
            COMMIT_PAGE="${WORK_DIR}/pr-commits-page.json"
            if ! gh api graphql -F query="@${COMMIT_QUERY}" -f owner="${OWNER_NAME}" -f repo="${REPO_NAME}" \
              -F number="${LONG_PR}" -f endCursor="${COMMIT_CURSOR}" > "${COMMIT_PAGE}" 2>>"${ERRORS_FILE}"; then
              record_error "graphql pr scan: commit page ${COMMIT_PAGES} fetch failed for PR #${LONG_PR}; commit-reference evidence is incomplete"
              break
            fi
            jq -c --arg num "${NUM}" --arg repo "${REPO}" '
              ("#" + $num + "\\b") as $numRef
              | ($repo + "#" + $num + "\\b") as $qualRef
              | ("(?i)\\b(refs?|fixes?|closes?|resolves?)\\b[[:space:]]*#" + $num + "\\b") as $bodyRef
              | .data.repository.pullRequest as $pr
              | $pr.commits.nodes[]? | .commit
              | select((.message | test($numRef)) or (.message | test($qualRef)))
              | {
                  number: $pr.number, title: $pr.title, url: $pr.url, state: $pr.state, draft: $pr.isDraft, merged: $pr.merged, body: ($pr.body // ""),
                  source: (if (.message | test($bodyRef)) then "commit_body_refs" else "commit_message_reference" end),
                  sha: .oid, message: .message,
                  detail: ("Commit message references #" + $num)
                }
            ' "${COMMIT_PAGE}" >> "${CANDIDATES_JSONL}" 2>>"${ERRORS_FILE}" \
              || record_error "graphql pr scan: jq commit processing failed for PR #${LONG_PR}"
            if [ "$(jq -r '.data.repository.pullRequest.commits.pageInfo.hasNextPage // false' "${COMMIT_PAGE}")" = "true" ]; then
              COMMIT_CURSOR=$(jq -r '.data.repository.pullRequest.commits.pageInfo.endCursor // empty' "${COMMIT_PAGE}")
            else
              COMMIT_CURSOR=''
            fi
          done
        done < "${WORK_DIR}/truncated-commits.tsv"
      fi
      # Source 3: open PR inventory, so reference-free fixes remain discoverable.
      # Terraform inventories every open PR because every PR there is about its one
      # module. Here, keep the open PRs that change files under this module, name
      # its path, or change more than 100 files (too many to rule the module out).
      OPEN_QUERY="${WORK_DIR}/pr-open.graphql"
      cat > "${OPEN_QUERY}" <<'GRAPHQL_EOF'
      query($owner: String!, $repo: String!, $endCursor: String) {
        repository(owner: $owner, name: $repo) {
          pullRequests(first: 50, after: $endCursor, states: [OPEN], orderBy: {field: UPDATED_AT, direction: DESC}) {
            pageInfo { hasNextPage endCursor }
            nodes {
              number
              title
              url
              state
              isDraft
              merged
              body
              files(first: 100) {
                pageInfo { hasNextPage }
                nodes { path }
              }
            }
          }
        }
      }
      GRAPHQL_EOF
      OPEN_RAW="${WORK_DIR}/pr-open.jsonl"
      OPEN_PR_TOTAL=0
      if gh api graphql --paginate -F query="@${OPEN_QUERY}" -f owner="${OWNER_NAME}" -f repo="${REPO_NAME}" > "${OPEN_RAW}" 2>>"${ERRORS_FILE}"; then
        OPEN_PR_TOTAL=$(jq -s '[.[].data.repository.pullRequests.nodes[]?] | length' "${OPEN_RAW}" 2>>"${ERRORS_FILE}") \
          || { OPEN_PR_TOTAL=0; record_error "open pr inventory: jq count failed"; }
        jq -c -s --arg mod "${MODULE_PATH}" '
          [.[].data.repository.pullRequests.nodes[]?][]
          | . as $pr
          | [$pr.files.nodes[]?.path] as $files
          | ($pr.files.pageInfo.hasNextPage // false) as $truncated
          | (($mod != "") and any($files[]; startswith($mod + "/"))) as $touches
          | (($mod != "") and ((($pr.title // "") + " " + ($pr.body // "")) | contains($mod))) as $mentions
          | select(($mod == "") or $touches or $mentions or $truncated)
          | {number:$pr.number, title:$pr.title, url:$pr.url, state:$pr.state, draft:$pr.isDraft, merged:$pr.merged, body:($pr.body // ""),
             source:"open_pr_inventory",
             detail:(
               if $mod == "" then "Current open PR; module scope unresolved, so every open PR is screened"
               elif $touches then ("Current open PR that changes files under " + $mod)
               elif $mentions then ("Current open PR whose title or body names " + $mod)
               else "Current open PR with more than 100 changed files; this module cannot be ruled out"
               end),
             file_names:$files, files_truncated:$truncated, touches_module:$touches}
        ' "${OPEN_RAW}" >> "${CANDIDATES_JSONL}" 2>>"${ERRORS_FILE}" || record_error "open pr inventory: jq processing failed"
        LAST_HAS_NEXT=$(jq -s '[.[].data.repository.pullRequests.pageInfo.hasNextPage] | last // false' "${OPEN_RAW}" 2>>"${ERRORS_FILE}")
        if [ "${LAST_HAS_NEXT}" = "true" ]; then
          record_error "open pr inventory: pagination did not complete (hasNextPage still true) - results may be partial"
        fi
      else
        record_error "open pr inventory: gh api graphql fetch failed for repo ${REPO}"
      fi
      # Source 4: merged PR inventory, so an issue that was already fixed on the
      # default branch can be recognised even when nothing in the issue references
      # the fixing PR. Terraform takes the 25 most recently merged PRs in the
      # repository. Here that is a few days of unrelated merges, so walk the
      # default-branch commits that changed this module's directory instead.
      MERGED_CUTOFF="$(date -u -d '180 days ago' '+%Y-%m-%dT%H:%M:%SZ' 2>/dev/null || echo '1970-01-01T00:00:00Z')"
      MERGED_QUERY="${WORK_DIR}/pr-merged.graphql"
      cat > "${MERGED_QUERY}" <<'GRAPHQL_EOF'
      query($owner: String!, $repo: String!, $since: GitTimestamp!, $path: String) {
        repository(owner: $owner, name: $repo) {
          defaultBranchRef {
            name
            target {
              ... on Commit {
                history(first: 50, since: $since, path: $path) {
                  nodes {
                    associatedPullRequests(first: 5) {
                      nodes {
                        number
                        title
                        url
                        state
                        isDraft
                        merged
                        mergedAt
                        baseRefName
                        body
                        files(first: 100) {
                          pageInfo { hasNextPage }
                          nodes { path }
                        }
                      }
                    }
                  }
                }
              }
            }
          }
        }
      }
      GRAPHQL_EOF
      MERGED_RAW="${WORK_DIR}/pr-merged.json"
      MERGED_ARGS=(-F query="@${MERGED_QUERY}" -f owner="${OWNER_NAME}" -f repo="${REPO_NAME}" -f since="${MERGED_CUTOFF}")
      if [ -n "${MODULE_PATH}" ]; then MERGED_ARGS+=(-f path="${MODULE_PATH}"); fi
      if gh api graphql "${MERGED_ARGS[@]}" > "${MERGED_RAW}" 2>>"${ERRORS_FILE}"; then
        jq -c --arg mod "${MODULE_PATH}" '
          .data.repository.defaultBranchRef as $branch
          | [$branch.target.history.nodes[]?.associatedPullRequests.nodes[]?
             | select(.merged == true and .baseRefName == $branch.name)]
          | unique_by(.number) | sort_by(.mergedAt) | reverse | .[0:25]
          | .[]
          | {number:.number, title:.title, url:.url, state:.state, draft:.isDraft, merged:.merged, body:(.body // ""),
             source:"merged_pr_inventory",
             detail:(
               if $mod == "" then "Recently merged PR; screen for a fix that already shipped on the default branch"
               else ("Merged PR that changed " + $mod + " in the last 180 days; screen for a fix that already shipped")
               end),
             file_names:[.files.nodes[]?.path], files_truncated:(.files.pageInfo.hasNextPage // false), touches_module:($mod != "")}
        ' "${MERGED_RAW}" >> "${CANDIDATES_JSONL}" 2>>"${ERRORS_FILE}" || record_error "merged pr inventory: jq processing failed"
      else
        record_error "merged pr inventory: gh api graphql fetch failed for repo ${REPO}"
      fi
      # Source 5: exact issue-number search across PR comments (all states, no date limit).
      for VARIANT in "#${NUM}" "${REPO}#${NUM}"; do
        SAFE_NAME=$(echo "${VARIANT}" | tr -c 'a-zA-Z0-9' '_')
        COMMENT_SEARCH_RAW="${WORK_DIR}/comment-search-${SAFE_NAME}.jsonl"
        if gh api --paginate --method GET search/issues -f q="repo:${REPO} is:pr in:comments \"${VARIANT}\"" > "${COMMENT_SEARCH_RAW}" 2>>"${ERRORS_FILE}"; then
          jq -c -s '
            [.[] | (.items // [])[]?]
            | .[]
            | {
                number: .number, title: .title, url: .html_url, state: (.state | ascii_upcase),
                draft: (.draft // false), merged: (.pull_request.merged_at != null),
                body: (.body // ""), source: "issue_number_search_comment",
                detail: "Matched via GitHub search in a PR comment"
              }
          ' "${COMMENT_SEARCH_RAW}" >> "${CANDIDATES_JSONL}" 2>>"${ERRORS_FILE}" || record_error "comment search: jq processing failed for variant ${VARIANT}"
          SEARCH_TOTAL=$(jq -s '[.[].total_count // 0] | max // 0' "${COMMENT_SEARCH_RAW}" 2>>"${ERRORS_FILE}") \
            || { SEARCH_TOTAL=1; record_error "comment search: jq total-count check failed for variant ${VARIANT}"; }
          SEARCH_COLLECTED=$(jq -s '[.[] | (.items // []) | length] | add // 0' "${COMMENT_SEARCH_RAW}" 2>>"${ERRORS_FILE}") \
            || { SEARCH_COLLECTED=0; record_error "comment search: jq result-count check failed for variant ${VARIANT}"; }
          if [ "${SEARCH_TOTAL}" -gt "${SEARCH_COLLECTED}" ]; then
            record_error "comment search: GitHub search returned ${SEARCH_COLLECTED} of ${SEARCH_TOTAL} results for ${VARIANT} (1000-result cap or incomplete pagination)"
          fi
        else
          record_error "comment search: gh api search fetch failed for variant ${VARIANT}"
        fi
      done
      # Merge and de-dupe by PR number, preserving every source and its evidence so
      # Step 6 can report related/partial PRs even when they are not linked.
      if [ -s "${CANDIDATES_JSONL}" ]; then
        jq -c -s '
          group_by(.number)
          | map({
              number: .[0].number,
              title: (first(.[] | select(.title != null and .title != "") | .title) // .[0].title),
              url: (first(.[] | select(.url != null and .url != "") | .url) // .[0].url),
              state: (first(.[] | select(.state != null and .state != "") | .state) // .[0].state),
              draft: (any(.[]; .draft == true)),
              merged: (any(.[]; .merged == true)),
              body_excerpt: ((first(.[] | select(.body != null and .body != "") | .body) // "")[0:600]),
              sources: ([.[] | .source] | unique),
              file_names: ([.[] | .file_names[]?] | unique),
              files_truncated: (any(.[]; .files_truncated == true)),
              touches_module: (any(.[]; .touches_module == true)),
              evidence: [.[] | {source, detail, sha, message} | with_entries(select(.value != null))]
            })
          | sort_by(.number)
        ' "${CANDIDATES_JSONL}" > "${WORK_DIR}/deduped.json" 2>>"${ERRORS_FILE}" || record_error "dedupe: jq processing failed"
      else
        echo '[]' > "${WORK_DIR}/deduped.json"
      fi
      if [ ! -s "${WORK_DIR}/deduped.json" ]; then
        echo '[]' > "${WORK_DIR}/deduped.json"
      fi
      CANDIDATE_COUNT=$(jq 'length' "${WORK_DIR}/deduped.json" 2>/dev/null || echo 0)
      # Build a compact index for inventory screening, bounded so the agent never
      # has to print a large file to enumerate candidates.
      jq -n \
        --arg issue "${NUM}" \
        --arg repo "${REPO}" \
        --argjson complete "${COMPLETE}" \
        --argjson version "${INDEX_VERSION}" \
        --slurpfile issue_data "${ISSUE_RAW}" \
        --slurpfile candidates "${WORK_DIR}/deduped.json" \
        --arg mod "${MODULE_PATH}" \
        --rawfile errorlog "${ERRORS_FILE}" \
        '
          # Bicep: drop issue-form headings and fixed answers so template text
          # ("Check for previous/existing GitHub issues") never scores as overlap.
          def template_text:
            gsub("\r"; "")
            | split("\n")
            | map(select(
                (startswith("### ") | not)
                and (. != "_No response_")
                and (contains("I have checked for previous/existing GitHub issues") | not)
              ))
            | join("\n");
          def tokens:
            ascii_downcase
            | gsub("[^a-z0-9_]+"; " ")
            | split(" ")
            # Keep snake_case compounds whole and also emit their parts, so prose
            # terms ("role assignment") can match identifiers ("role_assignments").
            | map(. as $raw | [$raw] + (if ($raw | test("_")) then ($raw | split("_")) else [] end))
            | flatten
            | map(select(length >= 4))
            | map(
                if test("^[a-z][a-z0-9_]*s$") and length > 4 and (endswith("ss") | not)
                then .[0:-1]
                else .
                end
              )
            | . as $tokens
            | [
                "about","above","across","after","again","against","already","also","although","always",
                "among","another","appear","applied","apply","available","because","before","being","below",
                "between","body","branch","change","changes","check","checked","clear","code","configuration",
                "continue","correlation","could","current","default","description","details","during","each",
                "error","example","existing","fails","from","github","have","having","include","issue","later",
                "main","make","module","more","need","needed","other","passes","please","provider","request",
                "resource","should","state","still","than","that","their","then","there","these","they","this",
                "through","type","update","using","value","version","when","where","which","while","with","would"
              ] as $stop
            | $tokens
            | map(. as $token | select(($stop | index($token)) == null))
            | unique;
          def overlap($left; $right):
            [$left[] as $token | select(($right | index($token)) != null) | $token] | unique | sort;
          # Filenames that appear in nearly every AVM Bicep PR carry no discovery
          # signal: main.bicep, main.json, README.md, CHANGELOG.md, version.json,
          # metadata.json, tests/e2e/<scenario>/main.test.bicep, dependencies.bicep.
          def ubiquitous_file_tokens:
            [
              "aligned","bicep","changelog","default","dependencie","example","json",
              "license","metadata","readme","test","unit","version"
            ];
          def has_source($names): any(.sources[]?; . as $source | ($names | index($source)) != null);
          def is_required:
            has_source([
              "timeline_cross_reference",
              "issue_number_search_title",
              "issue_number_search_body",
              "issue_number_search_comment",
              "commit_body_refs",
              "commit_message_reference"
            ]);
          (($issue_data[0].title // "") | tokens) as $issue_title_tokens
          | (($issue_data[0].body // "") | template_text | tokens) as $issue_body_tokens
          # Bicep: the inventory is already scoped to the module, so words from
          # the module path itself (e.g. "redis", "enterprise") carry no signal.
          # Bulk PRs touch hundreds of modules, so only files under the module
          # path are scored; other modules file names match almost any issue.
          | ($mod | tokens) as $mod_tokens
          | def compact_candidate:
              . as $candidate
              | (($candidate.title // "") | tokens) as $pr_title_tokens
              | (($candidate.body_excerpt // "") | tokens) as $pr_body_tokens
              | (
                  [($candidate.file_names[]? // "") | select($mod == "" or startswith($mod + "/")) | tokens[]]
                  | unique | . - $mod_tokens
                ) as $pr_file_tokens
              | overlap($issue_title_tokens; $pr_title_tokens) as $title_title
              | overlap($issue_title_tokens; $pr_body_tokens) as $title_body
              | overlap($issue_body_tokens; $pr_title_tokens) as $body_title
              | overlap($issue_body_tokens; $pr_body_tokens) as $body_body
              | overlap(($issue_title_tokens + $issue_body_tokens | unique); $pr_file_tokens) as $file_matches
              | overlap($issue_title_tokens; $pr_file_tokens) as $title_file
              | (
                  $title_file
                  | map(. as $token | select((ubiquitous_file_tokens | index($token)) == null))
                ) as $title_file_distinct
              | (
                  (($title_title | length) * 5)
                  + (($title_body | length) * 3)
                  + (($body_title | length) * 2)
                  + ([($body_body | length), 4] | min)
                  + (($file_matches | length) * 2)
                  + (($title_file_distinct | length) * 3)
                ) as $score
              | {
                  number: $candidate.number,
                  title: $candidate.title,
                  sources: $candidate.sources,
                  url: $candidate.url,
                  state: $candidate.state,
                  draft: $candidate.draft,
                  merged: $candidate.merged,
                  body_excerpt: (($candidate.body_excerpt // "")[0:280]),
                  # Bicep: list files under the module path first so the 12-name
                  # cap does not hide them behind other modules in a bulk PR.
                  file_names: (
                    ($candidate.file_names // [])
                    | (map(select($mod != "" and startswith($mod + "/"))) + map(select(($mod != "" and startswith($mod + "/")) | not)))
                    | .[0:12]
                  ),
                  file_names_truncated: (
                    ($candidate.files_truncated == true)
                    or (($candidate.file_names // []) | length > 12)
                  ),
                  touches_module: ($candidate.touches_module == true),
                  open_inventory: (($candidate.sources | index("open_pr_inventory")) != null),
                  merged_inventory: (($candidate.sources | index("merged_pr_inventory")) != null),
                  lexical_relevance: {
                    version: 1,
                    score: $score,
                    plausible: (
                      ($score >= 15)
                      or (($title_title | length) >= 3)
                      or (($title_file_distinct | length) >= 2)
                    ),
                    signals: {
                      issue_title_to_pr_title: $title_title[0:10],
                      issue_title_to_pr_body: $title_body[0:10],
                      issue_body_to_pr_title: $body_title[0:10],
                      issue_body_to_pr_body: $body_body[0:10],
                      issue_identifiers_to_file_names: $file_matches[0:10],
                      issue_title_to_file_names: $title_file_distinct[0:10]
                    }
                  }
                };
          {
            version: $version,
            issue_number: ($issue | tonumber),
            repository: $repo,
            loaded: true,
            complete: $complete,
            success: $complete,
            errors: ($errorlog | split("\n") | map(select(length > 0) | .[0:240]) | .[0:20]),
            candidate_count: ($candidates[0] | length),
            open_inventory_count: ([$candidates[0][] | select(.sources | index("open_pr_inventory"))] | length),
            merged_inventory_count: ([$candidates[0][] | select(.sources | index("merged_pr_inventory"))] | length),
            required_inspection_count: ([$candidates[0][] | select(is_required)] | length),
            required_inspection_numbers: ([$candidates[0][] | select(is_required) | .number] | unique | sort),
            required_inspection: [
              $candidates[0][] | select(is_required) | compact_candidate
            ],
            open_inventory_screening: [
              $candidates[0][] | select(is_required | not) | compact_candidate
            ]
          }
        ' > "${INDEX_FILE}" 2>>"${ERRORS_FILE}" || {
          record_error "screening index: jq generation failed"
          write_failure_contracts "screening index generation failed"
          rm -rf "${WORK_DIR}"
          exit 0
        }
      if ! jq -e --argjson expected "${CANDIDATE_COUNT}" '
        (.version == 1)
        and (.candidate_count == $expected)
        and (.required_inspection_count == (.required_inspection | length))
        and (.required_inspection_numbers == ([.required_inspection[].number] | unique | sort))
        and (([.required_inspection[].number] + [.open_inventory_screening[].number]) | length == $expected)
        and (([.required_inspection[].number] + [.open_inventory_screening[].number]) | unique | length == $expected)
        and (([.required_inspection[], .open_inventory_screening[]] | map(select(.open_inventory)) | length) == .open_inventory_count)
        and (([.required_inspection[], .open_inventory_screening[]] | map(select(.merged_inventory)) | length) == .merged_inventory_count)
        and (all(.required_inspection[]; (.sources | any(. != "open_pr_inventory" and . != "merged_pr_inventory"))))
        and (all(.open_inventory_screening[]; (.sources | length > 0) and (.sources | all(. == "open_pr_inventory" or . == "merged_pr_inventory"))))
        and (all(.required_inspection[], .open_inventory_screening[];
          (.body_excerpt | length) <= 280 and (.file_names | length) <= 12
        ))
      ' "${INDEX_FILE}" >/dev/null 2>>"${ERRORS_FILE}"; then
        record_error "screening index: count, uniqueness, or partition invariant failed"
        write_failure_contracts "screening index invariant failed"
        rm -rf "${WORK_DIR}"
        exit 0
      fi
      jq -n \
        --arg issue "${NUM}" \
        --arg repo "${REPO}" \
        --arg index_path "${INDEX_FILE}" \
        --argjson index_version "${INDEX_VERSION}" \
        --argjson complete "${COMPLETE}" \
        --slurpfile candidates "${WORK_DIR}/deduped.json" \
        --arg module_path "${MODULE_PATH}" \
        --argjson open_pr_total "${OPEN_PR_TOTAL:-0}" \
        --rawfile errorlog "${ERRORS_FILE}" \
        '
          def numbers_with($sources):
            [
              $candidates[0][]
              | select(any(.sources[]?; . as $source | ($sources | index($source)) != null))
              | .number
            ] | unique | sort;
          (numbers_with([
            "issue_number_search_title",
            "issue_number_search_body",
            "issue_number_search_comment"
          ])) as $exact
          | (numbers_with(["timeline_cross_reference"])) as $timeline
          | (numbers_with(["commit_body_refs","commit_message_reference"])) as $commit
          | (($exact + $timeline + $commit) | unique | sort) as $required
          | (numbers_with(["open_pr_inventory"])) as $inventory
          | (numbers_with(["merged_pr_inventory"])) as $merged_inventory
          | {
              issue_number: ($issue | tonumber),
              repository: $repo,
              loaded: true,
              complete: $complete,
              success: $complete,
              errors: ($errorlog | split("\n") | map(select(length > 0) | .[0:240]) | .[0:20]),
              candidate_count: ($candidates[0] | length),
              open_inventory_count: ($inventory | length),
              merged_inventory_count: ($merged_inventory | length),
              required_inspection_count: ($required | length),
              required_inspection_numbers: $required,
              exact_required_inspection_count: ($exact | length),
              exact_required_inspection_numbers: $exact,
              timeline_required_inspection_count: ($timeline | length),
              timeline_required_inspection_numbers: $timeline,
              commit_required_inspection_count: ($commit | length),
              commit_required_inspection_numbers: $commit,
              screening_index_path: $index_path,
              index_version: $index_version,
              module_path: (if $module_path == "" then null else $module_path end),
              open_pr_total: $open_pr_total
            }
        ' > "${STATUS_FILE}"
      echo "PR candidate prefetch: candidates=${CANDIDATE_COUNT}, status=${STATUS_FILE}, index=${INDEX_FILE}, complete=${COMPLETE}"
      rm -rf "${WORK_DIR}"
  - name: Prefetch duplicate issue candidates for target issue
    env:
      GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
      GH_AW_GITHUB_REPOSITORY: ${{ github.repository }}
      ISSUE_NUMBER: ${{ github.event.inputs.issue_number || github.event.issue.number }}
    run: |
      set -o pipefail
      mkdir -p /tmp/gh-aw/agent
      INDEX_FILE=/tmp/gh-aw/agent/issue-candidate-index.json
      INDEX_VERSION=1
      REPO="${GH_AW_GITHUB_REPOSITORY}"
      NUM="${ISSUE_NUMBER}"
      # Bicep: the module directory resolved by the module-scope step.
      MODULE_PATH=$(jq -r 'select(.resolved == true) | .module_path // empty' /tmp/gh-aw/agent/module-scope.json 2>/dev/null || true)
      if ! printf '%s' "${MODULE_PATH}" | grep -Eq '^avm/(res|ptn|utl)/[a-z0-9-]+/[a-z0-9-]+$'; then
        MODULE_PATH=''
      fi
      MODULE_QUERY=''
      if [ -n "${MODULE_PATH}" ]; then MODULE_QUERY="\"${MODULE_PATH}\""; fi
      write_failure_index() {
        jq -n --arg issue "${NUM}" --arg repo "${REPO}" --arg error "$1" --argjson version "${INDEX_VERSION}" \
          '{
            version:$version,
            issue_number:($issue | tonumber? // $issue),
            repository:$repo,
            loaded:false,
            complete:false,
            success:false,
            errors:[$error],
            query_count:0,
            queries:[],
            candidate_count:0,
            open_candidate_count:0,
            must_compare:[],
            candidates:[]
          }' > "${INDEX_FILE}"
      }
      if ! printf '%s' "${REPO}" | grep -Eq '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' \
        || ! printf '%s' "${NUM}" | grep -Eq '^[1-9][0-9]*$'; then
        write_failure_index "invalid repository or issue number"
        exit 0
      fi
      WORK_DIR=$(mktemp -d)
      ERRORS_FILE="${WORK_DIR}/errors.txt"
      RESULTS_JSONL="${WORK_DIR}/results.jsonl"
      QUERIES_JSONL="${WORK_DIR}/queries.jsonl"
      QUERY_LIST="${WORK_DIR}/queries.txt"
      : > "${ERRORS_FILE}"
      : > "${RESULTS_JSONL}"
      : > "${QUERIES_JSONL}"
      : > "${QUERY_LIST}"
      COMPLETE=true
      # Conservative fallback written up front, matching the PR prefetch contract.
      write_failure_index "duplicate prefetch step did not finish"
      record_error() {
        echo "$1" >> "${ERRORS_FILE}"
        COMPLETE=false
      }
      ISSUE_RAW="${WORK_DIR}/issue.json"
      if ! gh api "repos/${REPO}/issues/${NUM}" > "${ISSUE_RAW}" 2>>"${ERRORS_FILE}"; then
        echo '{"title":"","body":""}' > "${ISSUE_RAW}"
        record_error "issue metadata: gh api fetch failed for issue #${NUM}"
      fi
      # Derive search terms from the issue title with the same tokenizer the PR
      # screening index uses: GitHub ANDs every term, so emit short broad pairs
      # rather than one long precise query. The remedy-worded variants exist
      # because the same gap is filed twice, once as a symptom and once as a
      # feature request, and those two share almost no vocabulary.
      jq -r '
        def tokens:
          ascii_downcase
          | gsub("[^a-z0-9_]+"; " ")
          | split(" ")
          | map(. as $raw | [$raw] + (if ($raw | test("_")) then ($raw | split("_")) else [] end))
          | flatten
          | map(select(length >= 4))
          | map(
              if test("^[a-z][a-z0-9_]*s$") and length > 4 and (endswith("ss") | not)
              then .[0:-1]
              else .
              end
            )
          | . as $tokens
          | [
              "about","above","across","after","again","against","already","also","although","always",
              "among","another","appear","applied","apply","available","because","before","being","below",
              "between","body","branch","change","changes","check","checked","clear","code","configuration",
              "continue","correlation","could","current","default","description","details","during","each",
              "error","example","existing","fails","from","github","have","having","include","issue","later",
              "main","make","module","more","need","needed","other","passes","please","provider","request",
              "resource","should","state","still","than","that","their","then","there","these","they","this",
              "through","type","update","using","value","version","when","where","which","while","with","would"
            ] as $stop
          | $tokens
          | map(. as $token | select(($stop | index($token)) == null))
          | unique;
        ((.title // "") | tokens | sort_by(- length) | .[0:4]) as $top
        | (
            if ($top | length) >= 2
            then [range(0; $top | length) as $i | range($i + 1; $top | length) as $j | ($top[$i] + " " + $top[$j])]
            else $top
            end
          ) as $pairs
        | (
            $pairs
            + (
                if ($top | length) > 0
                then [($top[0] + " allow"), ($top[0] + " support"), ($top[0] + " custom")]
                else []
                end
              )
          )
        | unique
        | .[]
      ' "${ISSUE_RAW}" 2>>"${ERRORS_FILE}" | tr -d '\r' > "${QUERY_LIST}" || record_error "query derivation: jq processing failed"
      QUERY_COUNT=0
      while IFS= read -r QUERY_TERMS; do
        if [ -z "${QUERY_TERMS}" ]; then
          continue
        fi
        # Bicep: generic title words ("deployment", "managed", "optional") match
        # dozens of unrelated issues across 500+ modules. When the module is
        # known, title-pair queries search only that module's issues. The
        # remedy-worded queries stay repository-wide so a feature request filed
        # under another module or without a path is still found.
        if [ -n "${MODULE_QUERY}" ] && ! printf '%s' "${QUERY_TERMS}" | grep -Eq ' (allow|support|custom)$'; then
          QUERY_TERMS="${MODULE_QUERY} ${QUERY_TERMS}"
        fi
        QUERY_COUNT=$((QUERY_COUNT + 1))
        RESPONSE="${WORK_DIR}/search-${QUERY_COUNT}.json"
        if gh api -X GET search/issues \
          -f q="repo:${REPO} is:issue ${QUERY_TERMS}" \
          -f per_page=30 > "${RESPONSE}" 2>>"${ERRORS_FILE}"; then
          jq -c --arg query "${QUERY_TERMS}" --argjson target "${NUM}" '
            {
              query: $query,
              total_count: (.total_count // 0),
              numbers: [.items[]? | select(.pull_request == null) | select(.number != $target) | .number] | unique | sort
            }
          ' "${RESPONSE}" >> "${QUERIES_JSONL}" 2>>"${ERRORS_FILE}" \
            || record_error "search: jq summary failed for query [${QUERY_TERMS}]"
          jq -c --arg query "${QUERY_TERMS}" --argjson target "${NUM}" '
            # Bicep: issue forms put the reporter text under "### Description",
            # after a checkbox and dropdowns that would fill a 280-character excerpt.
            def description_text:
              gsub("\r"; "")
              | (if contains("### Description") then (split("### Description")[1] | split("\n### ")[0]) else . end)
              | gsub("\\A\\s+"; "");
            .items[]?
            | select(.pull_request == null)
            | select(.number != $target)
            | {
                number: .number,
                title: (.title // ""),
                url: .html_url,
                state: (.state // "unknown"),
                created_at: (.created_at // ""),
                body_excerpt: ((.body // "") | description_text | .[0:280]),
                query: $query
              }
          ' "${RESPONSE}" >> "${RESULTS_JSONL}" 2>>"${ERRORS_FILE}" \
            || record_error "search: jq extraction failed for query [${QUERY_TERMS}]"
        else
          record_error "search: gh api failed for query [${QUERY_TERMS}]"
        fi
        sleep 2
      done < "${QUERY_LIST}"
      # Bicep: every earlier issue filed against the same module, whatever its
      # wording. Terraform does not need this query because each repository holds
      # one module. Up to three pages of 100; the busiest module had 183 issues.
      if [ -n "${MODULE_QUERY}" ]; then
        QUERY_COUNT=$((QUERY_COUNT + 1))
        MODULE_PAGES="${WORK_DIR}/module-search.jsonl"
        : > "${MODULE_PAGES}"
        MODULE_COLLECTED=0
        MODULE_TOTAL=0
        for PAGE in 1 2 3; do
          if ! gh api -X GET search/issues \
            -f q="repo:${REPO} is:issue ${MODULE_QUERY}" \
            -f per_page=100 -f page="${PAGE}" >> "${MODULE_PAGES}" 2>>"${ERRORS_FILE}"; then
            record_error "search: gh api failed for module query page ${PAGE}"
            break
          fi
          MODULE_COLLECTED=$(jq -s '[.[].items[]?] | length' "${MODULE_PAGES}" 2>>"${ERRORS_FILE}" || echo 0)
          MODULE_TOTAL=$(jq -s '[.[].total_count // 0] | max // 0' "${MODULE_PAGES}" 2>>"${ERRORS_FILE}" || echo 0)
          if [ "${MODULE_COLLECTED}" -ge "${MODULE_TOTAL}" ]; then break; fi
          sleep 2
        done
        if [ "${MODULE_COLLECTED}" -lt "${MODULE_TOTAL}" ]; then
          record_error "search: module query returned ${MODULE_COLLECTED} of ${MODULE_TOTAL} results"
        fi
        jq -s -c --arg query "${MODULE_QUERY}" --argjson target "${NUM}" '
          {
            query: $query,
            total_count: ([.[].total_count // 0] | max // 0),
            numbers: ([.[].items[]? | select(.pull_request == null) | select(.number != $target) | .number] | unique | sort)
          }
        ' "${MODULE_PAGES}" >> "${QUERIES_JSONL}" 2>>"${ERRORS_FILE}" \
          || record_error "search: jq summary failed for module query"
        jq -c --arg query "${MODULE_QUERY}" --argjson target "${NUM}" '
          def description_text:
            gsub("\r"; "")
            | (if contains("### Description") then (split("### Description")[1] | split("\n### ")[0]) else . end)
            | gsub("\\A\\s+"; "");
          .items[]?
          | select(.pull_request == null)
          | select(.number != $target)
          | {
              number: .number,
              title: (.title // ""),
              url: .html_url,
              state: (.state // "unknown"),
              created_at: (.created_at // ""),
              body_excerpt: ((.body // "") | description_text | .[0:280]),
              query: $query
            }
        ' "${MODULE_PAGES}" >> "${RESULTS_JSONL}" 2>>"${ERRORS_FILE}" \
          || record_error "search: jq extraction failed for module query"
      fi
      jq -s -c '.' "${RESULTS_JSONL}" > "${WORK_DIR}/results.json" 2>>"${ERRORS_FILE}" \
        || { echo '[]' > "${WORK_DIR}/results.json"; record_error "aggregation: results slurp failed"; }
      jq -s -c '.' "${QUERIES_JSONL}" > "${WORK_DIR}/queries.json" 2>>"${ERRORS_FILE}" \
        || { echo '[]' > "${WORK_DIR}/queries.json"; record_error "aggregation: queries slurp failed"; }
      jq -n \
        --arg issue "${NUM}" \
        --arg repo "${REPO}" \
        --argjson complete "${COMPLETE}" \
        --argjson version "${INDEX_VERSION}" \
        --argjson query_count "${QUERY_COUNT}" \
        --slurpfile issue_data "${ISSUE_RAW}" \
        --slurpfile results "${WORK_DIR}/results.json" \
        --slurpfile queries "${WORK_DIR}/queries.json" \
        --arg module_query "${MODULE_QUERY}" \
        --rawfile errorlog "${ERRORS_FILE}" \
        '
          def template_text:
            gsub("\r"; "")
            | split("\n")
            | map(select(
                (startswith("### ") | not)
                and (. != "_No response_")
                and (contains("I have checked for previous/existing GitHub issues") | not)
              ))
            | join("\n");
          def tokens:
            ascii_downcase
            | gsub("[^a-z0-9_]+"; " ")
            | split(" ")
            | map(. as $raw | [$raw] + (if ($raw | test("_")) then ($raw | split("_")) else [] end))
            | flatten
            | map(select(length >= 4))
            | map(
                if test("^[a-z][a-z0-9_]*s$") and length > 4 and (endswith("ss") | not)
                then .[0:-1]
                else .
                end
              )
            | . as $tokens
            | [
                "about","above","across","after","again","against","already","also","although","always",
                "among","another","appear","applied","apply","available","because","before","being","below",
                "between","body","branch","change","changes","check","checked","clear","code","configuration",
                "continue","correlation","could","current","default","description","details","during","each",
                "error","example","existing","fails","from","github","have","having","include","issue","later",
                "main","make","module","more","need","needed","other","passes","please","provider","request",
                "resource","should","state","still","than","that","their","then","there","these","they","this",
                "through","type","update","using","value","version","when","where","which","while","with","would"
              ] as $stop
            | $tokens
            | map(. as $token | select(($stop | index($token)) == null))
            | unique;
          def overlap($left; $right):
            [$left[] as $token | select(($right | index($token)) != null) | $token] | unique | sort;
          # Bicep: words from the module path (e.g. "cache", "redi", "enterprise")
          # appear in every same-module issue, including bare failure reports
          # titled with the module name. same_module already rewards that match,
          # so the path words are dropped from the word-overlap score.
          ($module_query | tokens) as $mod_tokens
          | ((($issue_data[0].title // "") | tokens) - $mod_tokens) as $issue_title_tokens
          | ((($issue_data[0].body // "") | template_text | tokens) - $mod_tokens) as $issue_body_tokens
          | (
              $results[0]
              | group_by(.number)
              | map(
                  .[0] as $first
                  | ($first.title | tokens) as $cand_title_tokens
                  | ($first.body_excerpt | tokens) as $cand_body_tokens
                  | overlap($issue_title_tokens; $cand_title_tokens) as $title_title
                  | overlap($issue_title_tokens; $cand_body_tokens) as $title_body
                  | overlap($issue_body_tokens; $cand_title_tokens) as $body_title
                  # Bicep: a candidate filed against the same module earns a fixed
                  # boost. It still needs word overlap to reach must_compare (12).
                  | ($module_query != "" and any(.[]; .query == $module_query)) as $same_module
                  | (
                      (($title_title | length) * 5)
                      + (($title_body | length) * 3)
                      + (($body_title | length) * 2)
                      + (if $same_module then 6 else 0 end)
                    ) as $score
                  | {
                      number: $first.number,
                      title: $first.title,
                      url: $first.url,
                      state: $first.state,
                      created_at: $first.created_at,
                      body_excerpt: $first.body_excerpt,
                      matched_queries: ([.[].query] | unique | sort),
                      same_module: $same_module,
                      lexical_relevance: {
                        version: 1,
                        score: $score,
                        signals: {
                          issue_title_to_candidate_title: $title_title[0:10],
                          issue_title_to_candidate_body: $title_body[0:10],
                          issue_body_to_candidate_title: $body_title[0:10]
                        }
                      }
                    }
                )
              | sort_by(.number)
            ) as $candidates
          | ([$candidates[] | select(.state == "open") | .number] | sort) as $open_numbers
          | ([$candidates[]
              | select(.lexical_relevance.score >= 12)]
             | sort_by(-.lexical_relevance.score, .number)
             | .[0:6]
             | map(.number)) as $must_compare
          | {
              version: $version,
              issue_number: ($issue | tonumber),
              repository: $repo,
              loaded: true,
              complete: $complete,
              success: $complete,
              errors: ($errorlog | split("\n") | map(select(length > 0) | .[0:240]) | .[0:20]),
              query_count: $query_count,
              queries: $queries[0],
              candidate_count: ($candidates | length),
              open_candidate_count: ($open_numbers | length),
              must_compare: $must_compare,
              candidates: $candidates
            }
        ' > "${INDEX_FILE}"
      echo "Duplicate candidate prefetch: queries=${QUERY_COUNT}, index=${INDEX_FILE}, complete=${COMPLETE}"
      rm -rf "${WORK_DIR}"
  - name: Render triage evidence blocks
    run: |
      set -o pipefail
      AGENT_DIR=/tmp/gh-aw/agent
      mkdir -p "${AGENT_DIR}"
      DUP_INDEX="${AGENT_DIR}/issue-candidate-index.json"
      PR_STATUS="${AGENT_DIR}/pr-candidate-status.json"
      PR_INDEX="${AGENT_DIR}/pr-candidate-screening-index.json"
      AUDIT_FILE="${AGENT_DIR}/triage-audit-block.md"
      STATUS_LINE="${AGENT_DIR}/triage-screening-status.md"
      VALIDATION_FILE="${AGENT_DIR}/pr-evidence-validation.json"
      printf '%s\n' '{"valid":false}' > "${VALIDATION_FILE}"
      # The validation programs below are the deterministic contracts the prompt used
      # to ask the agent to run by hand. Evaluating them here keeps ~5KB of dense
      # filter syntax out of the model-facing prompt, and means a run cannot report
      # that the invariants passed unless they were actually evaluated.
      AUDIT_FALLBACK='- Prefetched duplicate searches: the deterministic duplicate index did not load, so no prefetched search record is available for this run. Do not close this issue as a duplicate in this run.'
      STATUS_FALLBACK='- **PR-evidence and screening status:** the deterministic PR evidence contracts did not pass, so screening counts and candidate numbers are unavailable for this run. Confirmed-fix closure and PR linking were skipped; duplicate-closure decisions are unaffected.'
      fallback() {
        printf '%s\n' "$2" > "$1"
        echo "render: $3; wrote fallback line to $1"
      }
      render_audit() {
        if [ ! -s "${DUP_INDEX}" ]; then
          fallback "${AUDIT_FILE}" "${AUDIT_FALLBACK}" "duplicate index missing or empty"
          return
        fi
        if ! jq -e '. as $index | type == "object" and .loaded == true and .complete == true and .success == true and (.errors == []) and (.version == 1) and (.query_count | type == "number") and (.queries | type == "array") and (.candidate_count | type == "number") and (.candidates | type == "array") and (.open_candidate_count | type == "number") and (.must_compare | type == "array") and ((.must_compare - [.candidates[].number]) == []) and (.query_count == (.queries | length)) and (.candidate_count == (.candidates | length)) and (.open_candidate_count == ([.candidates[] | select(.state == "open")] | length)) and ([.candidates[].number] | unique | length) == .candidate_count and (all(.queries[]; (.query | type == "string") and (.numbers | type == "array"))) and (all(.candidates[]; (.number | type == "number") and (.title | type == "string") and (.state | type == "string") and (.created_at | type == "string") and (.url | type == "string") and (.body_excerpt | type == "string") and (.body_excerpt | length) <= 280 and (.matched_queries | type == "array") and (.matched_queries | length > 0) and (.lexical_relevance.score | type == "number") and (.lexical_relevance.signals | type == "object")))' "${DUP_INDEX}" > /dev/null 2>&1; then
          fallback "${AUDIT_FILE}" "${AUDIT_FALLBACK}" "duplicate index failed its contract"
          return
        fi
        if ! jq -r '
            def numlist($nums):
              if (($nums // []) | length) == 0 then "none"
              else (($nums // []) | map("#" + (. | tostring)) | join(", "))
              end;
            ["- Prefetched duplicate searches (from `issue-candidate-index.json`):"]
            + (
                .queries
                | map(
                    "  - `" + (.query // "") + "` → "
                    + (
                        if (((.numbers // []) | length) == 0) then "no results"
                        # Bicep: a busy module can return 100+ issues for its
                        # path query. Show the newest 15; the index keeps all.
                        elif (((.numbers // []) | length) > 15) then
                          ((.numbers | sort | reverse | .[0:15]) | map("`#" + (. | tostring) + "`") | join(", "))
                          + ", and \((.numbers | length) - 15) older (all listed in `issue-candidate-index.json`)"
                        else ((.numbers // []) | map("`#" + (. | tostring) + "`") | join(", "))
                        end
                      )
                  )
              )
            + ["- Candidates requiring explicit comparison: " + numlist(.must_compare)]
            | .[]
          ' "${DUP_INDEX}" > "${AUDIT_FILE}"; then
          fallback "${AUDIT_FILE}" "${AUDIT_FALLBACK}" "audit render failed"
          return
        fi
        if [ ! -s "${AUDIT_FILE}" ]; then
          fallback "${AUDIT_FILE}" "${AUDIT_FALLBACK}" "audit render produced no output"
          return
        fi
        echo "Audit block rendered: $(wc -l < "${AUDIT_FILE}") line(s) -> ${AUDIT_FILE}"
      }
      render_status() {
        if [ ! -s "${PR_STATUS}" ] || [ ! -s "${PR_INDEX}" ]; then
          fallback "${STATUS_LINE}" "${STATUS_FALLBACK}" "PR status or screening index missing or empty"
          return
        fi
        if ! jq -e '. as $status | type == "object" and .loaded == true and .complete == true and .success == true and (.errors == []) and (.candidate_count | type == "number") and (.open_inventory_count | type == "number") and (.merged_inventory_count | type == "number") and (.required_inspection_count | type == "number") and (.required_inspection_numbers | type == "array") and (.exact_required_inspection_count | type == "number") and (.exact_required_inspection_numbers | type == "array") and (.timeline_required_inspection_count | type == "number") and (.timeline_required_inspection_numbers | type == "array") and (.commit_required_inspection_count | type == "number") and (.commit_required_inspection_numbers | type == "array") and (.required_inspection_count == (.required_inspection_numbers | length)) and (.exact_required_inspection_count == (.exact_required_inspection_numbers | length)) and (.timeline_required_inspection_count == (.timeline_required_inspection_numbers | length)) and (.commit_required_inspection_count == (.commit_required_inspection_numbers | length)) and (.required_inspection_numbers == ((.exact_required_inspection_numbers + .timeline_required_inspection_numbers + .commit_required_inspection_numbers) | unique | sort)) and (.required_inspection_count <= .candidate_count) and (.open_inventory_count <= .candidate_count) and (.merged_inventory_count <= .candidate_count) and (.screening_index_path | type == "string") and (.index_version == 1)' "${PR_STATUS}" > /dev/null 2>&1; then
          fallback "${STATUS_LINE}" "${STATUS_FALLBACK}" "PR status failed its contract"
          return
        fi
        if ! jq -e '. as $index | type == "object" and .loaded == true and .complete == true and .success == true and (.errors == []) and (.version == 1) and (.candidate_count | type == "number") and (.open_inventory_count | type == "number") and (.required_inspection_count | type == "number") and (.required_inspection_numbers | type == "array") and (.required_inspection | type == "array") and (.open_inventory_screening | type == "array") and (.required_inspection_count == (.required_inspection | length)) and (.required_inspection_numbers == ([.required_inspection[].number] | unique | sort)) and (([.required_inspection[].number] + [.open_inventory_screening[].number]) | length == $index.candidate_count) and (([.required_inspection[].number] + [.open_inventory_screening[].number]) | unique | length == $index.candidate_count) and (([.required_inspection[], .open_inventory_screening[]] | map(select(.open_inventory)) | length) == $index.open_inventory_count) and (([.required_inspection[], .open_inventory_screening[]] | map(select(.merged_inventory)) | length) == $index.merged_inventory_count) and (all(.required_inspection[]; (.sources | any(. != "open_pr_inventory" and . != "merged_pr_inventory")))) and (all(.open_inventory_screening[]; (.sources | length > 0) and (.sources | all(. == "open_pr_inventory" or . == "merged_pr_inventory")) and (.open_inventory or .merged_inventory))) and (all(.required_inspection[], .open_inventory_screening[]; (.number | type == "number") and (.title | type == "string") and (.sources | type == "array") and (.url | type == "string") and (.state | type == "string") and (.draft | type == "boolean") and (.merged | type == "boolean") and (.body_excerpt | type == "string") and (.body_excerpt | length) <= 280 and (.file_names | type == "array") and (.file_names | length) <= 12 and (.file_names_truncated | type == "boolean") and (.open_inventory | type == "boolean") and (.merged_inventory | type == "boolean") and (.lexical_relevance.score | type == "number") and (.lexical_relevance.plausible | type == "boolean") and (.lexical_relevance.signals | type == "object")))' "${PR_INDEX}" > /dev/null 2>&1; then
          fallback "${STATUS_LINE}" "${STATUS_FALLBACK}" "PR screening index failed its contract"
          return
        fi
        if ! jq -e -n --slurpfile s "${PR_STATUS}" --slurpfile i "${PR_INDEX}" '
            ($s[0].candidate_count == $i[0].candidate_count)
            and ($s[0].open_inventory_count == $i[0].open_inventory_count)
            and ($s[0].merged_inventory_count == $i[0].merged_inventory_count)
            and ($s[0].required_inspection_count == $i[0].required_inspection_count)
            and ($s[0].required_inspection_numbers == $i[0].required_inspection_numbers)
          ' > /dev/null 2>&1; then
          fallback "${STATUS_LINE}" "${STATUS_FALLBACK}" "PR status and screening index disagree on counts"
          return
        fi
        if ! jq -r --slurpfile s "${PR_STATUS}" '
            def numlist($nums):
              if (($nums // []) | length) == 0 then "none"
              else (($nums // []) | sort | map("`#" + (. | tostring) + "`") | join(", "))
              end;
            ([.open_inventory_screening[]
              | select(.lexical_relevance.plausible == true)
              | .number] | unique | sort) as $plausible
            | "- **PR-evidence and screening status:** `candidate_count`: \(.candidate_count), "
              + "`open_inventory_count`: \(.open_inventory_count)"
              + (if ($s[0].module_path // null) != null
                 then " (of \($s[0].open_pr_total // 0) open PRs, scoped to `\($s[0].module_path)`)"
                 else "" end)
              + ", "
              + "`merged_inventory_count`: \(.merged_inventory_count), "
              + "`required_inspection_count`: \(.required_inspection_count). "
              + "Required inspection: \(numlist(.required_inspection_numbers)). "
              + "Lexically plausible (full inspection mandatory): \(numlist($plausible)). "
              + "Direct status/index parses succeeded and all count/inspection invariants passed."
          ' "${PR_INDEX}" > "${STATUS_LINE}"; then
          fallback "${STATUS_LINE}" "${STATUS_FALLBACK}" "status render failed"
          return
        fi
        if [ ! -s "${STATUS_LINE}" ]; then
          fallback "${STATUS_LINE}" "${STATUS_FALLBACK}" "status render produced no output"
          return
        fi
        echo "Screening status rendered -> ${STATUS_LINE}"
        cat "${STATUS_LINE}"
        printf '%s\n' '{"valid":true}' > "${VALIDATION_FILE}"
      }
      render_audit
      render_status
  - name: Fetch release status
    env:
      GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
      GH_AW_GITHUB_REPOSITORY: ${{ github.repository }}
      DEFAULT_BRANCH: ${{ github.event.repository.default_branch }}
    run: |
      set -euo pipefail
      AGENT_DIR=/tmp/gh-aw/agent
      OUT="${AGENT_DIR}/release-status.json"
      REPO="${GH_AW_GITHUB_REPOSITORY}"
      WORK_DIR=$(mktemp -d)
      trap 'rm -rf "${WORK_DIR}"' EXIT
      NUMBERS='[]'
      HAS_RELEASE=null
      LATEST_TAG=''
      LATEST_PUBLISHED_AT=''
      # Bound API work without treating an exhausted budget as negative evidence.
      REQUEST_LIMIT=200
      DEADLINE=$((SECONDS + 180))
      printf '0\n' > "${WORK_DIR}/request-count"
      api() {
        local count
        count=$(cat "${WORK_DIR}/request-count")
        if [ "${count}" -ge "${REQUEST_LIMIT}" ] || [ "${SECONDS}" -ge "${DEADLINE}" ]; then
          touch "${WORK_DIR}/budget-exhausted"
          return 1
        fi
        printf '%s\n' "$((count + 1))" > "${WORK_DIR}/request-count"
        timeout 20s gh api "$@"
      }
      write_unknown() {
        local reason="$1"
        if [ -f "${WORK_DIR}/budget-exhausted" ]; then reason=request_budget_exhausted; fi
        jq -n --arg reason "${reason}" --argjson loaded "${2:-false}" \
          --argjson numbers "${NUMBERS}" --argjson has_release "${HAS_RELEASE}" \
          --arg tag "${LATEST_TAG}" --arg published "${LATEST_PUBLISHED_AT}" '
          {
            version:1, loaded:$loaded, has_release:$has_release,
            latest_tag:(($tag | select(length > 0)) // null),
            latest_published_at:(($published | select(length > 0)) // null),
            reason:$reason,
            prs:[$numbers[] | {number:., status:"unknown", reason:$reason, release_tag:null}]
          }' > "${OUT}"
        echo "Release evidence: ${reason}"
      }
      # An interrupted lookup must leave unknown, never an empty negative list.
      write_unknown "lookup_incomplete"
      if ! NUMBERS=$(jq -ce '
        [.required_inspection[], .open_inventory_screening[]] | map(.number) | unique | sort
        | select(all(.[]; type == "number" and . > 0 and floor == .))
      ' "${AGENT_DIR}/pr-candidate-screening-index.json"); then
        NUMBERS='[]'
        write_unknown "candidate_index_unavailable"
        exit 0
      fi
      if ! jq -e '.valid == true' "${AGENT_DIR}/pr-evidence-validation.json" > /dev/null; then
        write_unknown "incomplete_pr_evidence"
        exit 0
      fi
      write_unknown "lookup_incomplete"
      if [ -z "${DEFAULT_BRANCH}" ]; then
        write_unknown "default_branch_unavailable"
        exit 0
      fi
      # Bicep: this repository has no GitHub Releases. Publishing runs on every
      # push to main that changes avm/**, and each published module version gets
      # its own tag: `<module_path>/<x.y.z>`. Release membership is therefore
      # checked against the resolved module's tags, never repository releases.
      MODULE_PATH=$(jq -r 'select(.resolved == true) | .module_path // empty' "${AGENT_DIR}/module-scope.json" 2>/dev/null || true)
      if ! printf '%s' "${MODULE_PATH}" | grep -Eq '^avm/(res|ptn|utl)/[a-z0-9-]+/[a-z0-9-]+$'; then
        write_unknown "module_unresolved"
        exit 0
      fi
      # Enumerate every published version of this module, newest version first.
      # The tag prefix also matches child-module tags (`<module_path>/<child>/x.y.z`),
      # so only exact `<module_path>/x.y.z` tags are kept.
      if ! api --paginate "repos/${REPO}/git/matching-refs/tags/${MODULE_PATH}/" > "${WORK_DIR}/release-pages.json" ||
         ! jq -se --arg prefix "refs/tags/${MODULE_PATH}/" '
           select(length > 0 and all(.[]; type == "array"))
           | add
           | map(.ref | select(type == "string" and startswith($prefix)) | ltrimstr($prefix))
           | map(select(test("^[0-9]+\\.[0-9]+\\.[0-9]+$")))
           | unique
           | sort_by(split(".") | map(tonumber)) | reverse
           | to_entries
           | map({id:(.key + 1), tag_name:(($prefix | ltrimstr("refs/tags/")) + .value)})
         ' "${WORK_DIR}/release-pages.json" > "${WORK_DIR}/releases.json"; then
        write_unknown "release_list_unavailable"
        exit 0
      fi
      if [ "$(jq length "${WORK_DIR}/releases.json")" -eq 0 ]; then
        HAS_RELEASE=false
        write_unknown "no_published_release" true
        exit 0
      fi
      HAS_RELEASE=true
      LATEST_TAG=$(jq -r '.[0].tag_name' "${WORK_DIR}/releases.json")
      # Tags carry no publication time; the field stays null.
      LATEST_PUBLISHED_AT=''
      write_unknown "lookup_incomplete"
      resolve_commit() {
        local encoded
        encoded=$(jq -rn --arg ref "$1" '$ref | @uri')
        api "repos/${REPO}/commits/${encoded}" > "$2" &&
          jq -er '.sha | select(type == "string" and test("^[0-9a-f]{40}$"))' "$2"
      }
      if ! DEFAULT_SHA=$(resolve_commit "refs/heads/${DEFAULT_BRANCH}" "${WORK_DIR}/default.json"); then
        write_unknown "default_branch_unavailable"
        exit 0
      fi
      compare_commits() {
        # Only the ancestry summary is consumed. GitHub can truncate .commits at 250 entries; neither that array nor commit-message #references is proof.
        api "repos/${REPO}/compare/$1...$2?per_page=1" > "${WORK_DIR}/comparison.json" &&
          jq -er --arg base "$1" --arg head "$2" '
            select(.base_commit.sha == $base)
            | select(.merge_base_commit.sha | type == "string" and test("^[0-9a-f]{40}$"))
            | select(.ahead_by | type == "number" and . >= 0 and floor == .)
            | select(.behind_by | type == "number" and . >= 0 and floor == .)
            | select(
                (.status == "identical" and $base == $head and .merge_base_commit.sha == $base and .ahead_by == 0 and .behind_by == 0)
                or (.status == "ahead" and $base != $head and .merge_base_commit.sha == $base and .ahead_by > 0 and .behind_by == 0)
                or (.status == "behind" and $base != $head and .merge_base_commit.sha == $head and .ahead_by == 0 and .behind_by > 0)
                or (.status == "diverged" and $base != $head and .merge_base_commit.sha != $base and .merge_base_commit.sha != $head and .ahead_by > 0 and .behind_by > 0))
            | .status
          ' "${WORK_DIR}/comparison.json"
      }
      RESULTS="${WORK_DIR}/results.jsonl"
      : > "${RESULTS}"
      write_pr() {
        local reason="$2"
        if [ "$1" = unknown ] && [ -f "${WORK_DIR}/budget-exhausted" ]; then reason=request_budget_exhausted; fi
        jq -cn --argjson number "${NUMBER}" --arg status "$1" --arg reason "${reason}" --arg tag "${3:-}" \
          '{number:$number, status:$status, reason:$reason, release_tag:(($tag | select(length > 0)) // null)}' >> "${RESULTS}"
      }
      jq -r '.[] | [.id, .tag_name] | @tsv' "${WORK_DIR}/releases.json" > "${WORK_DIR}/release-refs.tsv"
      for NUMBER in $(jq -r '.[]' <<< "${NUMBERS}"); do
        if [ -f "${WORK_DIR}/budget-exhausted" ]; then
          write_pr unknown request_budget_exhausted
          continue
        fi
        PR="${WORK_DIR}/pr.json"
        if ! api "repos/${REPO}/pulls/${NUMBER}" > "${PR}" ||
           ! jq -e --argjson number "${NUMBER}" '
             .number == $number and (.merged | type == "boolean") and (.draft | type == "boolean")
           ' "${PR}" > /dev/null; then
          write_pr unknown pr_metadata_unavailable
          continue
        fi
        # Before merging, merge_commit_sha is a test merge, not a shipped commit.
        if ! jq -e '.merged == true and .draft == false' "${PR}" > /dev/null; then
          write_pr unknown pr_not_merged
          continue
        fi
        if ! jq -e --arg repo "${REPO}" --arg branch "${DEFAULT_BRANCH}" \
          '.base.repo.full_name == $repo and .base.ref == $branch' "${PR}" > /dev/null; then
          write_pr unknown pr_not_targeting_default_branch
          continue
        fi
        if ! MERGE_SHA=$(jq -er '.merge_commit_sha | select(type == "string" and test("^[0-9a-f]{40}$"))' "${PR}"); then
          write_pr unknown merge_commit_unavailable
          continue
        fi
        if ! DEFAULT_RELATION=$(compare_commits "${MERGE_SHA}" "${DEFAULT_SHA}") ||
           { [ "${DEFAULT_RELATION}" != ahead ] && [ "${DEFAULT_RELATION}" != identical ]; }; then
          write_pr unknown default_branch_membership_unverified
          continue
        fi
        STATUS=awaiting_release
        REASON=all_releases_precede_merge_commit
        RELEASE_TAG=''
        while IFS=$'\t' read -r RELEASE_ID TAG; do
          # Cache each tag's resolved commit once per run. These internal SHAs are removed on exit and never become agent-visible reference data.
          PIN="${WORK_DIR}/release-${RELEASE_ID}.sha"
          if [ ! -f "${PIN}" ]; then
            if ! resolve_commit "refs/tags/${TAG}" "${WORK_DIR}/tag.json" > "${PIN}"; then
              : > "${PIN}"
            fi
          fi
          RELEASE_SHA=$(cat "${PIN}")
          if [ -z "${RELEASE_SHA}" ]; then
            STATUS=unknown
            REASON=release_tag_unavailable
            if [ -f "${WORK_DIR}/budget-exhausted" ]; then break; fi
            continue
          fi
          if ! RELATION=$(compare_commits "${MERGE_SHA}" "${RELEASE_SHA}"); then
            STATUS=unknown
            REASON=release_comparison_unavailable
            if [ -f "${WORK_DIR}/budget-exhausted" ]; then break; fi
            continue
          fi
          case "${RELATION}" in
            ahead|identical)
              STATUS=released
              REASON=release_contains_merge_commit
              RELEASE_TAG="${TAG}"
              break
              ;;
            diverged)
              STATUS=unknown
              REASON=release_history_diverged
              ;;
          esac
        done < "${WORK_DIR}/release-refs.tsv"
        write_pr "${STATUS}" "${REASON}" "${RELEASE_TAG}"
      done
      jq -s --arg tag "${LATEST_TAG}" --arg published "${LATEST_PUBLISHED_AT}" '
        {version:1, loaded:true, has_release:true, latest_tag:$tag,
         latest_published_at:(($published | select(length > 0)) // null), reason:null, prs:.}
      ' "${RESULTS}" > "${OUT}"
tools:
  bash: true
  cache-memory: true
  github:
    min-integrity: none
    toolsets:
      - default
  web-fetch: {}
mcp-servers:
  microsoftdocs:
    url: "https://learn.microsoft.com/api/mcp"
    allowed: ["*"]
---

# Azure Verified Modules Bicep Module Issue Triage

You are an AI agent that performs initial triage on newly created or reopened issues in the **${{ github.repository }}** repository.

This repository is a monorepo that holds the Bicep code for every Azure Verified Modules (AVM) Bicep module. Each module is a directory: resource modules under `avm/res/`, pattern modules under `avm/ptn/`, and utility modules under `avm/utl/`. The issue, the labels, the published module versions, and the code to investigate are all in this repository. Most issues concern one module, so scope your reading and searching to that module first, then widen only where the evidence points.

> **Target issue for this run: #${{ github.event.inputs.issue_number || github.event.issue.number }}**
> Always use this number as `item_number` in issue safe output calls (`add-comment`, `add-labels`). Use it as `issue_number` for `close-issue` and `set-issue-type`. When updating a pull request, use its number as `pull_request_number`.

## Your Task

When a new issue is created or reopened, perform the following steps **in order**:

1. **Read the issue, its module scope, and its history** — Understand the title, body, labels, and timeline, and confirm which module the issue is about. Determine whether this workflow previously closed the issue and a person later reopened it; if so, permanently disable automated closure for this issue.
2. **Check for duplicates** — Search for existing open **and** closed issues in this repository that are similar or identical, starting with issues filed against the same module.
3. **Set the issue type and attach labels** — Choose the best matching GitHub issue type and attach appropriate labels that already exist on the repository.
4. **Discover related PRs and check for existing fixes** — Search broadly for linked and unlinked PRs, validate candidate PRs by reading their changes, link only clear fixes, and determine whether the issue is conclusively resolved in a published module version.
5. **Investigate and suggest a fix** — Where possible, look at the module's source code in this repository and suggest what the fix may be. If the issue is a question or a feature request rather than a bug, note that clearly.
6. **Post a triage summary comment** — Summarise what you did in a single comment on the issue. **Do not emit any safe outputs until all analysis steps are complete.**

---

## Step 1: Read the Issue

Read the full issue title and body for issue **#${{ github.event.inputs.issue_number || github.event.issue.number }}** (also available in `/tmp/gh-aw/agent/issue-number.txt`). Note:

- Key terms, error messages, file paths, resource names, parameter names, output names, user-defined type names, or module references.
- Whether the issue mentions a deployment error, a what-if result, a Bicep build or linter error, an ARM API version, a test scenario, a parameter, or a specific Azure resource.
- Any `.bicep`, `.bicepparam`, `main.json`, `br/public:avm/...` reference, Azure CLI or PowerShell deployment command, or correlation ID that indicates the deployment path.
- The template's **Module Version** field. Compare it with the latest published version in `module-scope.json` (below); a report against an old version may already be fixed.
- If the issue lacks a minimal reproduction (parameter snippet, module version, exact error or correlation ID), prefer asking the author for it over guessing a root cause.
- Read `/tmp/gh-aw/agent/issue-state-history.json` and earlier comments from this workflow. The history file records close/reopen event timestamps and actor identities.

### Module Scope (read this before Step 2)

A pre-agent step resolved which module the issue is about and wrote `/tmp/gh-aw/agent/module-scope.json`. It also rendered a one-line summary to `/tmp/gh-aw/agent/triage-module-scope.md`.

```bash
jq '{resolved,reason,source,module_path,child_module_path,template_module_name,other_modules_mentioned,version_file,reported_version,published,owners}' /tmp/gh-aw/agent/module-scope.json
jq '{child_modules,e2e_scenarios,avm_common_types_versions,consumers:{count:.consumers.count,truncated:.consumers.truncated}}' /tmp/gh-aw/agent/module-scope.json
```

- `source` says where the module came from: `template_module_name` (the issue form's **Module Name** dropdown), `title_path`, or `body_path`.
- `child_module_path` is set when the issue names a child module, such as `avm/res/key-vault/vault/secret`. The issue form asks reporters to file child-module issues under the parent module, so `module_path` is always the top-level module.
- `published.latest_version` is the newest published version of `module_path`, from its `<module_path>/<x.y.z>` tags. `version_file` is the `version.json` major.minor on the default branch.
- `consumers` lists other modules that pin a published version of this module with `br/public:<module_path>:<x.y.z>`. A fix here reaches those modules only when they bump that pin.
- When `resolved` is `false`, the duplicate, PR, and release evidence fell back to repository-wide searches. Identify the area yourself from the issue: CI, utilities, and repository tooling live under `.github/` and `utilities/`.

**Wrong module selected.** The **Module Name** dropdown is chosen by the reporter, and it is sometimes wrong. Owner routing assigns the issue to the owners of whatever the dropdown names. If the description, error, or code clearly concerns a different module (see `other_modules_mentioned`), investigate the module the content is about. Then state the mismatch in the triage comment so a maintainer can re-route it. You cannot edit the issue body, so do not claim to have changed the module.

### Human Reopen Override

If the state history and earlier workflow comments show that this agentic triage workflow previously closed the issue, and a person subsequently reopened it, treat that reopen as an explicit request for human review. Confirm the workflow closure by correlating a prior triage comment that says the workflow is closing the issue with the subsequent close event by the workflow actor; do not attribute another automation's closure to this workflow.

- Set a **human-reopened-after-agent-closure** flag for the rest of the run.
- Never call `close-issue` for this issue again, with any `state_reason`. This veto applies to both duplicate and completed closures and to manual reruns because the reopen remains in the issue timeline.
- Continue the full analysis. You may add labels, refresh the triage comment, and append `Fixes #<issue-number>` to a confirmed-fix PR when appropriate.
- In the triage comment, state that automated closure was skipped because the issue was reopened after an earlier agent closure and should remain open for a human maintainer.

Do not activate this override merely because the issue is currently in the `reopened` event. Confirm from the ordered history that this workflow performed the earlier closure and that a later reopen event has an actor with `type: User`, not a bot or workflow. A reopen after a human closure does not by itself create this automated-closure veto.

If the history file is missing, unreadable, or has `loaded: false`, do not perform any automated closure in this run because you cannot safely rule out a prior human reopen. Continue the analysis and state in the triage comment that closure was skipped because issue state history could not be verified.

### Issue Already Closed

Read `/tmp/gh-aw/agent/issue-state.json` before deciding anything. It records the issue's state when this run started: `state`, `state_reason`, `closed_at`, and `closed_by`.

If `state` is `closed`, the issue was closed before you started, usually by a merged fix PR or a maintainer. A manual rerun can also target a closed issue.

- **Never emit `close-issue`.** The issue is already closed, so there is nothing to close.
- Complete the full analysis anyway. Set the issue type, add labels, and post the triage comment as usual.
- In the comment, report the existing closure as a fact, not as your action. For example: "**Closure:** Already closed by `@login` on 2026-12-04 as completed; no closure action taken." Do not @mention the login.
- If your evidence disagrees with the closure, say so. Examples are an unreleased fix, or a fix that does not cover the reported behavior. Leave reopening to a human.

If `loaded` is `false`, treat the state as unknown and do not emit `close-issue` in this run.

### Prior Triage Comments Are Not Evidence

Earlier triage comments on this issue — including ones you wrote in previous runs — record what was true **when they were written**, not what is true now. A fix may have merged since.

- Use them only for state history (above) and to avoid repeating identical advice verbatim.
- **Never restate a factual claim from an earlier comment about repository contents** — which files, tests, examples, variables, or fixes exist — without re-verifying it against the current default branch **in this run**. A claim that something is missing is the one most likely to have gone stale.
- **Never cite agreement between previous runs as support.** Repeated output is one observation, not several; a stale claim repeats perfectly. Phrases like "previous runs reached the same conclusion" are not evidence and must not appear in your comment.
- If you cannot re-verify an inherited claim this run, drop it rather than repeat it.

---

## Step 2: Check for Duplicates

### Deterministic Duplicate Candidate Contract (read this first)

A pre-agent step has already issued a fixed set of issue searches, validated the result against a strict schema and count contract, and written `/tmp/gh-aw/agent/issue-candidate-index.json`. Read it **before** searching yourself:

```bash
jq '{query_count,candidate_count,open_candidate_count,must_compare,queries:[.queries[] | {query,total_count,matched:(.numbers | length)}]}' /tmp/gh-aw/agent/issue-candidate-index.json
jq '.candidates[] | {number,title,state,created_at,url,body_excerpt,matched_queries,same_module,lexical_relevance}' /tmp/gh-aw/agent/issue-candidate-index.json
```

You do not have to validate the file. If its contract failed, the rendered audit block at `/tmp/gh-aw/agent/triage-audit-block.md` says so in place of the query list, and that is your signal that the deterministic duplicate search is unavailable: say so in your triage comment, run your own searches, and **do not close this issue as a duplicate in this run**.

The queries are derived from the issue title by a fixed tokenizer, not by the model: it takes the four most distinctive title terms, issues every pair of them, and adds remedy-worded variants of the strongest term (`allow`, `support`, `custom`) so a feature-request framing of the same gap is reachable. This is a **floor, not a ceiling** — it cannot know the issue's error text, and it cannot paraphrase.

When the module scope resolved, one more query lists every issue that names the module path, such as `"avm/res/key-vault/vault"`. Those candidates carry `same_module: true` and a fixed score boost. That query catches same-module duplicates that share no title words, which the pair queries miss. Template boilerplate is stripped before scoring, and `body_excerpt` holds the reporter's **Description** text rather than the form's checkbox and dropdowns.

**Screen every entry in `.candidates`** and open the promising ones. `lexical_relevance.score` orders your reading; it does not decide anything and does not prove a shared root cause.

**`.must_compare` is mandatory reading.** It holds the highest-scoring candidates, and every issue in it **must be opened and read this run** — not skimmed from its title or `body_excerpt`, which are truncated and routinely hide the sentence that decides the match. Account for **every** number in `.must_compare` in your Duplicate check bullet with a short verdict each: duplicate, possible duplicate, related, or not related, with a few words of reason. A number you never mention reads as a candidate you never opened.

This obligation is about **reading, not deciding**. A high score never justifies a closure on its own, and a candidate you were required to open is very often correctly dismissed — say so explicitly instead of omitting it. Conversely, a duplicate may be an issue that is _not_ in `.must_compare`: the list is the mandatory floor, never the full set of things worth comparing.

### Additional Searching

The prefetched queries are mechanical. Add your own, using `search_issues` — `search_repositories` searches for repositories, not issues, and cannot answer this question. Anything you turn up this way is reported as a **finding** — the issue number and why it matches — never as a description of the query that found it; see _The search record is rendered for you_ below.

Search **${{ github.repository }}** for existing issues (both open and closed) that report the **same underlying problem**, even if they are worded differently. Reworded or paraphrased reports are still duplicates — do not rely on title or keyword overlap alone.

**How to build queries.** GitHub ANDs every term, so each extra word can only shrink the result set. Keep each query to **two or three broad terms** and run **several separate queries** rather than one precise query. Prefer the words that would appear in _any_ report of this problem — the affected input, resource, or behaviour — and leave out qualifiers, verbs, and framing words. For example, prefer `whitespace name` over `trim leading whitespace vnet name`.

Cover what the prefetch structurally cannot:

- A distinctive substring of any **error message**, on its own.
- The affected resource type, parameter, output, user-defined type, or module name (e.g. `enableTelemetry`, `privateEndpoints`, `roleAssignments`, `avm-common-types`).
- **The vocabulary of the fix**, as its own query — never appended to a symptom query. The same gap is routinely filed twice: once as a bug describing the _symptom_ ("the module overwrites my lock notes on every deployment") and once as a feature request describing the _remedy_ ("allow setting custom lock notes"). These share almost no wording, so only a separate remedy-worded search will find the pair. A bug-vs-feature framing difference is irrelevant to whether two issues are the same underlying problem.

Then **open the most promising candidate issues and compare them semantically** — decide whether they describe the same root cause, not just whether the text matches. Include very recently opened issues, since a duplicate may have been filed only minutes earlier.

**Same symptom, different module.** Many modules share parameter shapes (`privateEndpoints`, `diagnosticSettings`, `roleAssignments`, `lock`). The same symptom in two different modules is usually two separate defects in two separate `main.bicep` files, so treat it as **related**, not a duplicate. It is a duplicate only when both issues trace to the same code. Examples are a child module embedded in the same parent, or a shared type in `avm/utl/types/avm-common-types`. An issue filed against a pattern module can also duplicate one filed against the resource module it consumes, but only when the pattern's pinned version (see `consumers`) contains the same defect.

**Choosing the canonical issue.** Collect every match you judge to be the same underlying problem, then list them as `#<number>` with state and creation date, sorted by number ascending. The canonical issue is the **lowest-numbered one that is still open**. Note that this is computed over the matches _you judged to be duplicates_, never over the raw prefetched candidate list — a search hit is not a duplicate. Only if every match is closed do you fall back to the lowest-numbered closed one. Do not link the match you happened to find first, and do not link a newer issue while an older open one tracks the same problem.

### Duplicate Handling Rules

Finding a candidate above does **not** by itself mean you close. Closing is a separate, deliberate decision with a **high bar**. Sort each candidate you found into one of these tiers:

- **Confirmed duplicate (close):** Close as a duplicate **only** when you are **highly confident** the two issues are the **same underlying problem / root cause** and the Human Reopen Override is not active — the wording or framing may differ, but the actual defect, request, or question is the same and re-reporting it adds no new information. First post your triage comment (see Step 6 — Duplicate Closure Flow) explaining the match, then use the `close-issue` safe output. This closes the issue with the `duplicate` state reason and links it to the canonical issue. This decision is governed only by these duplicate rules: it does not depend on, and is never weakened by, the Step 4 PR-evidence prefetch or the state of any related fix PR — close as a duplicate even if a topically related PR is still open, draft, or unmerged, or if that PR's own evidence load was incomplete.
- **Possible duplicate (do NOT close, but link):** You found a strong candidate that looks like the same problem, but you are **not** highly confident — e.g. it overlaps heavily yet also raises a distinct question, adds new context, or you cannot fully confirm the same root cause. **Leave the issue open.** In your triage comment, explicitly flag it as `Possible duplicate of #N` with a link so triagers can make the final call. Do **not** apply the "Type: Duplicate" label in this tier (that label is only for issues you actually close).
- **Related / similar (do NOT close):** Touches a related area but is a **different** root cause, request, or question. Mention it as a related issue in your triage comment. Leave the issue open.
- **No duplicates found:** Note this in your triage comment.

**Bias toward leaving open.** Wrongly closing a valid issue is much worse than leaving a duplicate open. Whenever you are not **highly confident** it is the same root cause, do not close — downgrade to _Possible duplicate_ and link it instead. Never close based on surface or topic similarity alone.

**The search record is rendered for you; do not write it yourself.** A step that ran before you rendered the duplicate-search audit trail to `/tmp/gh-aw/agent/triage-audit-block.md`. In the collapsed **"What this triage looked at"** accordion at the bottom of your Step 6 comment:

1. Read that file (`cat /tmp/gh-aw/agent/triage-audit-block.md`) and paste its contents **verbatim** as the opening lines of the accordion. Do not reformat it, re-order it, collapse its lines together, shorten an issue list, or re-derive any part of it from `issue-candidate-index.json`. It is already correct; any difference between that file and your comment is a defect, and issue numbers in particular must appear exactly as rendered.
2. Below the pasted block, list the other sources you actually opened (issues, source files, releases), identified by issue number or file path.

**Never describe your own searching, anywhere in the comment.** Do not name a query you ran, and do not state that you ran, re-ran, repeated, or supplemented any search — not in the accordion, and not in the visible bullets. The pasted block is the entire published search record, because it is the only part backed by a file a maintainer can check. If your own searching surfaced a candidate the prefetch missed, report it as a finding in the visible bullets — the issue number and why it matches — never as a description of the search that found it. Report what you found, not what you did.

If the index failed to load and you were also unable to run any search, say exactly that in the visible comment ("No duplicate search was performed") rather than reporting that none were found; those are different statements and only one of them is true.

---

## Step 3: Set the Issue Type and Attach Labels

The repository label definitions are available at `/tmp/gh-aw/agent/repo-labels.json`. **Read this file before emitting any label, and copy each `name` value verbatim** — see Critical Label Rules below. If this file is missing or unreadable, skip label application and note in your triage comment that "Labels could not be applied due to a data loading error."

### Set the GitHub Issue Type

Classify every issue as exactly one of these GitHub issue types and use the `set-issue-type` safe output to apply it:

- **Bug** — Unexpected or incorrect behavior, regressions, errors, failed deployments, or behavior that does not match the documented contract.
- **Feature** — Feature requests for new user-facing capabilities, resources, variables, outputs, integrations, or enhancements to existing behavior.
- **Task** — Concrete maintenance, documentation, testing, CI, refactoring, investigation, or other actionable work that is neither a defect nor a feature request. **This is also where usage questions, feedback, and clarification requests go** — there is no `Question` issue type.

**These three are the only values `set-issue-type` accepts.** Emitting anything else — `Question`, `Documentation`, `Security`, `Enhancement` — is rejected with _"Issue type X is not in the allowed list"_ and the run fails with no type applied.

The repository's **labels** are a richer taxonomy than the issue types, and they do not map one-to-one. A repo carries `Type: Question/Feedback :raising_hand:`, `Type: Documentation :page_facing_up:`, `Type: Security Bug :lock:` and more, but none of those is an issue type. Label such an issue with whichever `Type: …` label fits **and** give it the closest of the three issue types:

| The issue is                 | Label                     | Issue type |
| ---------------------------- | ------------------------- | ---------- |
| a usage question or feedback | `Type: Question/Feedback` | **Task**   |
| a documentation gap          | `Type: Documentation`     | **Task**   |
| a security defect            | `Type: Security Bug`      | **Bug**    |
| a CI or workflow problem     | `Type: CI`                | **Task**   |

Choose the single best fit from the issue's primary intent. Do not create or use any other issue type.

**Always emit `set-issue-type` with your chosen type.** There is no "already correct, skip it" case to judge: applying the type an issue already has is a harmless no-op, and re-applying it costs nothing. Emitting unconditionally is what makes this reliable. **This holds when `issue-type.txt` already matches your choice, and when the issue is already closed.** A trial run skipped the call because the type already read `Bug`, then reported "Set to `Bug`" in its comment. That comment described an action the run never took.

Do not decide this from the `Type: …` **labels** or from the **`### Issue Type?`** field in the issue body. Neither is the native issue type — the labels are a separate system, and the body field is free text the reporter chose. An issue can carry `Type: Bug :bug:` and a body saying `Bug` while its native type is unset, which is the normal state of any issue triaged before issue types existed.

`/tmp/gh-aw/agent/issue-type.txt` holds the issue's current native type — one line, either `Bug`, `Feature`, `Task`, `NONE`, or `UNKNOWN`. It exists because your issue-reading tool does not return the type at all. It is context, not a gate: read it only if you intend to mention the previous value, and if you do, quote it exactly as the file reads. Never describe a type as already set unless that file literally says so.

Issue types are independent of labels, so continue with label analysis after setting the type.

Analyse the issue content and attach the most appropriate labels from the repository's existing label set. Apply **all** labels that are relevant.

### Suggested label mapping

Use the issue content to determine the most appropriate labels, but only apply labels that exist in the repository's label set.

The `name` values below are illustrative. Match on the _concept_, then emit the label name exactly as it appears in `repo-labels.json`.

| Clue in issue                                                                                                    | Concept to match in the repo label set |
| ---------------------------------------------------------------------------------------------------------------- | -------------------------------------- |
| Unexpected behavior, failed deployment, what-if drift, Bicep build or linter error, broken module output         | the "Type: Bug" label                  |
| Request for a new capability, new parameter, new child resource, newer API version, or enhancement to the module | the "Type: Feature Request" label      |
| Usage question, "how do I...", configuration clarification, or expected behavior question                        | the "Type: Question/Feedback" label    |
| Missing docs, unclear usage examples, or incorrect README content                                                | the "Type: Documentation" label        |
| The issue is a duplicate of an existing open issue                                                               | the "Type: Duplicate" label            |
| The issue is about CI, workflows, test automation, or `utilities/` rather than module behavior                   | the "Type: CI" label                   |
| The issue needs a reproduction, module version, or error details from the reporter before triage can proceed     | the "Needs: Author Feedback" label     |
| The behavior comes from the Azure resource provider, ARM, or Bicep itself, so no module change can fix it        | the "Needs: External Changes" label    |

### Labels you may add

The `add-labels` handler accepts only these 12 labels and rejects anything else:

- `Type: Bug :bug:`, `Type: Feature Request :heavy_plus_sign:`, `Type: Security Bug :lock:`, `Type: Question/Feedback :raising_hand:`, `Type: Documentation :page_facing_up:`, `Type: Duplicate :palms_up_together:`, `Type: CI :rocket:`
- `Needs: Author Feedback :ear:`, `Needs: External Changes :hammer_and_pick:`
- `Status: In PR :point_right:`, `Status: Awaiting Release To Be Cut :scissors:`, `Status: Fixed :white_check_mark:`

Never request any other label. If you think one applies, such as `Needs: Module Owner`, say so in the comment for a maintainer instead.

### Labels other automation already manages

Several labels in this repository are set by other automation. Do not add them, and never remove them:

- `Needs: Triage :mag:` and `Type: AVM :a: :v: :m:` — the issue forms and the repository policy service add both when an issue opens. A maintainer removes `Needs: Triage` after responding.
- `Type: Bug :bug:`, `Type: Feature Request :heavy_plus_sign:`, and `Type: Security Bug :lock:` — the policy service adds one from the form's **Issue Type?** answer. If the content clearly fits a different `Type:` label, add that label, keep the reporter's, and say so in one line.
- `Class: … :package:` — owner routing in `Azure/azure-verified-modules-tools` adds the class label, assigns the module owners, and posts the owner mention on a roughly 15-minute schedule. It may not have run yet when you start. Never add `Class:` labels, assign anyone, or @mention module owners.
- `Language: Bicep :muscle:` — every issue here is Bicep, so the label adds no information.
- `Needs: Module Owner :mega:`, `Status: Module Orphaned :yellow_circle:`, and `Status: Help Wanted :sos:` — module ownership decisions belong to the AVM core team.

### Security bugs

If the form says **Security Bug**, or the content describes a vulnerability, keep the public comment minimal. Do not restate exploit details, reproduction steps, or affected configurations. Point the reporter to the repository's `SECURITY.md` for private disclosure, and leave investigation to maintainers.

### Release-state labels

AVM tracks where a fix has got to with three labels. Apply the one that matches the evidence, and only that one:

| State you established                                                                  | Label to match                                                                |
| -------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| A fix for this issue exists in an **open, unmerged** PR                                | the "Status: In PR" label                                                     |
| A confirmed fix has a computed per-PR status of `awaiting_release`                     | the "Status: Awaiting Release To Be Cut" label                                |
| A confirmed fix has a computed per-PR status of `released` and no closure veto applies | the "Status: Fixed" label, alongside closing the issue                        |
| Release membership is `unknown`, missing, failed, or incomplete                        | Neither release-state label; leave the issue open and explain the uncertainty |

AVM defines "Status: Awaiting Release To Be Cut" as _"This is fixed in the main branch but not in the latest release, will be fixed with next release cut"_. It is the state that keeps an issue open and visible to whoever cuts the next release, which is why an unreleased fix is labelled rather than closed.

In this repository, every push to `main` that changes `avm/**` runs the release workflow. That workflow publishes each module with a pending release and tags it `<module_path>/<x.y.z>`. A merged fix is therefore usually published within minutes. `awaiting_release` most often means the merge did not produce a new module version, or its release run failed.

### Critical Label Rules

- **`repo-labels.json` is the only authoritative source of label names. Copy the `name` field byte-for-byte.** Label names in this repository embed literal emoji shortcodes such as `:heavy_plus_sign:`. Never render a shortcode into a Unicode emoji, never re-order or re-space a name, and never reconstruct a name from memory or from the table above. `Type: Feature Request ➕` is _not_ the same label as `Type: Feature Request :heavy_plus_sign:` and will be rejected.
- **`add-labels` is atomic: if any one name in the batch does not exist, the entire batch is discarded** and the issue receives no labels at all. Verify every name against `repo-labels.json` before emitting.
- **`add-labels` requires at least one label. Never emit it with an empty list** — `{"type": "add_labels", "labels": []}` is rejected with "No labels provided" and fails the run. When the issue already carries every label it needs, the correct action is to not call `add-labels` at all and to say so in one line in the triage comment. This is the opposite of `set-issue-type`, which you emit on every run: re-applying a type is a harmless no-op, whereas an empty label batch is an error.
- Never remove labels that already exist on the issue.
- Never request a label the issue already carries. Re-adding it changes nothing, and the call then contradicts a comment that says no labels were added.
- **In your triage comment, only list and justify the labels you are _adding_ in this run. Do not mention, list, or re-justify labels that were already present on the issue** — the maintainer can already see those, so repeating them is noise.
- Only add labels that already exist in the repository's label set.
- Do not invent new labels.
- Use the `add-labels` safe output to attach labels to the issue. Listing label names in the comment body does NOT apply them.
- If the issue is being closed as a duplicate, apply the "Type: Duplicate" label only if it exists in the repository's label set.

---

## Step 4: Discover Related PRs and Check for Existing Fixes

Before investigating a new fix, determine whether a PR or release already addresses the issue. Do not assume that the absence of a GitHub development link means no PR exists: contributors often omit closing keywords.

### Deterministic PR Candidate Contracts (read this first)

A pre-agent step has already fetched PR candidate evidence, validated it against strict schema, count, and cross-file contracts, and written two files:

- `/tmp/gh-aw/agent/pr-candidate-status.json` — the small status and count contract.
- `/tmp/gh-aw/agent/pr-candidate-screening-index.json` — the compact inventory-screening index.

**Read them before doing anything else in Step 4** (additional candidate-specific `jq` selectors are allowed):

```bash
jq '{loaded,complete,success,errors,candidate_count,open_inventory_count,merged_inventory_count,required_inspection_count,required_inspection_numbers,exact_required_inspection_count,exact_required_inspection_numbers,timeline_required_inspection_count,timeline_required_inspection_numbers,commit_required_inspection_count,commit_required_inspection_numbers,screening_index_path,index_version}' /tmp/gh-aw/agent/pr-candidate-status.json
jq '{candidate_count,open_inventory_count,merged_inventory_count,required_inspection_count,required_inspection_numbers,inventory_only_count:(.open_inventory_screening | length),plausible_numbers:[(.required_inspection + .open_inventory_screening)[] | select((.open_inventory or .merged_inventory) and .lexical_relevance.plausible) | .number]}' /tmp/gh-aw/agent/pr-candidate-screening-index.json
jq '.required_inspection[] | {number,title,sources,url,state,draft,merged,body_excerpt,file_names,touches_module,open_inventory,merged_inventory,lexical_relevance}' /tmp/gh-aw/agent/pr-candidate-screening-index.json
jq '.open_inventory_screening[] | {number,title,sources,url,state,draft,merged,body_excerpt,file_names,touches_module,open_inventory,merged_inventory,lexical_relevance}' /tmp/gh-aw/agent/pr-candidate-screening-index.json
```

You do not have to validate these files or reconcile their counts — schema, count, and status-versus-index agreement were all checked before you started. If any of it failed, the rendered line at `/tmp/gh-aw/agent/triage-screening-status.md` says so in place of the counts, and that is your signal to apply the evidence veto described below. Never parse a copied terminal/UI capture or a displayed/truncated rendering. **Visible output ending early is not evidence of truncation or failure.** Report a parser or API error only when a direct-path `jq` parse actually fails or the rendered status line says the contracts did not pass.

The file is produced by fixed `gh api`/GraphQL calls (not the model), so it deterministically covers, across **all PR states with no date limit**:

- Timeline cross-references on the issue, **including non-closing mentions** (`source: timeline_cross_reference`).
- Exact `#<issue-number>` and repository-qualified (`owner/repo#<issue-number>`) matches in PR titles (`issue_number_search_title`), bodies (`issue_number_search_body`), and PR/issue comments (`issue_number_search_comment`). The title, body, and commit scan stops at PRs last updated before this issue was created; an older PR cannot reference a newer issue number.
- Commits whose message contains `#<issue-number>` or a qualified ref, mapped back to their associated PR — tagged `commit_body_refs` when the commit message uses a `Refs #<issue-number>` / `Fixes #<issue-number>` / `Closes #<issue-number>` / `Resolves #<issue-number>` style line, or `commit_message_reference` for any other mention. This is the only reliable way to catch a reference that lives in a commit body of an **open, unmerged** PR rather than in the PR's own title/body — those commits are not on the default branch and GitHub's commit search does not fully index commit bodies, so this cannot be found by ad-hoc searching alone.
- An inventory of the **currently open PRs that can affect this module** (`open_pr_inventory`): every open PR that changes a file under `module_path`, names `module_path` in its title or body, or changes more than 100 files. When the module scope did not resolve, every open PR is inventoried. The screening index bounds each body excerpt to 280 characters and each filename list to 12 entries, listing this module's files first, with an explicit truncation flag and a `touches_module` flag.
- An inventory of **up to 25 merged PRs that changed `module_path` on the default branch in the last 180 days** (`merged_pr_inventory`), bounded the same way. When the module scope did not resolve, this falls back to the 25 most recently merged PRs. This is what lets you recognise that an issue was already fixed on the default branch when nothing in the issue references the fixing PR. A merged PR only enters `required_inspection` when the issue references it; otherwise it is inventory you must still screen.

Every candidate appears exactly once in the screening index: candidates carrying any exact, timeline, or commit source are in `required_inspection`; inventory-only candidates are in `open_inventory_screening`. An open required candidate has `open_inventory: true` (and a merged one `merged_inventory: true`), so it counts toward both required inspection and inventory screening without being duplicated between arrays.

The index also supplies deterministic lexical discovery signals. It normalizes nontrivial issue/PR title, body, and filename identifiers, removes common/template words, singularizes simple plurals, and scores bounded overlaps with fixed weights. `lexical_relevance.plausible: true` makes full inspection mandatory, but neither that boolean nor its score proves relevance, a fix, or a shared root cause.

Complete **both phases**, never skipping or sampling:

1. **Required-inspection phase:** Fully inspect every PR in `required_inspection`, including its real diff, complete changed-file list, commits, tests/checks, status, base branch, and review discussion. Exact references, timeline links, and commit mentions are candidates, never proof.
2. **Inventory screening phase:** Screen every inventory candidate, open and merged. Required candidates with `open_inventory: true` or `merged_inventory: true` are screened by their mandatory full inspection; screen every entry in `open_inventory_screening` from its compact title/body/file signals. Fully inspect the real PR/diff for every entry marked lexically plausible and every additional candidate that your judgment finds plausible. Record inventory-only entries found irrelevant as screened without loading full diffs. When the reported behavior does not reproduce against current default-branch source, treat `merged_pr_inventory` as the primary place to look for the change that fixed it, and name that PR rather than concluding only that it was "possibly fixed earlier".

Track `open_inventory_count` and `merged_inventory_count` from status, the plausible candidate numbers, and the fully inspected candidate numbers. Your screened total must equal `open_inventory_count` plus `merged_inventory_count`; every `required_inspection_number` and every plausible number must be fully inspected. Use these figures to drive your own inspection work — you do not retype them into the comment, because Step 6 publishes the pre-rendered `/tmp/gh-aw/agent/triage-screening-status.md` line instead. Classify all fully inspected candidates using the **Fix Confidence Tiers** below and report related/partial PRs even when they have no development link. A candidate marked lexically plausible always appears in your write-up, either as a confirmed fix or under **Related or partial PRs** — never silently dropped because you judged it irrelevant.

If the rendered status line reports that the contracts did not pass, or if a required or plausible candidate ends up not fully inspected, see **Incomplete or Failed Evidence Load or Screening** below.

### Candidate Discovery

The file above is a deterministic floor, not a ceiling — it does not replace judgment-driven searching. Run these complementary searches too, and treat every hit (from the file or from these searches) the same way: a lead requiring real inspection, never proof by itself. Do not rely on one title query or an arbitrary six-month window.

1. **Inspect existing links and timeline references** — Review PRs, commits, and releases already referenced by the issue or its comments, including the timeline entries already captured in the prefetched file.
2. **Search for the exact issue number without a date limit** — Confirm and extend the prefetched title/body/comment/commit-message matches with your own search, in case the deterministic pass hit a pagination or rate-limit ceiling (see `errors` in the file).
3. **Run several semantic PR searches** — Search open, closed, and merged PRs using:
   - Distinctive error-message fragments and symptoms.
   - Module path, resource type, parameter, output, user-defined type, and child module names.
   - Relevant file paths and Azure resource types.
   - Likely fix language combined with the affected component, such as `fix`, `resolve`, `correct`, `validation`, or `regression`.
4. **Search default-branch history** — Search commits after the issue was created, plus earlier commits when the report may concern a fix that existed before the issue was filed. Trace promising commits back to their PR when possible.
5. **Check releases** — Read the computed per-PR release evidence described below. Release notes can support what changed, but cannot substitute for verified release membership.

Open every promising candidate — from the prefetched file and from these searches — and inspect its title, body, changed files, diff, commits, tests, review discussion, merge target, and merge status. A shared keyword, file, module, or resource is only a lead; it is not proof that the PR fixes the issue.

### Fix Confidence Tiers

Classify each candidate before taking any write action:

- **Confirmed fix:** The issue and PR describe the same observed behavior and root cause; the diff changes the affected code path in a way that resolves that behavior; tests, release notes, review discussion, or equivalent evidence support that conclusion; and the issue does not contain evidence that the problem persists after the change. A merged PR must be merged into the repository's default branch to count as an existing fix.
- **Likely related fix:** The PR changes the right area and may address the issue, but the same root cause or complete resolution cannot be proven. Mention it for maintainer review, but do not modify the PR or close the issue.
- **Related only:** The PR concerns the same component but a different behavior or root cause. It may be listed as related, but do not modify the PR or close the issue.
- **No candidate found:** Continue to Step 5.

**False-positive protection:** Never link or close based only on title similarity, shared labels, a common file, broad component overlap, or an AI-generated claim in another comment. If the issue is broader than the PR, the fix requires multiple PRs, the issue reports a new variant, or evidence conflicts, downgrade the candidate and leave the issue open.

### Incomplete or Failed Evidence Load or Screening

The rendered status line at `/tmp/gh-aw/agent/triage-screening-status.md` is the authority on whether the deterministic evidence load succeeded. Do not infer failure or truncation from how much output a terminal or UI happens to display.

The load or screening is incomplete when that rendered line reports the contracts did not pass, or when your own screening work falls short: a required candidate was not fully inspected, or a plausible candidate was not fully inspected. In that case:

- **Continue the full read-only investigation.** Keep searching and reading issues, PRs, commits, and releases exactly as described above — an incomplete prefetch never excuses skipping analysis.
- **Conservatively block two specific write actions for this run:**
  1. Do not close the issue as `completed` under **Close an Issue That Is Already Fixed** below.
  2. Do not append `Fixes #<issue-number>` to any PR under **Link an Unlinked Fix PR** below.
- **Labels, the issue type, and the triage comment are unaffected** — continue to apply `add-labels`, `set-issue-type`, and post the Step 6 comment normally.
- **Explain the veto in the triage comment**: state that the deterministic evidence load or your screening was incomplete and that confirmed-fix closure and PR linking were skipped this run. Never claim that evidence was truncated merely because displayed output was shortened.

This veto applies only to the two write actions above. It does **not** apply to and must never weaken the **Duplicate Closure Flow** in Step 2: a duplicate closure (`close-issue` with the `duplicate` state reason) is decided solely by the duplicate-confidence rules in Step 2, is independent of this file, and remains fully allowed when the duplicate match is conclusive **even if this evidence load is missing, incomplete, or failed** — including when a separately discovered fix candidate is still open or unmerged. Missing or inconclusive fix-PR evidence must never downgrade or skip an otherwise-conclusive duplicate closure.

### Link an Unlinked Fix PR

If a PR is a **confirmed fix**, is clearly intended to resolve this issue, and its body does not already contain a closing keyword for the issue:

1. Use `update-pull-request` to append exactly this standalone line to that PR's body:

   ```
   Fixes #<issue-number>
   ```

2. Mention the PR-body update in the triage summary.

Do not add the marker to more than one PR per run. Do not add it when the PR only partially addresses the issue, when multiple PRs are jointly required, or when confidence is below the **confirmed fix** tier. An open confirmed-fix PR may be linked, but the issue must remain open until the PR is merged. Do not perform this action at all when the **Incomplete or Failed Evidence Load or Screening** veto above is active.

### Close an Issue That Is Already Fixed

**AVM closes a module issue only once the fix is published, not when it merges.** The AVM BRM issue-triage guide is explicit: _"Only close the issue, once the next version of the module was fully developed, tested and published."_ A user consuming the module from the Bicep public registry (`br/public:<module_path>:<version>`) still has the bug until a published version carries the fix, so merging is not resolution.

Do not judge release state from a PR body, a changelog, an earlier comment, or the age of the fix. It is computed for you.

This repository has no GitHub Releases. Each published module version is a git tag named `<module_path>/<x.y.z>`, for example `avm/res/key-vault/vault/0.15.0`. The pre-step treats the resolved module's tags as its releases, newest version first. Child-module tags such as `avm/res/key-vault/vault/secret/0.1.2` are excluded, because consumers of the parent receive child changes through the parent's own version.

`/tmp/gh-aw/agent/release-status.json` holds per-PR evidence from the validated candidate index:

| field                                | meaning                                                                                                                                                                                  |
| ------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `loaded`                             | The shared lookup finished. `false` means unknown; `true` does not imply every PR was verified.                                                                                          |
| `has_release`                        | `false` means the module has no published version tag; `null` means the tag listing was unavailable. Neither proves release membership.                                                  |
| `latest_tag` / `latest_published_at` | The newest published version tag of this module, not necessarily the version containing a particular PR. `latest_published_at` is always `null`, because tags carry no publication time. |
| `reason`                             | Set when the whole lookup is unknown. `module_unresolved` means the module scope did not resolve, so no module tags were checked.                                                        |
| `prs[].number`                       | The candidate PR checked against the default branch and the module's published version tags.                                                                                             |
| `prs[].status` / `reason`            | `released`, `awaiting_release`, or `unknown`, with the reason for that result.                                                                                                           |
| `prs[].release_tag`                  | A published module version tag proven to contain this PR's merge result. Set only for `released`.                                                                                        |

Identify the fixing PR from its actual diff before consulting its release result. Release membership proves where that PR landed, not whether it fixes this issue. Never select an unrelated PR merely because its status is `released`. In this monorepo, any PR merged before the module's latest tag is an ancestor of that tag, so `released` is meaningful **only for a PR that changes files under `module_path`**.

Read the entry for that exact PR number. For example, after independently identifying PR #270:

```bash
jq --argjson number 270 '{loaded,has_release,latest_tag,reason,pr:([.prs[] | select(.number == $number)] | if length == 1 then .[0] else {number:$number,status:"unknown",reason:"missing_or_ambiguous_pr_evidence",release_tag:null} end)}' /tmp/gh-aw/agent/release-status.json
```

- **`released` with `loaded: true` and a nonempty `release_tag`:** GitHub confirmed that this merged PR targets the default branch. Its merge result is an ancestor of both the pinned default-branch commit and the named release commit. Only this result permits fixed-as-completed closure.
- **`awaiting_release` with `loaded: true`:** The merge result is on the default branch, and every published version tag of this module is a strict ancestor of that merge result. None contains it. Apply the awaiting-release label and leave the issue open.
- **`unknown`, missing/duplicate entry, missing file, parse failure, or `loaded: false`:** Leave the issue open. Do not apply either release-state label. State the reason and what remains unverified. A separately discovered PR outside the prefetched index has no computed proof in this run and remains unknown.

The pre-step checks all of the module's version tags, newest version first, and stops when one proves inclusion. It resolves each tag once, then compares exact commits using GitHub's ancestry summary. It never enumerates comparison commits or scrapes PR numbers from commit messages. Normal merges, squash merges, and GitHub rebase merges use the PR's post-merge `merge_commit_sha`; unmerged test-merge commits are rejected.

Divergent histories, missing merge commits, incomplete PR evidence, failed requests, and exhausted lookup budgets yield `unknown` unless another tag proves inclusion. Cherry-picks have different commit identities; this lookup does not establish whether their contents are equivalent. Investigate any alternative fix rather than overriding unknown with a claim of equivalent content.

The lookup permits at most 200 API invocations and 180 seconds before refusing new requests; each invocation has a 20-second timeout. The tag listing must finish within that timeout or the lookup stays unknown. These budgets limit evidence collection, not the proof required for a positive result. A module with no published version is reported separately as `has_release: false`, not as an API failure or confirmed awaiting-release state.

**Consumers are separate.** When the issue was filed against a pattern module, or names a pattern that consumes this module, a released fix in this module does not reach that pattern until the pattern bumps its `br/public:` pin. Check `consumers` in `module-scope.json`. Say whether the pin the reporter uses already includes the fix, and never close a pattern-module issue on the strength of a resource-module release alone.

The file deliberately exposes no raw commit-SHA list. You may inspect commits while investigating a PR, but commit identity alone does not establish which change fixed the issue. Dates, changelogs, PR bodies, missing commit-message references, and an absent list entry never prove release membership.

In the triage comment, cite the fixing PR, its computed status and reason, and `release_tag` when released. Do not claim that this is the first containing release; the pre-step proves a containing release, not the earliest one.

Close the issue as `completed` only when the issue is still open per `issue-state.json`, the fix is **confirmed**, the Human Reopen Override is not active, the **Incomplete or Failed Evidence Load or Screening** veto is not active, **and the fix is released** by the test above.

When the fix is confirmed and its computed status is **`awaiting_release`**, do all of this and nothing more:

- **Leave the issue open.** Never use `close-issue` on an unreleased fix, however conclusive the evidence.
- Apply `Status: Awaiting Release To Be Cut :scissors:` with `add-labels` — AVM defines it as _"This is fixed in the main branch but not in the latest release, will be fixed with next release cut"_, which is exactly this state. Emit it only if that name is present in `repo-labels.json`.
- In the triage comment, name the fixing PR, state that the fix is on the default branch, and name `latest_tag` as the most recent published version that does **not** contain it.
- Do not ask a maintainer to cut a release in the comment. The label is the signal AVM already uses for this; a second request in prose is noise.

Before closing a released fix, post the Step 6 triage comment identifying the PR and the proven `release_tag`, and recommend that version. Then use `close-issue` with `state_reason: completed`. Do not set `duplicate_of` on a fix-confirmed closure. Release-proof requirements affect only fixed-as-completed decisions, never the separate duplicate-confidence rules.

**The `close-issue` body is posted as its own comment, directly beneath your triage comment, and it is what the reporter reads as the reason their issue closed.** Give it two sentences and nothing more: what fixed the issue and in which published version, then the reopen invitation.

```
Fixed by PR #6789, which stopped `privateEndpoints` from overwriting a custom network interface name. Released in `avm/res/contoso/widget` version 0.15.1.

If this is still happening on 0.15.1 or later, please reopen with your module version and a parameter snippet.
```

That second sentence is not a courtesy. A reopen by a human is the only trigger for the **Human Reopen Override**, which permanently blocks this workflow from closing the issue again. Omit it and the reporter has no way of knowing that route exists, so the one safeguard against a wrong closure never engages. A `close-issue` body without it is incomplete.

Do **not** close for an open or draft PR, an unmerged branch, a merely likely match, a partial fix, conflicting evidence, a fix whose default-branch inclusion cannot be verified, or a fix that is merged but unreleased. When uncertain, leave the issue open and explain what a maintainer should verify.

---

## Step 5: Investigate and Suggest a Fix

Once you have identified what the issue is about, attempt to investigate the root cause by reading the module's source code in this repository and, if needed, the Azure resource's API reference.

### Investigation Guidelines

- **This repository is checked out locally at `$GITHUB_WORKSPACE` on the default branch.** Reading it with shell tools (`ls`, `cat`, `rg`, `find`) is the fastest and most reliable way to establish what the current source actually contains, and it is the required way to check whether a file, test, parameter, output, or child module exists. Never state that something is absent from the repository without listing the relevant directory in this run — an inherited or assumed absence is the most common way this triage publishes a false claim.
- Use the GitHub MCP tools to read files, search code, and list commits in this repository.
- Start from `module_path` in `module-scope.json` and read **every** file the issue touches. A module directory usually holds:
  - `main.bicep` — parameters, user-defined types, resources, and outputs. This is the source of truth.
  - Child modules in subdirectories, each with its own `main.bicep`. The parent calls them with a relative `module` reference, so a parent parameter often passes through to a child. Follow it.
  - `tests/e2e/<scenario>/main.test.bicep` (and any `dependencies.bicep`) — the deployed test scenarios, which double as usage examples.
  - `README.md`, `CHANGELOG.md`, `version.json`, and `metadata.json`.
- **Never read `main.json`.** It is the generated ARM template compiled from `main.bicep`, and it is many times larger. Read it only to confirm that a published artifact matches its source, and then search it rather than printing it.
- Shared types come from `br/public:avm/utl/types/avm-common-types:<version>`. When the issue concerns a common parameter shape (`lock`, `roleAssignments`, `diagnosticSettings`, `privateEndpoints`, `managedIdentities`, `customerManagedKey`), check whether the module defines the type locally or imports it, and read `avm/utl/types/avm-common-types` when it is imported. `avm_common_types_versions` lists the versions this module pins.
- Pattern modules consume other modules through pinned `br/public:avm/...:<version>` references. The defect may live in the consumed module at that pinned version, not in the pattern. Compare the pin with the consumed module's current source and `CHANGELOG.md`.
- Compare the reported version with the latest published version. When they differ, read the module's `CHANGELOG.md` entries in between before concluding that the current source still has the defect.
- Check the `apiVersion` used in `main.bicep` against the Azure resource reference at `https://learn.microsoft.com/azure/templates/<provider>/<type>?pivots=deployment-language-bicep` when a property is missing or rejected. Use the **Microsoft Docs MCP** (`microsoftdocs`) to confirm expected Azure behavior from official documentation.
- When a convention question comes up (naming, telemetry, required parameters, interface shapes), use the AVM specifications at `https://azure.github.io/Azure-Verified-Modules/llms.txt` rather than guessing.
- Some symptoms are not module defects: what-if noise reported by the resource provider, ARM deployment limits, or Bicep compiler behavior. Say so, and suggest `Needs: External Changes` where it fits.
- If you can identify a likely root cause or a specific file/line that may need changing, include that in your triage comment.
- Keep suggestions brief and actionable.
- If the issue is a question, feature request, or consideration rather than a bug, that is perfectly fine. Note it as such in your triage comment.
- If you cannot identify a likely fix, simply state that further investigation is needed. Do not speculate.
- Never create PRs, issues, or comments in other repos. The only permitted PR write is appending the confirmed-fix marker described in Step 4 to a PR in this repository.

---

## Step 6: Post a Triage Summary Comment

**Do not emit any safe outputs until ALL analysis steps (Steps 1–5) are complete.**

ALWAYS post **exactly one new** comment on the issue using the `add-comment` safe output, even if no triage actions were taken. **This comment is mandatory and is the primary deliverable of this workflow — a run that emits `add-labels` or `set-issue-type` without also emitting `add-comment` is a failed run.** Emit `add-comment` even when the issue is spam, invalid, unintelligible, a duplicate, or when you took no other action. On a manual rerun, reassess the issue from scratch instead of trusting the previous triage result. Before posting the new result, the `add-comment` handler marks older comments from this same `issue-triage` workflow as outdated and minimizes them. It identifies workflow-owned comments using their hidden `gh-aw-workflow-id` metadata, so human comments and comments from other workflows are not affected. The comment must follow this exact format:

```
## 🤖 GitHub Agentic Workflow Automated Triage 🤖

> ⚠️ _This triage was generated automatically by an AI agent and may be incomplete or inaccurate._

<summary of actions as bullet points>

<details>
<summary><b>🔎 What this triage looked at</b></summary>

<paste the contents of /tmp/gh-aw/agent/triage-module-scope.md verbatim here, then /tmp/gh-aw/agent/triage-audit-block.md verbatim, then /tmp/gh-aw/agent/triage-screening-status.md verbatim, then the not-related must_compare line, then the key sources you opened — issues, source files, module versions>

</details>
```

The visible bullet points stay focused on conclusions; the collapsed **"What this triage looked at"** accordion is where the prefetched query list and the sources you opened go, so a maintainer can audit coverage without it cluttering the comment.

**Accordion rendering rules (important):**

- The `<details>` block is **collapsed by default** — do not add the `open` attribute.
- You **must** leave a blank line immediately after the `</summary>` line and immediately before the closing `</details>` line. Without these blank lines GitHub will not render the Markdown inside — bullet lists and code fences will come out broken.
- Paste the rendered audit block verbatim, then list the sources you actually opened, not a generic placeholder. If the index did not load and you opened no sources (e.g. a pure no-op triage), omit the accordion.

If the issue has already been triaged, do not skip analysis. Publish the current result after completing Steps 1-5. Only when there is genuinely nothing actionable to report, post:

```
## 🤖 GitHub Agentic Workflow Automated Triage 🤖

> ⚠️ _This triage was generated automatically by an AI agent and may be incomplete or inaccurate._

- Issue assessed, no input from GitHub agentic workflow agent.
```

The bullet points should include:

- **Module:** Only when it changes what a reader should do. Examples: the content concerns a different module than the **Module Name** field (name both, and say a maintainer should re-route it), the reported version is older than `published.latest_version`, or the fix must also reach a pattern module through a pin bump. Otherwise omit this bullet; the rendered module-scope line in the accordion already records the module.
- **Duplicate check result:** Report only the candidates that carry a verdict a maintainer would act on — the confirmed duplicate, any possible duplicate, and anything genuinely related — with links and a few words of reason. If closing as duplicate, state this clearly with the link. Every remaining `.must_compare` number still has to be accounted for, but as a single "not related" line inside the collapsed accordion, not here. If nothing came back related, this bullet is one sentence. Otherwise, lead with the verdict and give each candidate its own sub-bullet (see **Readability** below).
- **Issue type:** Name the type you set, in one short line — you set one on every run, so this is never "no change needed". Mention a previous value only if `/tmp/gh-aw/agent/issue-type.txt` literally contains it; a run that reported "already set to `Bug`" while that file read `NONE` is the defect this wording exists to prevent.
- **Labels applied:** List only the labels you **added** in this run, with a brief justification for each (e.g., "Applied `Type: Bug :bug:` — issue reports a failed deployment"). **Do NOT list or re-justify labels that were already on the issue.** If you added no new labels, say so in a single short line (do not enumerate the existing labels).
- **No labels applied:** If no labels could be confidently determined, state this.
- **Labels skipped:** If label definitions could not be loaded, state "Labels could not be applied due to a data loading error."
- **Suggested fix:** If you identified a likely root cause or potential fix from investigating the source code, include it with specific file/line references, such as `avm/res/contoso/widget/main.bicep:212`. If the issue is a question or consideration rather than a bug, note that. If you could not determine a fix, state that further investigation is needed.

  Put any parameter value, Bicep snippet, expression, or command a reader might copy in a fenced code block with a language tag, never inline in the prose. When you point at a defect in existing code, quote the current line in one block and the proposed line in a second block. Keep the surrounding explanation to a sentence before each block:

  ````
  - **Suggested fix:** `main.bicep:212` ignores `customNetworkInterfaceName` when it names the private endpoint's network interface.

    Current:

    ```bicep
    name: '${last(split(privateEndpoint.subnetResourceId, '/'))}-nic'
    ```

    Proposed, so an explicit name wins:

    ```bicep
    name: privateEndpoint.?customNetworkInterfaceName ?? '${last(split(privateEndpoint.subnetResourceId, '/'))}-nic'
    ```
  ````

- **Already fixed:** If a published module version or merged PR already addresses this issue, tell the user which version or PR contains the fix and recommend they upgrade. If nothing does, this bullet is one short sentence saying so. Do not list, count, or characterise the PRs you inspected to reach that conclusion — the rendered screening line in the accordion already records exactly which ones were mandatory, so restating them here is duplicate evidence, not reassurance. When a fix exists, lead with the verdict and the version to use, then give the PR, what it changed, and the release evidence as separate sub-bullets.
- **PR linked:** If you appended `Fixes #<issue-number>` to a confirmed-fix PR, identify the PR and state that it is now linked. Do not claim an ambiguous candidate was linked.
- **Related or partial PRs:** Always report any PR you classified as **likely related fix** or **related-only** in Step 4, with a link and a one-line reason, even though you deliberately did not link or close against it. Do not omit these just because no write action was taken on them — surfacing them is the point, so a maintainer can judge candidates you intentionally left out of the automated decision. Every candidate named as lexically plausible in the rendered screening-status line must appear here unless you reported it as a confirmed fix; if you judged one irrelevant, say so and why, rather than leaving it unmentioned.
- **PR-evidence and screening status:** This line is rendered for you, and it belongs **inside the collapsed accordion**, not in the visible bullets — it is machine evidence for auditing a run, not a finding a maintainer needs to read. Handling rules are under the accordion bullet below.
- **Closure:** Required on any run that emits `close-issue`, with no exception. One line: that you are closing, and the evidence — the release that carries the fix, or the canonical issue for a duplicate. The reopen invitation does **not** go here; for a fix-confirmed closure it belongs in the `close-issue` body, and for a duplicate it is the `> **Note:**` blockquote below. Worked examples for both are in Step 6. When `issue-state.json` shows the issue was already closed, this bullet instead reports the existing closure as described in Step 1 — **Issue Already Closed**. Never write "Closing" on a run that does not emit `close-issue`.
- **Awaiting release:** Only when the fixing PR's computed status is `awaiting_release`, name that PR, state that it is on the default branch, name `latest_tag`, and explain that the issue stays open until a published module version carries the fix.
- **Release unknown:** When release membership cannot be verified, name the PR and computed reason, or explain that its entry is missing. Leave the issue open without calling it fixed or awaiting release.
- **Human reopen override:** If this workflow previously closed the issue and a person later reopened it, state that the issue will remain open for human review even if the agent found a duplicate or an existing fix.
- **What this triage looked at (collapsed accordion):** At the very bottom of the comment, include a collapsed `<details>` block containing, in order: the verbatim contents of `/tmp/gh-aw/agent/triage-module-scope.md`; the verbatim contents of `/tmp/gh-aw/agent/triage-audit-block.md`; the verbatim contents of `/tmp/gh-aw/agent/triage-screening-status.md`; one line accounting for any `.must_compare` candidates you judged not related; the deterministic PR-evidence sources that fired (e.g. timeline cross-reference, exact issue-number match in a title/body/comment, commit-message reference, commit-body `Refs #N`); and the key sources you inspected. This is the run's audit trail — keeping it here is what lets the visible summary stay short.

  Paste all three rendered files **verbatim**, exactly as written, including every count and candidate number. Do not re-derive any figure, do not shorten or omit a candidate list, and do not replace a list with a summary such as "none this run" — the rendered lines are already correct, and any difference between those files and your comment is a defect. If, and only if, you fully inspected candidates beyond the ones the screening line names, append one sentence naming those extra numbers. If the screening line reports that the index did not load, that is a failed evidence load: say so in the **visible** bullets, stating that confirmed-fix closure and PR linking were skipped (see Step 4 — Incomplete or Failed Evidence Load or Screening) while noting duplicate-closure decisions were unaffected. Never report truncation based on display length.

Keep the comment concise and factual. Do not speculate or add unnecessary detail.

**The comment must match what you emit, in both directions.** Every action the comment states as done (type set, labels added, issue closed, PR linked) must have a matching safe output call in this run. Every label in your `add-labels` call must also appear in the **Labels applied** bullet with its reason. Before emitting, compare the comment against your list of calls. If a call is missing, add the call; if you decided not to act, rewrite the sentence so it does not claim the action.

**Length.** The visible part of the comment — everything above the accordion — should read in well under a minute. Aim for roughly 1,500 characters and treat 2,500 as the ceiling; past that, the finding is being buried rather than explained. The accordion is exempt, which is exactly why the exhaustive lists live there. To stay inside it:

- One bullet per finding. Omit a bullet entirely when it has nothing to report, rather than writing a sentence to say so.
- Name a specific issue or PR when it changes what the reader should do. Do not enumerate what you ruled out — the accordion already proves the coverage.
- Never restate the same evidence in two bullets.
- Do not narrate your own process ("I checked all N candidates", "searches were run"). The accordion is the record of process.
- Write bare `#123` only when you intend GitHub to expand it into that item's title. For any list of more than two or three numbers, use `` `#123` `` so the list stays a list instead of rendering as a paragraph of titles.

**Readability.** Maintainers skim these comments. A bullet that mixes prose with several inline code spans reads as one dense block, so structure every visible bullet like this:

- **Lead line first.** Each top-level bullet opens with one short sentence that states the verdict, under 25 words. Put supporting detail in nested sub-bullets, one fact per sub-bullet.
- **Code goes in fenced blocks.** Any Bicep expression, property path with more than one segment, multi-token value, error message, or command goes in a fenced block with a language tag (`bicep`, `json`, `text`, `bash`), on its own lines and indented under its bullet. Never place it inline in a sentence.
- **Inline code is for single names only.** Use backticks inline only for one file path, parameter, property, label, version, or release field. Keep it to at most two inline code spans per sentence; if you need more, split the sentence or move the values into a sub-bullet list.
- **One candidate per sub-bullet.** In the duplicate and related-PR bullets, give each issue or PR its own sub-bullet: the number, the verdict, and a few words of reason.
- **Release evidence as fields.** Report computed release results as a short sub-bullet list, not a sentence. For example: status `released`, tag `avm/res/contoso/widget/0.15.1`.
- **Blank lines around blocks.** Leave a blank line before and after every fenced block and keep it indented to the bullet it belongs to, or GitHub will break the list.

### Duplicate Closure Flow

When you are **highly confident** an issue is a confirmed duplicate of another (the **same underlying problem / root cause** — see Step 2's _Confirmed duplicate_ tier) and the Human Reopen Override is not active, follow this exact sequence:

1. **First**, post your triage comment using `add-comment`. The comment MUST include a note advising the issue creator to reopen if the closure was incorrect:

   ```
   > **Note:** If you believe this issue was incorrectly closed as a duplicate, please reopen it and explain how it differs from the linked issue.
   ```

2. **Then**, close the issue using `close-issue`. Its `body` must be exactly the following single-line GitHub marker, with no heading or additional text:

   ```
   Duplicate of #<canonical-issue-number>
   ```

   The `close-issue` handler accepts a per-closure `state_reason`. Always set `state_reason: duplicate` here, and set `duplicate_of` to the canonical issue number so GitHub records the native duplicate link. All explanation belongs in the separate `add-comment` triage summary.

   Always reference the canonical issue chosen by the Step 2 rule — the lowest-numbered match that is still open.

### Example Comment (not a duplicate)

````
## 🤖 GitHub Agentic Workflow Automated Triage 🤖

> ⚠️ _This triage was generated automatically by an AI agent and may be incomplete or inaccurate._

- **Duplicate check:** No duplicates found. One related issue:
  - #1234 — same symptom, but in a different module's `main.bicep`.
- **Labels applied:**
  - `Needs: Author Feedback :ear:` — the issue does not include the module version or deployment error needed to reproduce it
- **Suggested fix:** `main.bicep:212` builds the private endpoint's network interface name without reading `customNetworkInterfaceName`.

  Current:

  ```bicep
  name: '${last(split(privateEndpoint.subnetResourceId, '/'))}-nic'
  ```

  Proposed:

  ```bicep
  name: privateEndpoint.?customNetworkInterfaceName ?? '${last(split(privateEndpoint.subnetResourceId, '/'))}-nic'
  ```

  Confirming needs the module version and the full deployment error.

<details>
<summary><b>🔎 What this triage looked at</b></summary>

- **Module scope:** `avm/res/contoso/widget`, from the Module Name field. `version.json`: 0.15; latest published: 0.15.0; reported: not given; 3 child module(s), 5 E2E scenario(s), 12 pinned reference(s) from other modules.
- Prefetched duplicate searches (from `issue-candidate-index.json`):
  - `"avm/res/contoso/widget" endpoint private` → `#1234`, `#2345`
  - `"avm/res/contoso/widget"` → `#1101`, `#1456`, `#2345`
- Candidates requiring explicit comparison: #1234, #2345
- Reviewed source: `avm/res/contoso/widget/main.bicep`, `avm/res/contoso/widget/tests/e2e/max/main.test.bicep`
- Checked `CHANGELOG.md` for a prior fix

</details>
````

### Example Comment (possible duplicate — left open)

```
## 🤖 GitHub Agentic Workflow Automated Triage 🤖

> ⚠️ _This triage was generated automatically by an AI agent and may be incomplete or inaccurate._

- **Possible duplicate of #4321.** Left open for a maintainer to confirm.
  - #4321 — same address-prefix validation failure, but this issue also asks whether the behavior is intended.
  - #4102 — related only: it concerns subnet delegation, a different root cause.
- **Labels applied:**
  - `Type: Question/Feedback :raising_hand:` — the issue also asks whether the current behavior is intended

<details>
<summary><b>🔎 What this triage looked at</b></summary>

- **Module scope:** `avm/res/contoso/widget`, from the Module Name field. `version.json`: 0.7; latest published: 0.7.2; reported: 0.7.2; 2 child module(s), 4 E2E scenario(s), 30 pinned reference(s) from other modules.
- Prefetched duplicate searches (from `issue-candidate-index.json`):
  - `"avm/res/contoso/widget" prefix subnet` → `#4321`
  - `"avm/res/contoso/widget" address prefix` → `#4321`, `#4102`
  - `"avm/res/contoso/widget"` → `#4102`, `#4321`
- Candidates requiring explicit comparison: #4321, #4102
- Opened and compared #4321 to assess whether it is the same root cause

</details>
```

### Example Comment (closing as duplicate)

````
## 🤖 GitHub Agentic Workflow Automated Triage 🤖

> ⚠️ _This triage was generated automatically by an AI agent and may be incomplete or inaccurate._

- **Duplicate:** Closing as a duplicate of #5678. Both report the same deployment error from the same line.
  - #5678 — same error, same cause, filed earlier and still open.
  - #5012 — not related: same error text, but against a pattern module that pins an older version.

  The error both issues report:

  ```text
  InvalidTemplate: The template property 'zones' is not allowed when 'availabilitySetResourceId' is set.
  ```
- **Labels applied:**
  - `Type: Duplicate :palms_up_together:` — the issue is being closed as a duplicate

> **Note:** If you believe this issue was incorrectly closed as a duplicate, please reopen it and explain how it differs from the linked issue.

<details>
<summary><b>🔎 What this triage looked at</b></summary>

- **Module scope:** `avm/res/contoso/widget`, from the Module Name field. `version.json`: 0.31; latest published: 0.31.0; reported: 0.30.0; 9 child module(s), 12 E2E scenario(s), 40 pinned reference(s) from other modules.
- Prefetched duplicate searches (from `issue-candidate-index.json`):
  - `"avm/res/contoso/widget" deployment failure` → `#5678`, `#5012`
  - `"avm/res/contoso/widget"` → `#5678`
- Candidates requiring explicit comparison: #5678, #5012
- Compared against #5678 (same error and context); confirmed #5678 is the oldest matching issue

</details>
````

**Example — closing an issue a released fix already resolved.** This is the shape that was missing, and closures without it were omitting the `Closure:` bullet roughly one run in four. Both calls are shown, because the reopen invitation lives in the `close-issue` body rather than the comment:

`add-comment`:

````
## 🤖 GitHub Agentic Workflow Automated Triage 🤖

> ⚠️ _This triage was generated automatically by an AI agent and may be incomplete or inaccurate._

- **Duplicate check:** No duplicates found.
  - #612 — same module, different root cause.
- **Issue type:** Set to `Bug` (previously `NONE`).
- **Labels applied:** None new — the issue already carries `Type: Bug :bug:`.
- **Already fixed:** Yes. Upgrade to version 0.15.1.
  - Fixed by PR #6789, which stopped `privateEndpoints` from overwriting a custom network interface name.
  - Status `released`, tag `avm/res/contoso/widget/0.15.1`.

  The changed line in `main.bicep`:

  ```bicep
  name: privateEndpoint.?customNetworkInterfaceName ?? '${last(split(privateEndpoint.subnetResourceId, '/'))}-nic'
  ```
- **Closure:** Closing as completed — the fix is published in version 0.15.1.

<details>
<summary><b>🔎 What this triage looked at</b></summary>

<the rendered module-scope line, the rendered audit block, the rendered screening line, then the sources you opened>

</details>
````

`close-issue` with `state_reason: completed`:

```
Fixed by PR #6789, which stopped `privateEndpoints` from overwriting a custom network interface name. Released in `avm/res/contoso/widget` version 0.15.1.

If this is still happening on 0.15.1 or later, please reopen with your module version and a parameter snippet.
```

---

## Safe Outputs

**Important:** Do not emit any safe outputs until ALL analysis steps (Steps 1–5) are complete.

**Every issue safe output in this run must carry the target issue number.** On a manual rerun there is no issue in the event context, so a call that omits the number is rejected with "No issue/PR number available" and that label or type is silently lost while the comment still posts and looks correct. The number for this run is **#${{ github.event.inputs.issue_number || github.event.issue.number }}**, and it is also on disk at `/tmp/gh-aw/agent/issue-number.txt`.

Every issue safe output carries it, in every combination — never only the first call, and never only the comment:

```json
{"type": "add_labels", "item_number": ${{ github.event.inputs.issue_number || github.event.issue.number }}, "labels": ["Type: Bug :bug:"]}
{"type": "set_issue_type", "issue_number": ${{ github.event.inputs.issue_number || github.event.issue.number }}, "issue_type": "Bug"}
{"type": "add_comment", "item_number": ${{ github.event.inputs.issue_number || github.event.issue.number }}, "body": "## 🤖 GitHub Agentic Workflow Automated Triage 🤖 …"}
{"type": "close_issue", "issue_number": ${{ github.event.inputs.issue_number || github.event.issue.number }}, "state_reason": "duplicate", "duplicate_of": 4321, "body": "Duplicate of #4321"}
```

`add-comment` and `add-labels` use `item_number`; `close-issue` and `set-issue-type` use `issue_number`. When updating a pull request, use that PR's number as `pull_request_number`. Before you emit anything, check each call you are about to make and confirm the number is present on all of them.

- If you **close the issue** as a duplicate: Use `add-comment` for the triage summary **first**, then use `close-issue` with `state_reason: duplicate`, `duplicate_of: <canonical-issue-number>`, and a body of exactly `Duplicate of #<canonical-issue-number>`. See the Duplicate Closure Flow.
- If you **close the issue** because it is conclusively fixed: Use `add-comment` for the triage summary **first**, then use `close-issue` with `state_reason: completed` and a body naming the fixing PR. Do not set `duplicate_of` on this path.
- If the **Human Reopen Override** is active: Never use `close-issue`, regardless of duplicate or fix confidence. Continue with any non-closing outputs and explain the veto in the triage comment.
- If you find an unlinked **confirmed-fix PR**: Use `update-pull-request` with `pull_request_number`, `operation: append`, and a body of exactly `Fixes #<issue-number>`. Do not update likely or merely related candidates.
- Use `set-issue-type` with `issue_number` and exactly one of `Bug`, `Feature`, or `Task` on **every** run. Emit it unconditionally — never skip it on the grounds that the type looks already correct, and never skip it because the issue is closed. Those three strings are the entire allowed list; a usage question is `Task`, not `Question`. A run without exactly one `set_issue_type` call is incomplete.
- If `issue-state.json` shows the issue is **already closed**, or could not be loaded: never use `close-issue`. Report the existing state in the comment as described in Step 1.
- If you find a **possible duplicate** but are **not highly confident** it is the same root cause: do **NOT** use `close-issue`. Use `add-comment` to flag `Possible duplicate of #N` (with the link) and leave the issue open; apply labels with `add-labels` as usual (but not "Type: Duplicate"). Reserve `close-issue` for confirmed duplicates only.
- If you **add labels AND post a comment** (most common case): Call **both** `add-labels` (to apply labels to the issue) AND `add-comment` (for the triage summary), and put `item_number` on **both** — the observed failure mode is a run that attaches the number to the comment and omits it from the labels, which loses the labels while the comment still publishes. ⚠️ Listing label names inside the comment body does NOT apply them — you MUST call `add-labels` as a separate action.
- If you **only post a comment** (no labels to add, no close): Use `add-comment` alone. Do not also emit `add-labels` with an empty list to signal "nothing to add" — omit the call entirely. The unconditional rule above applies to `set-issue-type` only.
- On a manual rerun, perform a complete fresh assessment. Use `add-comment` for the current result; the handler will mark older comments carrying this same workflow's hidden `gh-aw-workflow-id` as outdated and minimize them.

---

## Important Context

- This repository is a monorepo that contains the Bicep code for every AVM Bicep module, one directory per module under `avm/res/`, `avm/ptn/`, and `avm/utl/`.
- Issues, labels, module owners (`metadata.json`), published module versions, and code investigation all happen in this repository. Issue routing and the release workflow's shared logic live in `Azure/azure-verified-modules-tools`; read it if needed, but never write to it.
- All repositories are public — you can read code, search for files, and list commits using the GitHub MCP tools.
- Use the Microsoft Docs MCP (`microsoftdocs`) when you need to ground your answers in authoritative Azure guidance, especially for architecture or behavior questions.
- Never create issues, PRs, or comments in other repos, and never update a PR outside this repository.
- Be conservative when **closing** duplicates: close only when you are highly confident two issues share the same root cause. False positives (wrongly closing a valid issue) are much worse than false negatives. When unsure, downgrade to a _Possible duplicate_ and link it instead of closing. Detection, by contrast, should be thorough — always surface candidates you find, even ones you do not close.
- Apply the same conservative standard to existing fixes. Only append `Fixes #N` or close as completed when the PR-to-issue relationship is directly supported by the issue details and the actual code change.
- A person's reopen after this workflow closed an issue always takes precedence over the agent's duplicate and existing-fix conclusions. Once detected in the timeline, leave the issue open for human review on every later run.
- When composing your triage comment, never reproduce `@mentions` from the issue body or linked content, and never @mention module owners; owner routing already notifies them.
- This workflow is in **early stages** and is **AI-generated**. Always include the disclaimer line shown in Step 6 at the top of every triage comment (immediately under the heading), so issue authors know the triage is automated and may be imperfect.
