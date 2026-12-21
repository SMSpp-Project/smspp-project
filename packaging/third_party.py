#!/usr/bin/env python3
"""The sources of third parties that the build fetches, and their pins.

Usage: third_party.py DIR
       third_party.py check [--pbefs DIR]
       third_party.py bump DEP [REF] [--dry-run] [--pbefs DIR]

With a directory, it writes DIR/fastflow, the tree of FastFlow with its
LICENSE.MIT, DIR/record, the source file of RECORD and its LICENSE, and
DIR/pbefs and DIR/ads, the trees of PBeFS and ADS without what a build does
not use, each at the commit of modules.py and checked against its SHA-256.
The release tarball carries them in third-party/, where the CMakeLists.txt
of the umbrella finds them, so that a build of the tarball fetches nothing.

Every such source is pinned in one or more places (modules.py, the cmake/ of
the modules that fetch it, the vcpkg registry, the default of --version of
the installers in the tools/ of the modules), always at the same ref: the
latest release that works if there is one, otherwise a fixed commit, the
head of the default branch when the pin was last moved; deps() below lists
the places and says why each pin is what it is. `check` reads every place,
from the working trees of the umbrella and of its submodules, prints them
and exits with 1 if two places of one source disagree; it needs no network,
and the commit of ADS, which PBeFS pins, is read from a clone of PBeFS
(--pbefs, by default ../PBeFS next to the umbrella), or not at all. `bump`
moves every place of DEP to REF (a commit, branch or tag for a commit, a
version for a release), by default to the head of the default branch or to
the latest release (an archive with no repository, as those of SCIP, MOSEK
and Gurobi, only to the version given), recomputes the hashes (downloading
the archives), adds the new version of a vcpkg port to the versions of the
registry and rewrites the recipes [see gen_recipes.py]; moving PBeFS moves
ADS to the commit the new PBeFS pins. It commits nothing, and says which
repositories have to commit what it changed; --dry-run only says what it
would write, reading the refs (git ls-remote) and nothing else.
"""
import argparse
import hashlib
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
REG = "vcpkg-registry"
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True

from modules import ADS, FASTFLOW, PBEFS, RECORD  # noqa: E402

H40 = "([0-9a-f]{40})"


# --------------------------------------------------------------------------
# the places of a pin

class Place:
    """The fields of one file that pin a source: kind -> regexes, whose
    groups, joined, are the value of the field (a SHA-256 split over two
    string literals is two groups), the regexes taken only in the span of
    scope if it is given. The kinds are "ref" (the commit or the version),
    "sha256" and "sha512" of the archive, "sha256:<file>" of one file.
    With pad, the one group of a regex takes the padding of a column of a
    table too, which the value read leaves out and the value written keeps,
    so that the column stays aligned."""

    def __init__(self, path, fields, scope=None, optional=False, pad=False):
        self.path, self.fields, self.scope = path, fields, scope
        self.optional, self.pad = optional, pad

    def text(self):
        p = os.path.join(ROOT, self.path)
        if not os.path.exists(p):
            return None
        with open(p) as f:
            return f.read()

    def span(self, text):
        if self.scope is None:
            return 0, len(text)
        m = re.search(self.scope, text, re.S | re.M)
        return (m.start(), m.end()) if m else None

    def read(self):
        """{kind: (value, line)}, None if the file is not there; a field
        with no match, or with matches that differ, is an error."""
        text = self.text()
        if text is None:
            return None
        sp = self.span(text)
        if sp is None:
            raise LookupError("%s: no %s" % (self.path, self.scope))
        out = {}
        for kind, regexes in self.fields.items():
            for rx in regexes:
                ms = list(re.compile(rx, re.S | re.M).finditer(text, *sp))
                if not ms:
                    raise LookupError("%s: no match of %s" % (self.path, rx))
                for m in ms:
                    v = "".join(m.groups())
                    if self.pad:
                        v = v.rstrip()
                    line = text.count("\n", 0, m.start(1)) + 1
                    if kind in out and out[kind][0] != v:
                        raise LookupError("%s:%d: %s %s, not %s" % (
                            self.path, line, kind, v, out[kind][0]))
                    out.setdefault(kind, (v, line))
        return out

    def write(self, new):
        """The text with the fields of the kinds in new set to their new
        values, and [(line, kind, old, value)]."""
        text = self.text()
        a, b = self.span(text)
        changes = []
        for kind, regexes in self.fields.items():
            if kind not in new:
                continue
            for rx in regexes:
                def put(m):
                    s, pos, out, v = m.string, m.start(), "", new[kind]
                    if self.pad:
                        v = (v + " ").ljust(len(m.group(1)))
                    for g in range(1, len(m.groups()) + 1):
                        n = len(m.group(g)) if g < len(m.groups()) else None
                        out += s[pos:m.start(g)] + v[:n]
                        v, pos = v[n:] if n else "", m.end(g)
                    old = "".join(m.groups())
                    changes.append((text.count("\n", 0, a + m.start(1)) + 1,
                                    kind, old.rstrip() if self.pad else old,
                                    new[kind]))
                    return out + s[pos:m.end()]
                mid = re.sub(rx, put, text[a:b], flags=re.S | re.M)
                text, b = text[:a] + mid + text[b:], a + len(mid)
        return text, changes


