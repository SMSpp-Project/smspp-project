SMS++ is developed on [GitLab](https://gitlab.com/smspp), where every module is
its own repository and the [SMS++ Project](https://gitlab.com/smspp/smspp-project)
umbrella ties them together as git submodules. This page explains how the
GitLab CI/CD pipelines are organized. For the contribution workflow see the
[Developer's Guide](SMS++-Project-Developer's-Guide) and `CONTRIBUTING.md`.

[[_TOC_]]

## Per-module pipelines

Each module ships a `.gitlab-ci.yml` with three stages — `build`, `test`,
`deploy` — that run on the `develop` branch and on tags, and only when relevant
files change (`cmake/`, `include/`, `src/`, `test/`, `tools/`, `CMakeLists.txt`):

- **build** — clones the umbrella, configures it with the module's
  `BUILD_<Module>=ON` flag and builds/installs it;
- **test** — runs `ctest` on the resulting build;
- **deploy** — on tags, packages the build with CPack.

Cloning the private build image and the umbrella uses the `SMSPP_DEPLOY_KEY`
CI/CD variable (an SSH deploy key).

New modules do not write this file by hand: the
[ModuleTemplate](https://gitlab.com/smspp-develop/moduletemplate) skeleton ships it
ready-made, with the `-DBUILD_*` flags line as the only per-module bit (see
[Creating a new module](Creating-a-new-module)).

## Umbrella pipeline

The umbrella `.gitlab-ci.yml` adds these project-level jobs:

- **pages** — builds the Doxygen [API reference](https://smspp.gitlab.io/smspp-project/latest/),
  the MkDocs [User Manual](https://smspp.gitlab.io/smspp-project/latest/manual/)
  and the Sphinx reference of a version, into `/latest/` on `develop` (on each
  push that changes `manual/`, by hand otherwise) and into `/<version>/` on a
  tag, and publishes them to GitLab Pages with those of the other versions,
  which the generic package `smspp-docs` keeps (`ci/docs-versions`); an old
  address without the version goes to `/latest/`;
- **wiki** — publishes the pages of `docs/wiki` to the wiki of the project on
  each push to `develop` that changes them, with the token of the
  `WIKI_PUSH_TOKEN` variable, and stops if the wiki holds a change that
  `docs/wiki` has not (a page edited from the browser);
- **wiki-check** — `ci/guide-check check`: the options of the installation
  scripts against the table of [Installing SMS++](https://smspp.gitlab.io/smspp-project/latest/manual/chapters/E-installing.html), the
  command blocks that the CI runs, and the links between the pages;
- **release_job** — on tags, assembles a source archive of the whole project
  (submodules included) and publishes a GitLab Release, using `glab` and the
  `ANTONIO_PERSONAL_ACCESS_TOKEN` variable.
- **packaging** — the jobs `packaging:*`, which build the package recipes
  of `packaging/` and the smspp port of the vcpkg registry from the tarball
  of the commit, made as the release job makes it: Spack, Conan, Nix, the
  AUR, xmake and vcpkg on Linux and the Homebrew formula of the tap on
  macOS, each with UCBlock, MILPSolver and MCFClassSolver, a small consumer
  that makes a `UCBlock` and a `HiGHSMILPSolver` by the factories, and the
  Unit Commitment tool solving its example with HiGHS. Since the builds are
  long, the jobs run only when a push or a merge request touches
  `packaging/`, the `CMakeLists.txt` of the umbrella or the gitlink of
  `vcpkg-registry`, and in a pipeline run with the variable `PACKAGING` set
  to `1` (Build > Pipelines > Run pipeline, or a schedule); the details are
  in the `README.md` of `packaging/`. The jobs of Spack and Conan install
  by the commands of their sections of [Installing SMS++](https://smspp.gitlab.io/smspp-project/latest/manual/chapters/E-installing.html),
  as `ci/guide-check script` writes them.

## Mirroring to GitHub

The project is mirrored read-only to the
[SMSpp-Project](https://github.com/SMSpp-Project) organization on GitHub for
visibility; GitLab stays the single source of truth, so issues and merge
requests go on GitLab.

Every project of the GitLab `smspp` group has a native push mirror (Settings >
Repository > Mirroring repositories) to the GitHub repository of the same
name, which receives every branch and tag at each push, with no CI job
involved. The script `mirror-to-github` of the umbrella creates the GitHub
repositories and the push mirrors that are missing (it skips the archived
projects, `pysmspp`, itself a mirror of the GitHub-hosted pySMSpp, and
`moduletemplate`) and copies the project wiki, which the push mirror does not
cover, into the Wiki tab of the GitHub umbrella. Two workflows of the GitHub
umbrella run it: `Mirror reconcile` once a day, so that a new project of the
group shows up on GitHub by itself, and `Wiki sync` every hour, on the wiki
alone. Both read the repository secrets `GITLAB_TOKEN` (a GitLab token with
the `api` scope, which expires within a year) and `MIRROR_PAT` (a GitHub
token with the `repo` and `workflow` scopes); after the job `wiki` has
published, `gh workflow run "Wiki sync" -R SMSpp-Project/smspp-project`
copies it at once.

The workflow `Platforms` of the GitHub umbrella runs the commands of
[Installing SMS++](https://smspp.gitlab.io/smspp-project/latest/manual/chapters/E-installing.html) for `INSTALL.sh`, `INSTALL.ps1`, the
PPA, conda-forge and Homebrew, and `ci/guide-check check`, every night.

When the group variable `CI_ON_GITHUB` is `1`, GitLab creates no pipeline
(`ci/workflow.yml`, which `ci/changelog.yml` brings into every module, and
the `workflow` of the umbrella) and the CI runs only on GitHub: every job
of `ci.yml` in the modules and of `Platforms`, `Batteries` and `Docker
image` in the umbrella calls the action `.github/actions/gitlab-status` of
the umbrella as its first and its last step, which posts on the same commit
of GitLab a status named after the workflow and the job, running and then
success, failed or canceled, linked to the run. It reads the organization
secret `GITLAB_STATUS_TOKEN`, a GitLab token with the `api` scope and at
least the Developer role on the projects, and posts nothing without it.

## CI/CD variables

| Variable                      | Scope   | Used by |
| ----------------------------- | ------- | ------- |
| `SMSPP_DEPLOY_KEY`            | group   | cloning the umbrella in module builds |
| `ANTONIO_PERSONAL_ACCESS_TOKEN` | group | `release_job` (GitLab releases via `glab`) |
| `PACKAGING`                   | pipeline | set to `1` when running a pipeline by hand, it runs the `packaging:*` jobs |
| `CI_ON_GITHUB`                | group   | set to `1`, no pipeline runs on GitLab and the jobs of GitHub post their state on the commits; a pipeline run by hand with it at `0` runs anyway |
| `WIKI_PUSH_TOKEN`             | project | `wiki` (a token with `write_repository` that pushes to the wiki) |

> **Note:** SMS++ support for GitLab CI/CD has historically been uneven across
> modules, and the `build`/`test` coverage of some of them is still a work in
> progress.
