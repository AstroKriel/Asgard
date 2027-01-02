# Asgard (home to all of my science)

Asgard collects my repositories as Git submodules, so that one clone gives the whole workspace, and so that it is easy to see how the parts fit together. Some of them are private while the work in them is in progress: everyone can see that they exist, and only people with access can open them.

## Getting set up

### Cloning what is public

```bash
git clone --recurse-submodules https://github.com/AstroKriel/Asgard.git
cd Asgard
./tools/checkout_repo_defaults.sh
```

The submodules are fetched over the same protocol as Asgard itself, so to push over SSH, clone from `git@github.com:AstroKriel/Asgard.git` instead.

The private submodules are skipped, and their folders stay empty. Nothing else depends on those folders, so the rest works without them.

> **Note:** the clone ends with an error about `mimir/kriel-2026-quokka-mhd/paper` if you do not have access to that repository. By then, everything public has been cloned.

### Adding the private projects you have access to

The private submodules are marked `update = none` in `.gitmodules`, here and in `mimir/.gitmodules`. Fill each one that you have access to by its path, from the repository that lists it:

```bash
git submodule update --init --checkout <path>
git -C mimir submodule update --init --checkout <project>
```

Add `--recursive` if the project has submodules of its own. Then put the new folders on their branches:

```bash
./tools/checkout_repo_defaults.sh
```

If you are given access to another project later, run the same commands for its path. Once a folder is filled, the scripts below treat it like any other.

> **Note:** always name the path. Without one, Git tries every private submodule and stops at the first that you cannot access, which can leave the others cloned but with their files missing. To repair such a folder, run `git -C <path> checkout -f`.

## Bookmarks and pins

The `branch` setting of a submodule in `.gitmodules` says how it is used:

| | With a `branch` | Without a `branch` |
|---|---|---|
| Used as | a bookmark, which shows where the work is | a pin, which holds the version that other work relies on |
| `checkout_repo_defaults.sh` | switches to that branch | leaves it alone |
| `update_repo_remotes.sh` | pulls the latest commits | leaves it alone |
| `git_helpers record-submodules` | records the latest commit | leaves it alone |

The submodules of Asgard are bookmarks. Code that needs a package from one of them pins it in its own `pyproject.toml`, and does not read these folders. The submodules inside `ratatoskr` are pins, because its setup script runs code from them.

## Quick start

The scripts work on every submodule whose folder is filled, including the ones inside other submodules. Commands that change what Asgard records come from [`git_helpers`](https://github.com/AstroKriel/GitHelpers), which works in any repository; you do not need it to clone, update, or read.

### Getting the latest changes

```bash
./tools/update_repo_remotes.sh
```

If a repository cannot be updated, for example because local changes are in the way, the script says so and carries on with the rest.

### Seeing where everything is

```bash
./tools/show_repo_states.sh
```

This shows the branch and commit of each repository, and how many commits it is ahead of (`+`) or behind (`-`) its remote.

### Publishing your work

Commit in each submodule as usual, then record and push:

```bash
git_helpers record-submodules
./tools/push_repo_commits.sh
```

The first command commits the new position of every bookmark that moved, with a message that only gives hashes or a count, because these messages are public even when the submodule is private. The second pushes the innermost repositories first and Asgard last, and refuses to push a repository that points at a commit which is not on the remote yet.

### Moving a pin

Check out the version you want in the folder of the pin, then commit it in the repository that uses it, together with any change that the new version needs:

```bash
git -C <path> fetch
git -C <path> checkout <commit>
git add <path>
git commit
```

### Adding a submodule

```bash
git_helpers add-submodule --url <url> --name <path>
```

Add `--pinned` for a pin, and `--private` if the repository is private, so that a clone skips it.

### Making a project public or private

Change who can open the repository on GitHub, then mark it here, from the repository that lists it:

```bash
git_helpers mark-submodule-public <path>
git_helpers mark-submodule-private <path>
```

A clone from when the project was private keeps skipping it. Fill it there once, as in [Adding the private projects you have access to](#adding-the-private-projects-you-have-access-to).

## Project layout

```text
Asgard/  # project root
├── bragi/  # LaTeX writing templates
├── brokkr/  # Julia tools (private)
├── freyja/  # prototyping sandbox (private)
├── mimir/  # research projects
├── ratatoskr/  # tools for working on remote machines
├── sindri/  # Python workflows
└── tools/  # scripts for managing this repo
```

## License

This project is licensed under the MIT License; see the [LICENSE](./LICENSE) file for details.