class PBeFSPin:
    """The commit of ADS that PBeFS pins in its CMakeLists.txt at the commit
    of PBeFS in modules.py, read from a clone or a source tree of PBeFS;
    it is moved in PBeFS, never here."""

    path = "PBeFS/CMakeLists.txt"
    optional = True

    def __init__(self, tree):
        self.tree = tree

    def read(self):
        text = pbefs_cmakelists(self.tree, PBEFS["commit"])
        if text is None:
            return None
        m = re.search(r"^[a-z_]+\(PBEFS_ADS_COMMIT +([0-9a-f]+)$", text, re.M)
        if not m:
            raise LookupError("PBeFS %s pins no commit of ADS" %
                              PBEFS["commit"][:12])
        return {"ref": (m.group(1), text.count("\n", 0, m.start()) + 1)}


class Port:
    """A port of the vcpkg registry: its version and port-version in its
    vcpkg.json, in the baseline and on top of its versions, whose git-tree
    is that of the port in the working tree. With ref False, the version is
    not the one of the source (the port smspp, which carries FastFlow)."""

    optional = False

    def __init__(self, name, ref=True):
        self.name, self.ref = name, ref
        self.path = "%s/ports/%s" % (REG, name)

    def files(self):
        r = os.path.join(ROOT, REG)
        return (os.path.join(r, "ports", self.name, "vcpkg.json"),
                os.path.join(r, "versions", "baseline.json"),
                os.path.join(r, "versions", self.name[0] + "-",
                             self.name + ".json"))

    def read(self):
        port, base, db = self.files()
        if not os.path.exists(port):
            return None
        with open(port) as f:
            p = json.load(f)
        with open(base) as f:
            b = json.load(f)["default"][self.name]
        with open(db) as f:
            top = json.load(f)["versions"][0]
        here = (p["version"], p.get("port-version", 0))
        for what, v in (("the baseline", (b["baseline"],
                                          b.get("port-version", 0))),
                        ("the top of the versions",
                         (top["version"], top.get("port-version", 0)))):
            if v != here:
                raise LookupError("%s: %s#%d in vcpkg.json, %s#%d in %s" % (
                    self.path, here[0], here[1], v[0], v[1], what))
        tree = port_tree(self.name)
        if top["git-tree"] != tree:
            raise LookupError("%s: git-tree %s in the versions, the port is "
                              "%s (vcpkg x-add-version not run?)" % (
                                  self.path, top["git-tree"][:12], tree[:12]))
        return {"ref": (here[0], 0)} if self.ref else {}

    def version(self):
        with open(self.files()[0]) as f:
            return json.load(f)["version"]

    def refresh(self, version):
        """The port at version (a new release) or at the same version with
        the next port-version, added on top of its versions."""
        port, base, db = self.files()
        with open(port) as f:
            p = json.load(f)
        if version is None:
            p["port-version"] = p.get("port-version", 0) + 1
        else:
            p["version"] = version
            p.pop("port-version", None)
        dump(port, p)
        tree = port_tree(self.name)
        entry = {"version": p["version"]}
        if p.get("port-version"):
            entry["port-version"] = p["port-version"]
        entry["git-tree"] = tree
        with open(db) as f:
            d = json.load(f)
        d["versions"].insert(0, entry)
        dump(db, d)
        with open(base) as f:
            b = json.load(f)
        b["default"][self.name] = {"baseline": p["version"],
                                   "port-version": p.get("port-version", 0)}
        dump(base, b)
        return "%s#%d, git-tree %s" % (p["version"], p.get("port-version", 0),
                                       tree[:12])


