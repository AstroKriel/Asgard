#!/usr/bin/env bash
set -euo pipefail

COMMIT_MESSAGE="bump-repo: submodule pointers to their latest commits."

##
## === FUNCTIONS
##

commit_pointers() {
    local repo_path="$1"

    ## nothing to do for a repo without submodules
    if [ ! -f "$repo_path/.gitmodules" ]; then
        return
    fi

    echo "$repo_path"

    ## skip detached HEAD: a commit made there belongs to no branch
    if [ -z "$(git -C "$repo_path" branch --show-current)" ]; then
        echo "  commit: SKIPPED (detached HEAD)"
        echo ""
        return
    fi

    ## skip if something is staged already, since it would end up in the same commit
    if ! git -C "$repo_path" diff --cached --quiet --ignore-submodules=none; then
        echo "  commit: SKIPPED (other changes are staged)"
        echo ""
        return
    fi

    local num_moved=0
    local submodule_key submodule_path submodule_name bookmark_branch recorded_commit current_commit
    while read -r submodule_key submodule_path; do
        submodule_name="${submodule_key#submodule.}"
        submodule_name="${submodule_name%.path}"
        bookmark_branch=$(git -C "$repo_path" config -f .gitmodules "submodule.$submodule_name.branch" || echo "")

        ## only a bookmark moves, and only if its folder is filled
        if [ -z "$bookmark_branch" ] || [ ! -e "$repo_path/$submodule_path/.git" ]; then
            continue
        fi

        recorded_commit=$(git -C "$repo_path" rev-parse --verify --quiet "HEAD:$submodule_path" || echo "")
        current_commit=$(git -C "$repo_path/$submodule_path" rev-parse HEAD)
        if [ -z "$recorded_commit" ] || [ "$recorded_commit" = "$current_commit" ]; then
            continue
        fi

        ## work on any other branch is not what the bookmark shows
        if [ "$(git -C "$repo_path/$submodule_path" branch --show-current)" != "$bookmark_branch" ]; then
            echo "  $submodule_path: SKIPPED (not on $bookmark_branch)"
            continue
        fi

        ## a folder that is only behind would move the pointer backwards
        if git -C "$repo_path/$submodule_path" merge-base --is-ancestor "$current_commit" "$recorded_commit" 2>/dev/null; then
            echo "  $submodule_path: SKIPPED (behind the pointer; update it first)"
            continue
        fi

        ## unlike `git add`, this does not depend on the `ignore` setting of the submodule
        git -C "$repo_path" update-index --cacheinfo "160000,$current_commit,$submodule_path"
        echo "  $submodule_path: ${recorded_commit:0:7} -> ${current_commit:0:7}"
        num_moved=$((num_moved + 1))
    done < <(git -C "$repo_path" config -f .gitmodules --get-regexp '^submodule\..*\.path$')

    if [ "$num_moved" -eq 0 ]; then
        echo "  commit: nothing to record"
    else
        git -C "$repo_path" commit --quiet -m "$COMMIT_MESSAGE"
        echo "  commit: recorded $num_moved pointer(s)"
    fi
    echo ""
}

##
## === MAIN ROUTINE
##

root_dir="$(realpath "${1:-.}")"

## only a repo that is itself a bookmark takes new pointers, never one that is pinned.
## git lists each submodule before the ones inside it, so go through the list backwards:
## the commit made in a submodule is then included in the pointer that its parent records
bookmark_paths=()
while IFS=$'\t' read -r submodule_path bookmark_branch; do
    if [ -n "$bookmark_branch" ]; then
        bookmark_paths+=("$submodule_path")
    fi
done < <(git -C "$root_dir" submodule foreach --recursive --quiet 'printf "%s\t%s\n" "$displaypath" "$(git config -f "$toplevel/.gitmodules" "submodule.$name.branch")"')

for ((index = ${#bookmark_paths[@]} - 1; index >= 0; index--)); do
    commit_pointers "$root_dir/${bookmark_paths[index]}"
done

commit_pointers "$root_dir"
