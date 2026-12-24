# The SMS++ Project Wiki

![To boldly model (and solve) what no one has modeled (and solved) before](https://smspp.gitlab.io/smspp-project/SMSpp_logo_mid_noback.png)

This wiki contains additional information on the SMS++ project and core library.
For an overview and quick build/install instructions, see the
[SMS++ Project repository](https://gitlab.com/smspp/smspp-project).
See the [SMS++ API reference](https://smspp.gitlab.io/smspp-project) for the
documentation of the classes and methods of the SMS++ core library and all its
modules, and the [SMS++ User Manual](https://smspp.gitlab.io/smspp-project/manual/)
for a complete, narrative guide.

## Resources for users

- **[Getting started with SMS++](Getting-Started-with-SMS++)** — a hands-on
  introduction to building and solving your first model in C++.
- **[Using SMS++ from Python](Using-SMS++-from-Python)** — build and run SMS++
  models from Python with pySMSpp, or convert PyPSA energy-system networks with
  pypsa2smspp.
- **[Installation guide](Installing-SMS++)** — detailed instructions on how to
  install the SMS++ project and all its dependencies on Linux, macOS and Windows.
- **[Customize the configuration](Customize-the-Configuration)** — choose the
  build type, enable/disable modules and point external libraries to custom
  locations.
- **[Using SMS++ with vcpkg](Using-SMS++-with-vcpkg)** — pull SMS++ into your own
  project as a dependency through the SMS++ vcpkg registry.
- **[Troubleshooting](Troubleshooting)** — solutions to the most common build
  and configuration problems.

## Resources for developers

- **[Developer's Guide](SMS++-Project-Developer's-Guide)** — the submodule-based
  architecture, how to build for development and how to contribute.
- **[Creating a new module](Creating-a-new-module)** — bootstrap a new
  `Block`/`Solver` repository in the standard SMS++ layout from the
  [ModuleTemplate](https://gitlab.com/smspp-develop/moduletemplate) skeleton.
- **[Code style](Code-style)** — the layout of the C++ code and of the
  configurations, the scripts that put a file in it and how to bind them to
  the IDE.
- **[GitLab CI/CD guide](SMS++-GitLab-Guide)** — how the pipelines, the GitLab
  Pages docs and the GitHub mirror are organized.

Developers and maintainers should also read the
[CONTRIBUTING guide](https://gitlab.com/smspp/smspp-project/-/blob/develop/CONTRIBUTING.md)
in the project repository, which covers the merge-request workflow, the
Keep-a-Changelog format and semantic versioning.
