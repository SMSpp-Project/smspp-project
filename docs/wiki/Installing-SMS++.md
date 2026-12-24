How to install SMS++ depends on its version, so the installation guide is
part of the documentation of each release, one section per channel, and it
is also appendix E of the User Manual of that release:

- [the guide of the development version](https://smspp.gitlab.io/smspp-project/latest/manual/chapters/E-installing.html)
  (`develop`), with
  [Building the dependencies](https://smspp.gitlab.io/smspp-project/latest/manual/install/Building-the-dependencies.html)
  for a build by hand;
- the guide of each release, from the list of [Releases](Releases).

The channels are:

| Channel | Platforms |
|---------|-----------|
| the source tree, by CMake or by the makefiles | Linux, macOS, Windows |
| `INSTALL.sh` | Debian, Ubuntu and their derivatives, macOS |
| `INSTALL.ps1` | Windows |
| the [PPA](https://launchpad.net/~smspp-project/+archive/ubuntu/smspp) | Ubuntu |
| [conda-forge](https://anaconda.org/conda-forge/smspp-project) | Linux, macOS, Windows |
| the [Homebrew tap](https://github.com/SMSpp-Project/homebrew-smspp) | macOS, Linux |
| the [vcpkg registry](https://gitlab.com/smspp/vcpkg-registry) | Linux, macOS, Windows |
| Conan, Spack, Nix, the AUR, MSYS2, xmake | the recipes of `packaging/` in the umbrella |
