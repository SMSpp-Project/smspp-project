# abLEMON, the fork of LEMON that MCFLemonSolver of SMS++ needs, which the
# builtin repository of Spack does not carry.

from spack_repo.builtin.build_systems.cmake import CMakePackage

from spack.package import *


class Ablemon(CMakePackage):
    """abLEMON: a maintained fork of LEMON, a C++ library of graphs and of
    network optimization."""

    homepage = "https://github.com/dmeoli/abLEMON"
    url = ("https://github.com/dmeoli/abLEMON/archive/refs/tags/"
           "1.9.0.tar.gz")

    license("BSL-1.0 AND BSD-3-Clause")

    # BEGIN of the table written by gen_recipes.py
    version(
        '1.10.0',
        sha256='3cd8716e69fd3d652a625762176633f4'
        '3e0edd949c849bcb63002c2c0255cdeb',
    )
    # END of the table written by gen_recipes.py

    depends_on("c", type="build")
    depends_on("cxx", type="build")
    depends_on("cmake@3.19:", type="build")

    @property
    def libs(self):
        # the library is libemon, which the Find module of LEMON takes for
        # lemon if it is told
        return find_libraries("libemon", self.prefix, shared=True,
                              recursive=True)

    def cmake_args(self):
        # the LP and MIP backends of LEMON are left out
        return [self.define("BUILD_SHARED_LIBS", True),
                self.define("LEMON_VERSION", str(self.version))] + \
            [self.define(f"LEMON_BUILD_{o}", False)
             for o in ("TESTS", "DEMOS", "TOOLS", "DOC")] + \
            [self.define(f"LEMON_ENABLE_{o}", False)
             for o in ("GLPK", "ILOG", "COIN", "SOPLEX")]
