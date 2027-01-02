#!/usr/bin/env bash
set -euo pipefail

##
## === FUNCTIONS
##

checkout_bookmark_branch() {
    local repo_path="$1"
    local bookmark_branch="$2"

    ## extract the org/repo portion from the remote URL (works for both ssh and https remotes)
    local remote_url
    remote_url=$(git -C "$repo_path" remote get-url origin 2>/dev/null || echo "")
    local remote_repo_name
    remote_repo_name=$(echo "$remote_url" | sed 's|.*[:/]\([^/]*/[^/]*\)\.git|\1|')

    echo "$remote_repo_name"
    echo "  path: $repo_path"
    if [ -z "$bookmark_branch" ]; then
        echo "  checkout: SKIPPED (pinned: no branch in .gitmodules)"
    else
        local checkout_output
        if checkout_output=$(git -C "$repo_path" checkout "$bookmark_branch" 2>&1); then
            if echo "$checkout_output" | grep -q "^Switched to branch"; then
                echo "  checkout: switched to $bookmark_branch"
            else
                echo "  checkout: already on $bookmark_branch"
            fi
            ## show any remaining git notes (e.g. ahead/behind, modified files), strip boilerplate
            echo "$checkout_output" | grep -v "^Already on\|^Switched to branch\|^Your branch is up to date\|use.*git push" | grep -v "^$" | sed 's/^/  /' || true
        else
            echo "  checkout: FAILED"
            failed_paths+=("$repo_path")
        fi
    fi
    echo ""
}

##
## === MAIN ROUTINE
##

root_dir="$(realpath "${1:-.}")"
failed_paths=()

## each line holds the path of a submodule and its `branch` in .gitmodules, which is empty for a pinned one
while IFS=$'\t' read -r submodule_path bookmark_branch; do
    checkout_bookmark_branch "$root_dir/$submodule_path" "$bookmark_branch"
done < <(git -C "$root_dir" submodule foreach --recursive --quiet 'printf "%s\t%s\n" "$displaypath" "$(git config -f "$toplevel/.gitmodules" "submodule.$name.branch")"')

if [ ${#failed_paths[@]} -gt 0 ]; then
    echo "Failed to checkout the branch of:"
    for repo_path in "${failed_paths[@]}"; do
        echo "  $repo_path"
    done
fi