def dump(path, data):
    with open(path, "w") as f:
        json.dump(data, f, indent=2)
        f.write("\n")


def git(*args, cwd=ROOT, env=None):
    return subprocess.run(["git", *args], cwd=cwd, env=env, check=True,
                          capture_output=True, text=True).stdout.strip()


def port_tree(name):
    """The git-tree of the port in the working tree of the registry, by an
    index of its own (that of the registry is not touched)."""
    reg = os.path.join(ROOT, REG)
    with tempfile.TemporaryDirectory() as tmp:
        env = dict(os.environ, GIT_INDEX_FILE=os.path.join(tmp, "index"))
        git("read-tree", "HEAD", cwd=reg, env=env)
        git("add", "-A", "ports/" + name, cwd=reg, env=env)
        return git("write-tree", "--prefix=ports/%s/" % name, cwd=reg, env=env)


def pbefs_cmakelists(tree, commit):
    """The CMakeLists.txt of PBeFS at commit, from a clone (tree a git
    repository with the commit) or a source tree, None if there is none."""
    if not tree or not os.path.isdir(tree):
        return None
    r = subprocess.run(["git", "-C", tree, "show", commit + ":CMakeLists.txt"],
                       capture_output=True, text=True)
    if r.returncode == 0:
        return r.stdout
    p = os.path.join(tree, "CMakeLists.txt")
    if not os.path.exists(os.path.join(tree, ".git")) and os.path.exists(p):
        with open(p) as f:
            return f.read()
    return None


def mod(name, fields):
    """The fields of the dictionary name of modules.py."""
    return Place("packaging/modules.py", fields,
                 scope=r"^%s = \{.*?^\}" % name)


SHA256 = r'"sha256": "([0-9a-f]{32})"\s*"([0-9a-f]{32})"'
VERSION = r'"version": "([^"]+)"'


def port(name, ref=None, readme=True):
    """The places of a port: its portfile, whose first download has the
    SHA512 (and the REF, if it is written there by ref), its versions and
    its row in the table of the README of the registry."""
    fields = {"sha512": [r"SHA512\s+([0-9a-f]{128})"]}
    if ref:
        fields["ref"] = [ref]
    out = [Place("%s/ports/%s/portfile.cmake" % (REG, name), fields,
                 scope=r"vcpkg_from_git(?:hub|lab)\(.*?\)"), Port(name)]
    if readme:
        out.append(Place(REG + "/README.md",
                         {"ref": [r"^\| %s +\| (\S+ +)\|" % re.escape(name)]},
                         pad=True))
    return out


def installer(module, script):
    return [sh(module, script),
            Place("%s/tools/%s.ps1" % (module, script),
                  {"ref": [r'\[string\]\$Version = "([^"]+)"']})]


def sh(module, script, fn=None, var=None):
    """The pin of the installer tools/<script>.sh of module: the default of
    its --version, in the function fn of a backend if given, or the variable
    var of fn, for a dependency that --version does not move."""
    rx = (r"\b%s=([^ \n]+)" % var if var else
          r"\$\{version:-([^}]+)\}" if fn else
          r"^version=\$\{version:-([^}]+)\}")
    return Place("%s/tools/%s.sh" % (module, script), {"ref": [rx]},
                 scope=r"^%s\(\) \{.*?^\}" % fn if fn else None)


def ps1(module, script, fn):
    """The pin of the function fn of the installer tools/<script>.ps1 of
    module: the default of its -Version."""
    return Place("%s/tools/%s.ps1" % (module, script),
                 {"ref": [r'\$Version \} else \{ "([^"]+)" \}']},
                 scope=r"^function %s\b.*?^\}" % fn)


def milp(fn, var=None):
    return sh("MILPSolver", "install_milp_backends", fn, var)


