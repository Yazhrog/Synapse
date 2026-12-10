#!/usr/bin/env bash
# Keeps the Synapse Roadmap board in step with the repo. One mode, reconcile,
# recomputes every open issue from facts and fixes whatever differs:
#
#   open issue closed by a PR released in a v* tag  → closed ("released in vX.Y.Z")
#     (unless the issue was reopened: then it is treated like any open issue)
#   open issue closed by a PR merged into dev, not released yet → Done
#   open issue with an open, ready PR that closes it            → In review
#   open issue with an open, draft PR that closes it            → In progress
#   any other open issue                                        → Backlog
#   closed issues                                               → left as they are
#   PR cards                                                    → removed from the board
#   milestone vX.Y.Z whose tag exists and has no open issue     → closed
#
# "Closes it" = a closing keyword (Closes/Fixes/Resolves #N) in the PR body.
# Released / unreleased is decided by git on the checked-out repo: the PR's merge
# commit is an ancestor of the latest v* tag, or is in <latest tag>..origin/dev.
# Needs every branch and tag (checkout with fetch-depth: 0).
#
#   roadmap.sh reconcile               — the above
#   roadmap.sh status|done|close [...] — old modes, now the same as reconcile
#
# Env: GH_TOKEN (needs repo + project), GITHUB_REPOSITORY (owner/name),
#      PROJECT_NUMBER (default 1), DEV_REF (default origin/dev),
#      DRY_RUN=1 to only print what would change.
set -euo pipefail

REPO="${GITHUB_REPOSITORY:?}"
OWNER="${REPO%%/*}"
NAME="${REPO##*/}"
PROJECT_NUMBER="${PROJECT_NUMBER:-1}"
DEV_REF="${DEV_REF:-origin/dev}"
DRY_RUN="${DRY_RUN:-0}"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

run() { if [[ "$DRY_RUN" == 1 ]]; then :; else "$@"; fi; }
warn() { echo "::warning::$*"; }

