Every SMS++ module (a `:Block` and/or `:Solver` repository) shares the same
fixed layout: `include/` and `src/` for the classes, `cmake/` and a
`CMakeLists.txt` that work both standalone and under the umbrella project,
the hand-written `makefile`/`makefile-c`/`makefile-s`, a `test/` directory
wired into CTest, the GitLab and GitHub CI files, and the standard
boilerplate (`LICENSE`, `CONTRIBUTING.md`, `CHANGELOG.md`, `.gitignore`).

You do not have to reproduce any of this by hand: start from the
**[ModuleTemplate](https://gitlab.com/smspp-develop/moduletemplate)** repository,
which is a complete, compilable module skeleton with a bootstrap script; it
is kept in the private `smspp-develop` group of the SMS++ developers.

## Usage

```sh
git clone https://gitlab.com/smspp-develop/moduletemplate.git MyNewBlock
cd MyNewBlock
./init.sh --name MyNewBlock --author "Jane Doe"
```

`init.sh` renames the stub `TemplateBlock` class and every occurrence of the
module name in the build files, CI and docs, sets the make macro prefix used
by the makefiles (e.g. `BKBk` for BinaryKnapsackBlock), wires the declared
SMS++ module dependencies (`--deps MILPSolver,BundleSolver` adds the
`find_package()`/`target_link_libraries()` entries and computes the CI build
flags with their transitive closure), re-creates the git history on a
`develop` branch and, with `--umbrella <path>`, registers the module in the
umbrella project (the `BUILD_<module>` option, the subprojects block, the
`git submodule add` and the classes of the module in the map of the classes,
`SMS++/lib/smspp-classes.tsv`, written by `packaging/gen_class_map.py`). Run
`./init.sh --help` for all the options. A class added or removed later
reaches the map by itself: once the module is pinned in the umbrella, the
workflow `Class map` proposes the new map by a merge request of SMS++.

The generated module compiles and its smoke test passes as generated: put
your classes in `include/` and `src/` (extending the stub in place) and list
any new source file in `CMakeLists.txt` (`target_sources`) and in the
`makefile` (the `<prefix>OBJ`/`<prefix>H` macros).

## Conventions worth knowing

- The module library, CMake `project()` name, repository name and CTest label
  all coincide with the module directory name.
- The module CI (`.gitlab-ci.yml`) differs from the other modules' only in
  the one line of `-DBUILD_*` flags; the GitHub workflow is byte-identical in
  every module and derives those flags from the GitLab file.
- The per-module test carries the module name as its CTest **label**, so the
  CI test stage runs exactly the relevant tests with `ctest -L <module>`.
- New modules are usually incubated in the private development group and made
  public when they mature; ask the maintainers to create the repository and
  to hand you the permissions.

## Going public

A module incubated in the development group is registered in the project
proper only once it is moved to the public group. What has to be updated,
beyond the `git submodule add` and the `BUILD_<module>` option that
`init.sh --umbrella` writes:

- the umbrella `README.md`, in the list of Blocks or of Solvers;
- `doxygen/Doxyfile`, adding `<module>/include` to `INPUT`, so that the
  classes reach the API documentation;
- the `BUILD_*` table in `manual/guides/Customize-the-Configuration.md`
  and the module lists in the [Developer's Guide](SMS++-Project-Developer's-Guide);
- `manual/install/Building-the-dependencies.md`, but only if the module
  brings in an external dependency of its own, which its
  `tools/install_<what>.sh` and `.ps1` install and a record of
  `packages.tsv` names, with the module in its column `users`: `INSTALL.sh`
  and `INSTALL.ps1` then call that installer when the module is built,
  with nothing in them to change;
- the test suite in `tests/`, with its entry in `tests/CMakeLists.txt`, its
  label in `tests/cmake/TestLabels.cmake` and its description in
  `tests/README.md`;
- the GitHub mirror: a public repository under the mirror organization and a
  push mirror on the GitLab side, with `develop` and `master` protected on
  both;
- the project-level CI/CD variables, without which the pipeline stops before
  it compiles anything.

Once the module exists, the day-to-day workflow (feature branches, merge
requests, changelog and versioning) is the standard one described in the
[Developer's Guide](SMS++-Project-Developer's-Guide) and in
[CONTRIBUTING.md](https://gitlab.com/smspp/smspp-project/-/blob/develop/CONTRIBUTING.md).