# --------------------------------------------------------------------------
# the sources: where they come from, why their pin is what it is, where it is

def deps(pbefs_tree=None):
    """name -> {host, repo, commit (the branch) or tag (the format of the tag
    of a version), why, places}."""
    D = {}
    D["fastflow"] = dict(
        host="github.com", repo="fastflow/fastflow", commit="master",
        why="a commit: the only release, 3.0.0, is of 2020",
        places=[
            Place("SMS++/cmake/FastFlow.cmake",
                  {"ref": [r"fastflow\.git.*?GIT_TAG " + H40]}),
            mod("FASTFLOW", {"ref": [r'"commit": "%s"' % H40,
                                     r'/archive/"\s*"%s\.tar\.gz"' % H40],
                             "sha256": [SHA256]}),
            Place(REG + "/ports/smspp/portfile.cmake",
                  {"ref": [r"REF " + H40],
                   "sha512": [r"SHA512 ([0-9a-f]{128})"]},
                  scope=r"vcpkg_from_github\(\s*OUT_SOURCE_PATH "
                        r"FASTFLOW_SOURCE_PATH.*?\)"),
            Port("smspp", ref=False)])
    D["record"] = dict(
        host="gitlab.com", repo="renanfernandofranco/record", commit="main",
        why="a commit: there is no tag",
        places=[sh("BinaryKnapsackBlock", "install_record"), mod("RECORD", {
            "ref": [r'"commit": "%s"' % H40, r'/raw/"\s*"%s/"' % H40],
            "sha256:source/RECORD.cpp":
                [r'"source/RECORD\.cpp":\s*"([0-9a-f]{64})"'],
            "sha256:LICENSE": [r'"LICENSE":\s*"([0-9a-f]{64})"']})])
    D["pbefs"] = dict(
        host="github.com", repo="dmeoli/PBeFS", commit="main",
        why="a commit: there is no release",
        places=[Place("%s/cmake/PBeFS.cmake" % m,
                      {"ref": [r"^set\(%s_PBEFS_COMMIT %s" % (p, H40)]})
                for m, p in (("BranchAndXSolver", "BXS"),
                             ("PlanningBlock", "PB"), ("UCBlock", "UCB"))]
        + [mod("PBEFS", {"ref": [r'"commit": "%s"' % H40,
                                 r'/archive/"\s*"%s\.tar\.gz"' % H40],
                         "sha256": [SHA256]})])
    D["ads"] = dict(
        host="github.com", repo="dmeoli/ADS", commit="main",
        why="the commit that PBeFS pins",
        places=[PBeFSPin(pbefs_tree),
                mod("ADS", {"ref": [r'"commit": "%s"' % H40,
                                    r'/archive/"\s*"%s\.tar\.gz"' % H40],
                            "sha256": [SHA256]})])
    D["stopt"] = dict(
        host="gitlab.com", repo="stochastic-control/StOpt", tag="v{}",
        why="the latest release",
        places=[mod("STOPT", {"ref": [VERSION, r'/archive/v([^/"]+)/"',
                                      r'"StOpt-v([^"]+)\.tar\.gz"'],
                              "sha256": [SHA256]}),
                sh("SDDPBlock", "install_stopt")]
        + port("stopt", ref=r"REF\s+v(\S+)"))
    D["ablemon"] = dict(
        host="github.com", repo="dmeoli/abLEMON", tag="{}",
        why="the latest release",
        places=[mod("ABLEMON", {"ref": [VERSION,
                                        r'refs/tags/"\s*"([^"]+)\.tar\.gz"'],
                                "sha256": [SHA256]}),
                sh("MCFLemonSolver", "install_ablemon")] + port("ablemon"))
    D["netcdf-cxx4"] = dict(
        host="github.com", repo="Unidata/netcdf-cxx4", tag="v{}",
        why="the latest release",
        places=[mod("NETCDF_CXX4", {
            "ref": [VERSION, r'refs/tags/"\s*"v([^"]+)\.tar\.gz"'],
            "sha256": [SHA256]})])
    for name, repo, tag, inst in (
            ("cadical", "arminbiere/cadical", "rel-{}",
             sh("SATBlock", "install_sat_solvers", "install_cadical")),
            ("daqp", "darnstrom/daqp", "v{}", milp("install_daqp")),
            ("piqp", "PREDICT-EPFL/piqp", "v{}", milp("install_piqp")),
            ("qpmad", "asherikov/qpmad", "{}", milp("install_qpmad")),
            ("quadprog", "quadprog/quadprog", "v{}",
             milp("install_quadprog")),
            ("lemon-ng", "dmeoli/abLEMON", "{}", None)):
        D[name] = dict(host="github.com", repo=repo, tag=tag,
                       why="the latest release when last moved (vcpkg%s)" %
                           (", installer" if inst else " only"),
                       places=port(name, readme=name != "lemon-ng")
                       + ([inst] if inst else []))
    # the sources that only the installers of the modules fetch
    for name, host, repo, tag, places in (
            ("minisat", "github.com", "stp/minisat", "releases/{}",
             [sh("SATBlock", "install_sat_solvers", "install_minisat")]),
            ("highs", "github.com", "ERGO-Code/HiGHS", "v{}",
             [milp("install_highs"),
              Place("vcpkg.json", {"ref": [r'"name": "highs",\s*'
                                           r'"version": "([^"]+)"']})]),
            ("pips-ipmpp", "gitlab.com", "pips-ipmpp/pips-ipmpp", "v{}",
             [milp("install_pips")]),
            ("papilo", "github.com", "scipopt/papilo", "v{}",
             [milp("install_scip", "papilo")]),
            ("qpoases", "github.com", "coin-or/qpOASES", "releases/{}",
             [milp("install_qpoases")]),
            ("proxsuite", "github.com", "Simple-Robotics/proxsuite", "v{}",
             [milp("install_proxsuite")]),
            ("osqp", "github.com", "osqp/osqp", "v{}",
             [milp("install_osqp")]),
            ("blasfeo", "github.com", "giaf/blasfeo", "{}",
             [milp("install_hpipm", "blasfeo")]),
            ("hpipm", "github.com", "giaf/hpipm", "{}",
             [milp("install_hpipm")]),
            ("permon", "github.com", "permon/permon", "v{}",
             [milp("install_permon")]),
            ("clarabel", "github.com", "oxfordcontrol/Clarabel.cpp", "v{}",
             [milp("install_clarabel"), ps1("MILPSolver",
                                            "install_milp_backends",
                                            "Install-Clarabel")])):
        D[name] = dict(host=host, repo=repo, tag=tag, places=places,
                       why="the latest release when last moved (installer)")
    for name in ("daqp", "piqp"):
        D[name]["why"] = "the latest release (vcpkg, installer)"
    D["highs"]["why"] = ("the release of the override of vcpkg.json, on which "
                         "the tests of MILPSolver run on Windows")
    D["petsc"] = dict(
        host="gitlab.com", repo="petsc/petsc", tag="v{}",
        why="the latest release of the minor version of PERMON (installer)",
        places=[milp("install_permon", "petsc")])
    # archives of a fixed version, with no repository to read the latest
    # from: bump moves them only to the version it is given
    for name, ps in (("scip", "Install-SCIP"), ("mosek", "Install-MOSEK"),
                     ("gurobi", "Install-Gurobi")):
        D[name] = dict(
            host=None, why="a fixed version (installer)",
            places=[milp("install_" + name),
                    ps1("MILPSolver", "install_milp_backends", ps)])
    D["minizinc"] = dict(
        host="github.com", repo="MiniZinc/MiniZincIDE", tag="{}",
        why="the latest release (installer of CSPBlock)",
        places=installer("CSPBlock", "install_flatzinc_backends"))
    D["fast-downward"] = dict(
        host="github.com", repo="aibasel/downward", tag="{}",
        version=r"release-\d+(?:\.\d+)+",
        why="the latest release (installer of PlanningBlock)",
        places=installer("PlanningBlock", "install_fast_downward"))
    return D


