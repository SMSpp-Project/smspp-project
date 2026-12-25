# The SMS++ Project Wiki

![To boldly model (and solve) what no one has modeled (and solved) before](https://smspp.gitlab.io/smspp-project/latest/SMSpp_logo_mid_noback.png)

This wiki holds what does not change from one version of SMS++ to the next:
the conventions of the development, the process of the merge requests and of
the releases, and the list of the releases. For an overview and quick
build/install instructions, see the
[SMS++ Project repository](https://gitlab.com/smspp/smspp-project).
The documentation of each version (the
[API reference](https://smspp.gitlab.io/smspp-project/latest/), the
[User Manual](https://smspp.gitlab.io/smspp-project/latest/manual/) with its installation guide, and the guides
below) is published at `https://smspp.gitlab.io/smspp-project/<version>/`;
`latest` is the development version, and [Releases](Releases) lists the
others.

## Resources for users

- **[Installing SMS++](Installing-SMS++)** — the channels, and the guide of
  each version.
- **[Getting started with SMS++](https://smspp.gitlab.io/smspp-project/latest/manual/guides/Getting-Started-with-SMS++.html)** —
  a hands-on introduction to building and solving your first model in C++.
- **[Using SMS++ from Python](https://smspp.gitlab.io/smspp-project/latest/manual/guides/Using-SMS++-from-Python.html)** —
  build and run SMS++ models from Python with pySMSpp, or convert PyPSA
  energy-system networks with pypsa2smspp.
- **[Customize the configuration](https://smspp.gitlab.io/smspp-project/latest/manual/guides/Customize-the-Configuration.html)** —
  choose the build type, enable/disable modules and point external libraries
  to custom locations.
- **[Using SMS++ with vcpkg](https://smspp.gitlab.io/smspp-project/latest/manual/guides/Using-SMS++-with-vcpkg.html)** —
  pull SMS++ into your own project as a dependency through the SMS++ vcpkg
  registry.
- **[Troubleshooting](Troubleshooting)** — where the solutions to the common
  problems are, and how to ask.
- **[Releases](Releases)** and **[Roadmap](Roadmap)**.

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

The sources of these pages are in
[`docs/wiki`](https://gitlab.com/smspp/smspp-project/-/tree/develop/docs/wiki)
of the umbrella, from which the CI publishes them here, and those of the
guides are in `manual/`: a page is changed there, by a merge request, and
never from this wiki.

Developers and maintainers should also read the
[CONTRIBUTING guide](https://gitlab.com/smspp/smspp-project/-/blob/develop/CONTRIBUTING.md)
in the project repository, which covers the merge-request workflow, the
Keep-a-Changelog format and semantic versioning.
