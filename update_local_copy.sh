#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"

##
## === FUNCTIONS
##

## only clones what is missing, so submodules that are already here keep their branch and their edits
clone_missing_submodules() {
    local repo_path="$1"
    local submodule_status
    submodule_status=$(git -C "${repo_path}" submodule status)
    local submodule_path
    while read -r submodule_path; do
        if [ -z "${submodule_path}" ]; then
            continue
        fi
        echo "cloning ${repo_path}/${submodule_path}"
        if git -C "${repo_path}" submodule update --init --recursive -- "${submodule_path}" < /dev/null; then
            num_cloned=$((num_cloned + 1))
        else
            has_failed=true
        fi
    done < <(echo "${submodule_status}" | sed -n 's/^-[0-9a-f]* //p')

    while read -r submodule_path; do
        if [ -n "${submodule_path}" ]; then
            clone_missing_submodules "${repo_path}/${submodule_path}"
        fi
    done < <(git -C "${repo_path}" submodule foreach --quiet 'echo "$sm_path"')
}

##
## === CHECK FOR UNSAVED WORK
##

if ! ./show_unsaved_work.sh; then
    echo "error: nothing was updated, because the update would leave those commits behind"
    exit 1
fi
echo ""

##
## === UPDATE ASGARD ITSELF
##

## comes first, because it brings in new submodules and changed addresses
if ! git pull --ff-only --no-rebase; then
    echo "error: asgard itself could not be updated, so its submodules were left alone; fix the problem above and run this again"
    exit 1
fi
echo ""

##
## === UPDATE THE SUBMODULES
##

has_failed=false
num_cloned=0
git submodule --quiet sync --recursive
clone_missing_submodules "."

## updating a submodule can bring in further submodules, so repeat until there are none left to clone
while true; do
    has_failed=false
    num_cloned=0
    ./tools/checkout_repo_defaults.sh || has_failed=true
    ./tools/update_repo_remotes.sh || has_failed=true
    git submodule --quiet sync --recursive
    clone_missing_submodules "."
    if [ "${num_cloned}" -eq 0 ]; then
        break
    fi
done

if [ "${has_failed}" = true ]; then
    echo "error: some repos could not be updated; see the failures above"
    exit 1
fi
echo "asgard and all of its submodules are up to date"