# --------------------------------------------------------------------------
# check

def default_pbefs():
    p = os.path.join(os.path.dirname(ROOT), "PBeFS")
    return p if os.path.isdir(p) else None


def short(v):
    """A commit or a hash cut to 12 digits, a version whole."""
    return v[:12] if re.fullmatch("[0-9a-f]{40,}", v) else v


def read_dep(dep, missing_ok=False):
    """[(place, {kind: (value, line)} or None)] and the errors."""
    rows, errors = [], []
    for pl in dep["places"]:
        try:
            got = pl.read()
        except LookupError as e:
            errors.append(str(e))
            got = {}
        if got is None and not (pl.optional or missing_ok):
            errors.append("%s: not there (submodule not checked out?)" %
                          pl.path)
        rows.append((pl, got))
    for kind in sorted({k for _, g in rows if g for k in g}):
        vals = {g[kind][0] for _, g in rows if g and kind in g}
        if len(vals) > 1:
            errors.append("%s differs: %s" % (kind, ", ".join(sorted(
                "%s at %s%s" % (short(g[kind][0]), pl.path,
                                ":%d" % g[kind][1] if g[kind][1] else "")
                for pl, g in rows if g and kind in g))))
    return rows, errors


def agree(names, pbefs_tree=None, missing_ok=False):
    """Exits, saying where, if the places of the sources disagree (the
    versions of the vcpkg ports aside)."""
    D = deps(pbefs_tree)
    for n in names:
        dep = dict(D[n], places=[pl for pl in D[n]["places"]
                                 if not isinstance(pl, Port)])
        errors = read_dep(dep, missing_ok)[1]
        if errors:
            sys.exit("third_party.py: %s: %s" % (n, "; ".join(errors)))


