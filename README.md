# Asgard (home to all of my science)

## Getting set up

Asgard uses recursive Git submodules. Clone it and its submodules in one shot:

```bash
git clone --recurse-submodules git@github.com:AstroKriel/Asgard.git
cd Asgard
```

If, by mistake, you cloned without passing `--recurse-submodules`, then initialise and fetch the latest submodule changes using:

```bash
git submodule update --init --recursive
```

After cloning, submodules are left in a detached HEAD state. Run the update script once to put each of them on its default branch:

```bash
./update_local_copy.sh
```

## Keeping everything up to date

See what is uncommitted or unpushed, in Asgard and in every submodule:

```bash
./show_unsaved_work.sh
```

Then update everything:

```bash
./update_local_copy.sh
```

This pulls Asgard, picks up changed submodule addresses, clones submodules that are missing, and brings every submodule to the latest commit of its default branch. A submodule on a feature branch is switched to its default branch, and the feature branch is kept. Uncommitted files stay as they are. If a repo cannot be updated, the others still are, and the script lists it at the end.

The update stops before changing anything if a submodule has commits that are on no branch, because switching branches would leave them behind.

> **Note:** afterwards, `git status` can list submodules as modified. They are on newer commits than the ones Asgard records.

To push all unpushed commits across every submodule and the root repo, run:

```bash
./tools/push_repo_commits.sh
```

Submodules are pushed before the root so that no parent pointer ever references a commit that has not yet been pushed to the remote.

The update script is built from the tools under `tools/`, which can also be run on their own:

| Script | Purpose |
|---|---|
| `show_repo_states.sh` | Shows the current branch and commit for every repo and submodule, or flags if it is in a detached HEAD state |
| `checkout_repo_defaults.sh` | Checks every submodule out onto its remote default branch |
| `update_repo_remotes.sh` | Pulls in the latest remote commits for Asgard and every submodule |
| `push_repo_commits.sh` | Pushes all unpushed commits in every submodule and the root repo |

## Project layout

```text
Asgard/  # project root
├── bragi/  # LaTeX writing templates
├── brokkr/  # Julia tools
├── freyja/  # prototyping sandbox
├── mimir/  # research projects
├── ratatoskr/  # tools for working on remote machines
├── sindri/  # Python workflows
├── tools/  # scripts for managing this repo
├── show_unsaved_work.sh  # lists uncommitted and unpushed work
└── update_local_copy.sh  # updates Asgard and every submodule
```

## License

This project is licensed under the MIT License; see the [LICENSE](./LICENSE) file for details.