# Project id, Status field id and its options (name → id, in STATUS_OPTIONS).
load_project() {
    local data
    data=$(gh api graphql -f owner="$OWNER" -F number="$PROJECT_NUMBER" -f query='
      query($owner: String!, $number: Int!) {
        user(login: $owner) { projectV2(number: $number) {
          id
          field(name: "Status") { ... on ProjectV2SingleSelectField { id options { id name } } }
        } }
      }')
    PROJECT_ID=$(jq -r '.data.user.projectV2.id' <<<"$data")
    STATUS_FIELD=$(jq -r '.data.user.projectV2.field.id' <<<"$data")
    STATUS_OPTIONS=$(jq -c '[.data.user.projectV2.field.options[] | {(.name): .id}] | add' <<<"$data")
}

option_id() {
    local id
    id=$(jq -r --arg n "$1" '.[$n] // empty' <<<"$STATUS_OPTIONS")
    [[ -n "$id" ]] || { echo "No $1 option on the Status field" >&2; exit 1; }
    echo "$id"
}

# gql_pages <file> <jq path to the connection> <query> [gh args...]: every page, nodes concatenated.
gql_pages() {
    local file="$1" path="$2" query="$3"; shift 3
    gh api graphql --paginate "$@" -f query="$query" | jq -s "[.[] | $path.nodes[]]" > "$file"
}

fetch_facts() {
    gql_pages "$TMP/prs.json" '.data.repository.pullRequests' '
      query($owner: String!, $name: String!, $endCursor: String) {
        repository(owner: $owner, name: $name) { pullRequests(first: 100, after: $endCursor) {
          pageInfo { hasNextPage endCursor }
          nodes { number state isDraft body mergeCommit { oid } }
        } }
      }' -f owner="$OWNER" -f name="$NAME"
    gql_pages "$TMP/issues.json" '.data.repository.issues' '
      query($owner: String!, $name: String!, $endCursor: String) {
        repository(owner: $owner, name: $name) { issues(first: 100, after: $endCursor, states: OPEN) {
          pageInfo { hasNextPage endCursor }
          nodes { id number reopened: timelineItems(itemTypes: [REOPENED_EVENT]) { totalCount } }
        } }
      }' -f owner="$OWNER" -f name="$NAME"
    gql_pages "$TMP/items.json" '.data.node.items' '
      query($project: ID!, $endCursor: String) {
        node(id: $project) { ... on ProjectV2 { items(first: 100, after: $endCursor) {
          pageInfo { hasNextPage endCursor }
          nodes { id
            status: fieldValueByName(name: "Status") { ... on ProjectV2ItemFieldSingleSelectValue { name } }
            content { __typename
              ... on Issue { number state repository { nameWithOwner } }
              ... on PullRequest { number repository { nameWithOwner } } }
          }
        } } }
      }' -f project="$PROJECT_ID"

    LATEST=$(git tag -l 'v*' --sort=-v:refname | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | head -1 || true)
    git rev-parse -q --verify "$DEV_REF" >/dev/null || { echo "$DEV_REF not found: fetch every branch (fetch-depth: 0)" >&2; exit 1; }
    if [[ -n "$LATEST" ]]; then
        git rev-list "$LATEST" | jq -R '{(.): true}' | jq -s 'add // {}' > "$TMP/released.json"
        git rev-list "$LATEST..$DEV_REF" | jq -R '{(.): true}' | jq -s 'add // {}' > "$TMP/unreleased.json"
    else
        echo '{}' > "$TMP/released.json"
        git rev-list "$DEV_REF" | jq -R '{(.): true}' | jq -s 'add // {}' > "$TMP/unreleased.json"
    fi
}

# One JSON line per change: {kind: close|status|remove, ...}.
plan() {
    jq -nc --arg repo "$REPO" \
        --slurpfile prs "$TMP/prs.json" --slurpfile issues "$TMP/issues.json" \
        --slurpfile items "$TMP/items.json" \
        --slurpfile rel "$TMP/released.json" --slurpfile unrel "$TMP/unreleased.json" '
      def refs: [(.body // "") | scan("(?i)\\b(?:close[sd]?|fix(?:e[sd])?|resolve[sd]?):?\\s+#([0-9]+)") | .[0] | tonumber];
      ($prs[0] | map(. + {refs: refs})) as $prs
      | $rel[0] as $rel | $unrel[0] as $unrel
      | ($items[0] | map(select(.content.repository.nameWithOwner == $repo))) as $items
      | ($items | map(select(.content.__typename == "Issue") | {key: (.content.number | tostring), value: .}) | from_entries) as $card
      | ( $issues[0][] as $i
          | ($prs | map(select(any(.refs[]; . == $i.number)))) as $mine
          | ($mine | map(select(.state == "MERGED" and $rel[.mergeCommit.oid // ""]))) as $released
          | ($mine | map(select(.state == "MERGED" and $unrel[.mergeCommit.oid // ""]))) as $merged
          | ($mine | map(select(.state == "OPEN" and (.isDraft | not)))) as $ready
          | ($mine | map(select(.state == "OPEN" and .isDraft))) as $draft
          | $card[$i.number | tostring] as $c
          | ($c.status.name // "") as $current
          | if ($released | length) > 0 and $i.reopened.totalCount == 0 then
              {kind: "close", issue: $i.number, pr: $released[0].number, sha: $released[0].mergeCommit.oid}
            else
              ( if ($merged | length) > 0 then {to: "Done", why: "#\($merged[0].number) merged into dev"}
                elif ($ready | length) > 0 then {to: "In review", why: "#\($ready[0].number) ready for review"}
                elif ($draft | length) > 0 then {to: "In progress", why: "#\($draft[0].number) is a draft"}
                elif ($released | length) > 0 then {to: "Backlog", why: "reopened after #\($released[0].number) was released"}
                else {to: "Backlog", why: "no open or unreleased PR closes it"} end ) as $t
              | select($t.to != $current)
              | {kind: "status", issue: $i.number, node: $i.id, item: ($c.id // ""), from: $current, to: $t.to, why: $t.why}
            end )
        , ( $items[] | select(.content.__typename == "PullRequest")
            | {kind: "remove", item: .id, pr: .content.number} )'
}

# release_of <sha>: "vX.Y.Z (#<release PR>)" for the first tag that contains it.
declare -A RELEASE_NOTE=()
release_of() {
    local tag pr
    tag=$(git tag --contains "$1" --sort=v:refname | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | head -1 || true)
    [[ -n "$tag" ]] || { echo ""; return; }
    if [[ -z "${RELEASE_NOTE[$tag]:-}" ]]; then
        pr=$(gh api "repos/$REPO/commits/$(git rev-list -n1 "$tag")/pulls" \
            --jq '[.[] | select(.merged_at != null)][0].number // empty' || true)
        RELEASE_NOTE[$tag]="$tag${pr:+ (#$pr)}"
    fi
    echo "${RELEASE_NOTE[$tag]}"
}

apply() {
    local line kind issue item note rel
    while IFS= read -r line; do
        kind=$(jq -r .kind <<<"$line")
        case "$kind" in
        close)
            issue=$(jq -r .issue <<<"$line")
            rel=$(release_of "$(jq -r .sha <<<"$line")")
            note="Released${rel:+ in $rel}: this is now on \`main\`."
            echo "#$issue → closed (#$(jq -r .pr <<<"$line") released${rel:+ in ${rel%% *}})"
            run gh issue close "$issue" -R "$REPO" --reason completed --comment "$note" >/dev/null
            ;;
        status)
            issue=$(jq -r .issue <<<"$line"); item=$(jq -r .item <<<"$line")
            echo "#$issue: $(jq -r '(if .from == "" then "no status" else .from end) + " → " + .to + " (" + .why + ")" + (if .item == "" then ", added to the board" else "" end)' <<<"$line")"
            [[ "$DRY_RUN" == 1 ]] && continue
            if [[ -z "$item" ]]; then
                item=$(gh api graphql -f project="$PROJECT_ID" -f content="$(jq -r .node <<<"$line")" -f query='
                  mutation($project: ID!, $content: ID!) {
                    addProjectV2ItemById(input: {projectId: $project, contentId: $content}) { item { id } }
                  }' --jq '.data.addProjectV2ItemById.item.id')
            fi
            gh api graphql --silent -f project="$PROJECT_ID" -f item="$item" -f field="$STATUS_FIELD" \
                -f option="$(option_id "$(jq -r .to <<<"$line")")" -f query='
              mutation($project: ID!, $item: ID!, $field: ID!, $option: String!) {
                updateProjectV2ItemFieldValue(input: {projectId: $project, itemId: $item, fieldId: $field,
                  value: {singleSelectOptionId: $option}}) { projectV2Item { id } }
              }'
            ;;
        remove)
            echo "PR #$(jq -r .pr <<<"$line"): card removed from the board"
            run gh api graphql --silent -f project="$PROJECT_ID" -f item="$(jq -r .item <<<"$line")" -f query='
              mutation($project: ID!, $item: ID!) {
                deleteProjectV2Item(input: {projectId: $project, itemId: $item}) { deletedItemId }
              }'
            ;;
        esac
    done
}

# Milestones named like a released tag: closed once they hold no open issue.
close_milestones() {
    local ms title number open
    ms=$(gh api "repos/$REPO/milestones?state=open&per_page=100" --jq '.[] | "\(.number)\t\(.title)\t\(.open_issues)"')
    while IFS=$'\t' read -r number title open; do
        [[ "$title" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || continue
        git rev-parse -q --verify "refs/tags/$title" >/dev/null || continue
        # Issues closed above are not counted yet in a dry run.
        if [[ "$DRY_RUN" == 1 ]]; then
            open=$(gh api "repos/$REPO/issues?milestone=$number&state=open&per_page=100" --jq '.[].number' |
                grep -vxFf <(printf '%s\n' "${CLOSED_NOW[@]}") | wc -l || true)
        fi
        if (( open > 0 )); then
            warn "Milestone $title is released but still has $open open issue(s): close or move them"
            continue
        fi
        echo "Milestone $title → closed"
        run gh api -X PATCH "repos/$REPO/milestones/$number" -f state=closed --silent
    done <<<"$ms"
}

# Warns when GH_TOKEN expires within 14 days (the header only exists for expiring tokens).
check_token() {
    local exp days
    exp=$(gh api -i rate_limit 2>/dev/null | tr -d '\r' |
        sed -n "s/^github-authentication-token-expiration: //Ip" | head -1)
    [[ -n "$exp" ]] || { echo "Token: no expiry date"; return; }
    days=$(( ($(date -d "$exp" +%s) - $(date +%s)) / 86400 ))
    echo "Token expires $exp ($days days)"
    if (( days < 14 )); then
        warn "ROADMAP_TOKEN expires on $exp ($days days left): replace it"
        [[ -n "${GITHUB_OUTPUT:-}" ]] && echo "token_expiring=$exp" >> "$GITHUB_OUTPUT"
    fi
    return 0
}

cmd_reconcile() {
    check_token
    load_project
    fetch_facts
    echo "Latest release: ${LATEST:-none}; unreleased on $DEV_REF: $(jq length "$TMP/unreleased.json") commit(s)"
    [[ "$DRY_RUN" == 1 ]] && echo "(dry run: nothing below is changed)"
    plan > "$TMP/plan.jsonl"
    CLOSED_NOW=(); mapfile -t CLOSED_NOW < <(jq -r 'select(.kind == "close") | .issue' "$TMP/plan.jsonl")
    if [[ -s "$TMP/plan.jsonl" ]]; then apply < "$TMP/plan.jsonl"; else echo "Board already in step"; fi
    close_milestones
}

case "${1:-}" in
    reconcile|status|done|close) cmd_reconcile ;;
    *) echo "usage: roadmap.sh reconcile" >&2; exit 2 ;;
esac