def check(a):
    D = deps(a.pbefs or default_pbefs())
    bad = []
    print("%-14s %-15s %s" % ("source", "pin", "place"))
    for name, dep in D.items():
        rows, errors = read_dep(dep)
        print("%-14s %s" % (name, dep["why"]))
        for pl, got in rows:
            if got is None:
                print("%-14s %-15s %s (not read)" % ("", "-", pl.path))
                continue
            ref = got.get("ref", ("", 0))
            hashes = ", ".join("%s %s" % (k, v[0][:8])
                               for k, v in sorted(got.items()) if k != "ref")
            if isinstance(pl, Port):
                hashes = "vcpkg.json, baseline, versions, git-tree"
            print("%-14s %-15s %s%s%s" % (
                "", short(ref[0]) or "-", pl.path,
                ":%d" % ref[1] if ref[1] else "",
                " (%s)" % hashes if hashes else ""))
        for e in errors:
            print("%-14s !! %s" % ("", e))
        bad += errors
    if bad:
        print("\n%d problem(s)" % len(bad))
        sys.exit(1)
    print("\nevery source is pinned at the same ref in all its places")


# --------------------------------------------------------------------------
# bump

def ls_remote(dep, *args):
    url = "https://%s/%s.git" % (dep["host"], dep["repo"])
    out = git("ls-remote", *[x for x in args if x.startswith("-")], url,
              *[x for x in args if not x.startswith("-")])
    return [ln.split("\t") for ln in out.splitlines() if ln]


def resolve(name, dep, ref, pbefs_tree):
    """The new ref of dep: a commit or a version."""
    if dep["host"] is None:
        if not ref:
            sys.exit("third_party.py: %s has no repository to read its "
                     "latest version from: give the version" % name)
        return ref
    if name == "ads":
        pinned = ads_of_pbefs(PBEFS["commit"], pbefs_tree, network=True)
        if ref and ref != pinned:
            sys.exit("third_party.py: PBeFS %s pins ADS %s: move the pin of "
                     "PBeFS first" % (PBEFS["commit"][:12], pinned))
        return pinned
    if "commit" in dep:
        if ref and re.fullmatch("[0-9a-f]{40}", ref):
            return ref
        want = ref or "refs/heads/" + dep["commit"]
        got = {r: s for s, r in ls_remote(dep, want)}
        for r in (want + "^{}", want, "refs/tags/%s^{}" % want,
                  "refs/tags/" + want, "refs/heads/" + want):
            if r in got:
                return got[r]
        sys.exit("third_party.py: no %s in %s" % (want, dep["repo"]))
    vrx = dep.get("version", r"\d+(?:\.\d+)+")
    pre, post = dep["tag"].split("{}")
    tags = {}
    for _, r in ls_remote(dep, "--tags"):
        t = r[len("refs/tags/"):]
        if t.endswith("^{}") or not (t.startswith(pre) and t.endswith(post)):
            continue
        v = t[len(pre):len(t) - len(post) if post else None]
        if re.fullmatch(vrx, v):
            tags[v] = t
    if ref:
        if ref not in tags:
            sys.exit("third_party.py: no tag %s in %s" % (
                dep["tag"].format(ref), dep["repo"]))
        return ref
    return max(tags, key=lambda v: [int(x) for x in re.findall(r"\d+", v)])


