#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"

##
## === FUNCTIONS
##

report_unsaved_work() {
    local repo_path="$1"

    ## a submodule on a different commit from the recorded one is not unsaved work, so it is left out
    local edited_files
    edited_files=$(git -C "${repo_path}" status --short --ignore-submodules=all)
    local unpushed_commits
    unpushed_commits=$(git -C "${repo_path}" log --oneline HEAD --not --remotes)

    ## commits made in a detached HEAD state belong to no branch, and are left behind by the next checkout
    local stranded_commits
    stranded_commits=$(git -C "${repo_path}" log --oneline HEAD --not --branches --remotes --tags)

    if [ -z "${edited_files}" ] && [ -z "${unpushed_commits}" ]; then
        return
    fi

    found_work=true
    local current_branch
    current_branch=$(git -C "${repo_path}" branch --show-current)
    echo "${repo_path}"
    echo "  branch: ${current_branch:-none (detached HEAD)}"
    if [ -n "${edited_files}" ]; then
        echo "  uncommitted files:"
        echo "${edited_files}" | sed 's/^/    /'
    fi
    if [ -n "${unpushed_commits}" ]; then
        echo "  unpushed commits:"
        echo "${unpushed_commits}" | sed 's/^/    /'
    fi
    if [ -n "${stranded_commits}" ]; then
        stranded_paths+=("${repo_path}")
    fi
    echo ""
}

##
## === MAIN ROUTINE
##

found_work=false
stranded_paths=()

report_unsaved_work "."
while read -r submodule_path; do
    report_unsaved_work "${submodule_path}"
done < <(git submodule foreach --recursive --quiet 'echo "$displaypath"')

if [ "${found_work}" = false ]; then
    echo "everything is committed and pushed"
fi

if [ ${#stranded_paths[@]} -gt 0 ]; then
    echo "error: these repos have commits that are on no branch; run \`git switch -c <branch>\` in each to keep them:"
    for repo_path in "${stranded_paths[@]}"; do
        echo "  ${repo_path}"
    done
    exit 1
fi
