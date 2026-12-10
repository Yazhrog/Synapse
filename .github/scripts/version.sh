#!/usr/bin/env bash
# VERSION (repo root, plain X.Y.Z) is the single source of Synapse's version.
#   version.sh check    — PR into main: VERSION is X.Y.Z and above the latest v* tag
#   version.sh release  — push to main: tag vX.Y.Z (annotated) and open a draft
#                         GitHub Release with the generated notes; no-op if the tag exists
# Needs the tags fetched (checkout with fetch-depth: 0). Env: GH_TOKEN for release,
# DRY_RUN=1 to only print what release would do.
set -euo pipefail

DRY_RUN="${DRY_RUN:-0}"

version=$(tr -d '[:space:]' < VERSION)
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "::error file=VERSION::'$version' is not X.Y.Z"; exit 1; }
tag="v$version"
latest=$(git tag -l 'v*' --sort=-v:refname | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | head -1 || true)

case "${1:-}" in
check)
    if [[ -n "$latest" ]] && { [[ "$tag" == "$latest" ]] ||
        [[ $(printf '%s\n%s\n' "$latest" "$tag" | sort -V | tail -1) != "$tag" ]]; }; then
        echo "::error file=VERSION::VERSION is $version but the latest release is $latest: bump it in a chore(release) PR to dev"
        exit 1
    fi
    echo "VERSION $version > ${latest:-no tag yet}"
    ;;
release)
    if git rev-parse -q --verify "refs/tags/$tag" >/dev/null; then
        echo "$tag already exists, nothing to do"; exit 0
    fi
    # Summary and Upgrading come from the release PR's body: its "## Summary" /
    # "## Upgrading" sections when it has them, else its first paragraph and the default line.
    repo="${GITHUB_REPOSITORY:?}"
    pr=$(gh api "repos/$repo/commits/$(git rev-parse HEAD)/pulls" \
        --jq '[.[] | select(.merged_at != null)][0] // empty | {number, body: (.body // "")}')
    [[ -n "$pr" ]] || pr='{}'
    pr_number=$(jq -r '.number // empty' <<<"$pr")
    body=$(jq -r '.body // ""' <<<"$pr" | tr -d '\r')
    # The lines under "## <name>" up to the next "## ", without leading blank lines
    # ($(...) drops the trailing ones).
    section() { awk -v h="## $1" '$0 == h {on=1; next} /^## / {on=0} on && (seen || NF) {seen=1; print}' <<<"$body"; }
    summary=$(section Summary)
    [[ -n "$summary" ]] || summary=$(awk 'NF {p=1} p && !NF {exit} p' <<<"$body")
    [[ -n "$summary" ]] || summary="<!-- What this release is about, in a few lines. -->"
    upgrading=$(section Upgrading)
    [[ -n "$upgrading" ]] || upgrading="Update from the shell, then restart Quickshell. No config or data changes."
    notes=$(mktemp)
    printf '%s\n' '## Summary' '' "$summary" '' '## Upgrading' '' "$upgrading" '' > "$notes"
    echo "Tagging $tag on $(git rev-parse --short HEAD) and drafting its release (notes since ${latest:-the first commit}, release PR ${pr_number:+#}${pr_number:-not found})"
    cat "$notes"
    [[ "$DRY_RUN" == 1 ]] && { echo "(dry run, nothing changed)"; exit 0; }
    git -c user.name="github-actions[bot]" -c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
        tag -a "$tag" -m "Synapse $tag"
    git push origin "refs/tags/$tag"
    url=$(gh release create "$tag" --draft --verify-tag --title "$tag" \
        --generate-notes ${latest:+--notes-start-tag "$latest"} --notes-file "$notes")
    echo "Draft release: $url"
    # Never published here: the owner reviews the draft and publishes it.
    if [[ -n "$pr_number" ]]; then
        gh pr comment "$pr_number" -R "$repo" --body "Draft release **$tag** is ready: $url
Its Summary and Upgrading come from this PR. Review them, then publish it (\`gh release edit $tag --draft=false\`)."
    fi
    ;;
*) echo "usage: version.sh check | release" >&2; exit 2 ;;
esac