def ads_of_pbefs(commit, pbefs_tree, network):
    text = pbefs_cmakelists(pbefs_tree, commit)
    if text is None and network:
        url = ("https://raw.githubusercontent.com/dmeoli/PBeFS/%s/"
               "CMakeLists.txt" % commit)
        with urllib.request.urlopen(url) as r:
            text = r.read().decode()
    if text is None:
        return None
    m = re.search(r"^[a-z_]+\(PBEFS_ADS_COMMIT +([0-9a-f]+)$", text, re.M)
    return m.group(1) if m else None


def archive(dep, ref):
    t = ref if "commit" in dep else dep["tag"].format(ref)
    if dep["host"] == "github.com":
        return "https://github.com/%s/archive/%s.tar.gz" % (dep["repo"], t)
    return "https://gitlab.com/%s/-/archive/%s/%s-%s.tar.gz" % (
        dep["repo"], t, dep["repo"].split("/")[1], t)


def hashes(dep, ref, kinds, dry):
    """kind -> the new hash, or what it would be computed from."""
    out, data = {}, None
    for k in sorted(kinds):
        if k.startswith("sha256:"):
            url = "https://%s/%s/-/raw/%s/%s" % (dep["host"], dep["repo"],
                                                 ref, k[7:])
            out[k] = "<sha256 of %s>" % url if dry else hashlib.sha256(
                download(url)).hexdigest()
        elif k in ("sha256", "sha512"):
            url = archive(dep, ref)
            if dry:
                out[k] = "<%s of %s>" % (k, url)
                continue
            if data is None:
                data = download(url)
            out[k] = hashlib.new(k, data).hexdigest()
    return out


def download(url):
    with urllib.request.urlopen(url) as r:
        return r.read()


def bump(a):
    ptree = a.pbefs or default_pbefs()
    D = deps(ptree)
    if a.dep not in D:
        sys.exit("third_party.py: no source %s; the sources are %s" % (
            a.dep, ", ".join(D)))
    todo = [(a.dep, resolve(a.dep, D[a.dep], a.ref, ptree))]
    if a.dep == "pbefs":
        ads = ads_of_pbefs(todo[0][1], ptree, network=not a.dry_run)
        todo.append(("ads", ads))
    written, ports, gen = set(), [], False
    for name, ref in todo:
        dep = D[name]
        print("%s -> %s" % (name, ref or "the ADS that PBeFS %s pins "
                            "(read when not --dry-run)" % todo[0][1][:12]))
        if ref is None:
            continue
        have = {pl.version() if isinstance(pl, Port) else
                (pl.read() or {}).get("ref", (None,))[0]
                for pl in dep["places"]
                if not isinstance(pl, Port) or pl.ref} - {None}
        if have == {ref}:
            print("  every place is already there")
            continue
        kinds = {k for pl in dep["places"] if isinstance(pl, Place)
                 for k in pl.fields if k != "ref"}
        new = dict(hashes(dep, ref, kinds, a.dry_run), ref=ref)
        for pl in dep["places"]:
            if isinstance(pl, Port):
                ports.append((pl, ref if pl.ref else None))
                continue
            if not isinstance(pl, Place):
                continue
            cur = pl.read()
            if cur is None and not pl.optional:
                sys.exit("third_party.py: %s is not there" % pl.path)
            if cur is None or cur.get("ref", (None,))[0] == ref:
                continue
            text, changes = pl.write(new)
            for line, kind, old, v in changes:
                if old != v:
                    print("  %s:%d %s %s -> %s" % (pl.path, line, kind,
                                                   old[:12], v))
            if any(old != v for _, _, old, v in changes):
                written.add(pl.path)
                gen |= pl.path == "packaging/modules.py"
                if not a.dry_run:
                    with open(os.path.join(ROOT, pl.path), "w") as f:
                        f.write(text)
    for pl, version in ports:
        if pl.version() == version:
            continue
        what = ("version %s" % version if version else "next port-version")
        if a.dry_run:
            print("  %s: would take the %s, on top of its versions" % (
                pl.path, what))
        else:
            print("  %s: %s" % (pl.path, pl.refresh(version)))
        written.add(pl.path)
    if gen:
        if a.dry_run:
            print("  would run packaging/gen_recipes.py")
        else:
            sys.stdout.flush()
            subprocess.run([sys.executable,
                            os.path.join(HERE, "gen_recipes.py")], check=True)
        written.add("packaging/ (the recipes)")
    repos = {}
    for p in written:
        try:
            top = git("rev-parse", "--show-toplevel",
                      cwd=os.path.join(ROOT, p.split("/")[0]))
        except (OSError, subprocess.CalledProcessError):
            top = ROOT
        repos.setdefault(os.path.relpath(top, ROOT), set()).add(p)
    if not repos:
        print("nothing to move: every place is already there")
        return
    print("to commit (nothing is committed here)%s:" % (
        ", were it not --dry-run" if a.dry_run else ""))
    for r in sorted(repos):
        print("  %s: %s" % ("umbrella" if r == "." else r,
                            ", ".join(sorted(repos[r]))))


