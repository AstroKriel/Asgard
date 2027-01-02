#!/usr/bin/env bash
set -euo pipefail

##
## === FUNCTIONS
##

## `git push --recurse-submodules=check` is not enough here: it lets a commit pass that no local branch
## holds any more, such as one that was rebased after the pointer to it was committed
list_unpublished_pointers() {
    local repo_path="$1"

    if [ ! -f "$repo_path/.gitmodules" ]; then
        return
    fi

    local submodule_path recorded_commit
    while read -r _ submodule_path; do
        ## an empty folder cannot be checked, and its pointer was not moved from here
        if [ ! -e "$repo_path/$submodule_path/.git" ]; then
            continue
        fi
        recorded_commit=$(git -C "$repo_path" rev-parse --verify --quiet "HEAD:$submodule_path" || echo "")
        if [ -z "$recorded_commit" ] || is_on_remote "$repo_path/$submodule_path" "$recorded_commit"; then
            continue
        fi
        ## the commit may be newer than the last fetch
        git -C "$repo_path/$submodule_path" fetch --quiet 2>/dev/null || true
        if ! is_on_remote "$repo_path/$submodule_path" "$recorded_commit"; then
            echo "$submodule_path: ${recorded_commit:0:7}"
        fi
    done < <(git -C "$repo_path" config -f .gitmodules --get-regexp '^submodule\..*\.path$')
}

is_on_remote() {
    local repo_path="$1"
    local commit="$2"
    [ -n "$(git -C "$repo_path" for-each-ref --count=1 --contains "$commit" refs/remotes 2>/dev/null)" ]
}

push_repo() {
    local repo_path="$1"

    ## extract the org/repo portion from the remote URL (works for both ssh and https remotes)
    local remote_url
    remote_url=$(git -C "$repo_path" remote get-url origin 2>/dev/null || echo "")
    local remote_repo_name
    remote_repo_name=$(echo "$remote_url" | sed 's|.*[:/]\([^/]*/[^/]*\)\.git|\1|')

    echo "$remote_repo_name"
    echo "  path: $repo_path"

    ## skip detached HEAD — no branch to push to
    local current_branch
    current_branch=$(git -C "$repo_path" branch --show-current 2>/dev/null)
    if [ -z "$current_branch" ]; then
        echo "  push: SKIPPED (detached HEAD)"
        echo ""
        return
    fi

    ## skip if no upstream is configured
    if ! git -C "$repo_path" rev-parse "@{u}" &>/dev/null; then
        echo "  push: SKIPPED (no upstream set for '$current_branch')"
        echo ""
        return
    fi

    ## check for unpushed commits
    local unpushed_commits
    unpushed_commits=$(git -C "$repo_path" log @{u}..HEAD --oneline 2>/dev/null)
    if [ -z "$unpushed_commits" ]; then
        echo "  push: already up to date"
        echo ""
        return
    fi

    ## stop if a pointer names a commit that nobody else can fetch
    local unpublished_pointers
    unpublished_pointers=$(list_unpublished_pointers "$repo_path")
    if [ -n "$unpublished_pointers" ]; then
        echo "  push: FAILED (these pointers name a commit that is not on the remote)"
        echo "$unpublished_pointers" | sed 's/^/    /'
        echo ""
        failed_paths+=("$repo_path")
        return
    fi

    ## push and report each commit that was sent
    local push_output
    if push_output=$(git -C "$repo_path" push 2>&1); then
        echo "  push: pushed commits"
        echo "$unpushed_commits" | sed 's/^/    /' || true
    else
        echo "  push: FAILED"
        echo "$push_output" | grep -v "^$" | sed 's/^/  /' || true
        failed_paths+=("$repo_path")
    fi
    echo ""
}

##
## === MAIN ROUTINE
##

root_dir="$(realpath "${1:-.}")"
failed_paths=()

## git lists each submodule before the ones inside it, so go through the list backwards: what is inside goes first
submodule_paths=()
while read -r submodule_path; do
    submodule_paths+=("$submodule_path")
done < <(git -C "$root_dir" submodule foreach --recursive --quiet 'echo "$displaypath"')

for ((index = ${#submodule_paths[@]} - 1; index >= 0; index--)); do
    push_repo "$root_dir/${submodule_paths[index]}"
done

push_repo "$root_dir"

if [ ${#failed_paths[@]} -gt 0 ]; then
    echo "Failed to push in:"
    for repo_path in "${failed_paths[@]}"; do
        echo "  $repo_path"
    done
fi