# --------------------------------------------------------------------------
# the trees of the release tarball

def fetch(url, sha256):
    data = download(url)
    got = hashlib.sha256(data).hexdigest()
    if got != sha256:
        sys.exit("third_party.py: %s has SHA-256 %s, not %s" %
                 (url, got, sha256))
    return data


def tree(dep, name, out):
    """The archive of the commit of dep, whose only top directory is
    <name>-<commit>, in out/<name lowercase> without dep["drop"]."""
    data = fetch(dep["url"], dep["sha256"])
    with tarfile.open(fileobj=io.BytesIO(data), mode="r:gz") as tar:
        tar.extractall(out, filter="data")
    dst = os.path.join(out, name.lower())
    shutil.rmtree(dst, ignore_errors=True)
    os.rename(os.path.join(out, name + "-" + dep["commit"]), dst)
    for d in dep.get("drop", []):
        shutil.rmtree(os.path.join(dst, d), ignore_errors=True)
    return dst


def third_party(out):
    os.makedirs(out, exist_ok=True)
    # the places of FastFlow, RECORD and PBeFS that are there agree
    agree(["fastflow", "record", "pbefs"], missing_ok=True)

    # FastFlow: the archive of the commit, whose only top directory is
    # fastflow-<commit>, renamed fastflow
    tree(FASTFLOW, "fastflow", out)

    # PBeFS, and ADS at the commit that it pins
    pbefs = tree(PBEFS, "PBeFS", out)
    agree(["ads"], pbefs_tree=pbefs)
    tree(ADS, "ADS", out)

    # RECORD: its source file and its LICENSE
    for name, sha256 in RECORD["files"].items():
        path = os.path.join(out, "record", name)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "wb") as f:
            f.write(fetch(RECORD["url"] + name, sha256))


def main():
    if len(sys.argv) == 2 and sys.argv[1] not in ("check", "bump", "-h",
                                                  "--help"):
        return third_party(sys.argv[1])
    ap = argparse.ArgumentParser(
        description=__doc__.split("\n")[0],
        usage=__doc__.split("\n\n")[1][len("Usage: "):].replace(
            "       ", "  "))
    sub = ap.add_subparsers(dest="cmd", required=True)
    c = sub.add_parser("check")
    c.add_argument("--pbefs", help="a clone of PBeFS")
    b = sub.add_parser("bump")
    b.add_argument("dep")
    b.add_argument("ref", nargs="?")
    b.add_argument("--dry-run", action="store_true")
    b.add_argument("--pbefs", help="a clone of PBeFS")
    a = ap.parse_args()
    try:
        (check if a.cmd == "check" else bump)(a)
    except LookupError as e:
        sys.exit("third_party.py: %s" % e)


if __name__ == "__main__":
    main()
