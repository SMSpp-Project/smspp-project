#!/usr/bin/env python3
"""Writes the map of the classes of the modules, SMS++/lib/smspp-classes.tsv.

It also copies in SMS++/lib deps.tsv, packages.tsv and toolchains.tsv, which
the core installs next to the map for the installers of the modules, and
channels.tsv, which says what gets a module in each channel of the core.

The map tells the core which module has a class that its factories do not
hold, so that it can say how to get it [see SMSpp_resolve_class() in
SMS++/include/SMSFactory.h]. It is written out of the sources of the
umbrella: the classes are the names that the src/ of each module registers
in the factories (SMSpp_insert_in_factory_cpp_*, also through a macro of the
file, or SMSpp_record_class() for a class registered by hand, e.g., in two
factories, only where the #ifdef of a macro that the CMakeLists.txt of the
module defines keeps it), the target of a class is the backend of
SMSppModule.cmake that its source goes in (or the library that the
CMakeLists.txt of the module gives it), its externals are those that
packaging/modules.py requires for the module and the records of
packages.tsv that the conditions of its backend or of its source name, the
modules it needs those of SMSPP_MODULE_DEPENDENCIES in CMakeLists.txt, and a
module is private if .gitmodules does not clone it. An external is needed
at run time only when a branch of the CMakeLists.txt builds the target
without it, under an option *_RUNTIME by which the class opens the library
when it is used, which the record names (gurobi:run=MILPSolver_GUROBI_RUNTIME
of GRBMILPSolver, so that whoever builds it knows the option to turn on), or
(<name>:run) when it is a record of packages.tsv that the installer of the
module installs and that its CMakeLists.txt does not name (a program that
the class runs), which goes to the class whose name begins with it (e.g.,
flatzinc to FlatZincCSPSolver). A module whose sources are not there (a
private one) keeps its lines.

    ./gen_class_map.py                  writes the map and the copies
    ./gen_class_map.py --check [<dir>]  fails if the map or a copy is not
                                        up to date, or if a table of the
                                        plugins of the build in <dir> (its
                                        SMSpp_PLUGIN_DIR, where the plugins
                                        of the tests are not) has a class
                                        that the map written from the
                                        sources has not, or in another
                                        target; with
                                        <dir>, a map of SMS++ that is not
                                        up to date is only a warning, the
                                        workflow Class map proposing the new
                                        one once a module with a new class
                                        is pinned
    ./gen_class_map.py --tables [--check]  the same on the copies alone,
                                        which needs only SMS++ and no other
                                        module (as deps-bump.yml does)
"""

import argparse
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
MAP = pathlib.Path("SMS++") / "lib" / "smspp-classes.tsv"
# the tables of the umbrella that the core carries as they are, which the
# installers of the modules read [see the deps helpers of INSTALL.sh], and
# the channels, by which SMSpp_resolve_class() says how to get a module
TABLES = ("deps.tsv", "packages.tsv", "toolchains.tsv", "channels.tsv")
WIDTH = 79

sys.path.insert(0, str(ROOT / "packaging"))
from modules import MODULES  # noqa: E402

REGISTER = re.compile(r"\bSMSpp_insert_in_factory_cpp_[01](?:_t)?\s*\(")
# the name of a class registered by hand, as a string or as the
# _private_name() of the class [see SMSpp_record_class() in SMSFactory.h]
RECORD = re.compile(r"\bSMSpp_record_class\s*\(")
DEFINE = re.compile(r"^[ \t]*#[ \t]*define[ \t]+(\w+)\(([^)]*)\)(.*)$",
                    re.M)

HEADER = r"""
###############################################################################
#                              smspp-classes.tsv                              #
#                                                                             #
# The map of the classes of the modules of SMS++, by which the core says,     #
# when its factories do not hold a class, which module has it and how to get  #
# it [see SMSpp_resolve_class() in SMSFactory.h]. Written by                  #
# packaging/gen_class_map.py of the umbrella out of the sources of the        #
# modules, which also checks it, and proposed by its workflow Class map when  #
# a module adds or removes a class: do not edit it. A record is a line, which #
# goes on in the next one when it ends with "\", with the fields separated    #
# by blanks ("-" for an empty one, "," between the items of a list):          #
#                                                                             #
#   class      the name of the class, as the factories normalise it           #
#   module     the module that has it, i.e., its option BUILD_<module>        #
#   target     the CMake target of its library (a plugin, with the shared     #
#              libraries)                                                     #
#   acronym    the acronym of the packages of the module (libsmspp-<acronym>) #
#              [see packaging/modules.py], - if it has no package             #
#   needs      the modules that the module needs                              #
#   externals  the dependencies that the class needs, by the names of         #
#              packages.tsv, as <name>:run if it needs it only at run time    #
#              (its target is built without it, and the class finds it when   #
#              it is used), <name>:run=<option> if the target is so only      #
#              with the option <option> of CMake on                           #
#   access     private if the repository of the module is not public          #
###############################################################################
""".lstrip("\n")


def strip_comments(text):
    """The text without its comments, the lines kept."""
    out = re.sub(r"/\*.*?\*/", lambda m: "\n" * m.group(0).count("\n"),
                 text, flags=re.S)
    return re.sub(r"//[^\n]*", "", out)


def balanced(text, start):
    """The argument of the parenthesis that opens before start, and the
    position after the one that closes it."""
    depth, i = 1, start
    while i < len(text) and depth:
        depth += {"(": 1, ")": -1}.get(text[i], 0)
        i += 1
    return text[start:i - 1], i


def normalise(name):
    """The name as SMSpp_classname_normalise() makes it."""
    name = re.sub(r"\s+", "", name)
    while name.startswith("("):
        name = name[1:-1]
    return name


def preprocessed(text, defined):
    """The text without the lines that an #ifdef, #ifndef or #if defined()
    of a macro leaves out, the macros defined being those of the build of
    the module; the other conditions are taken as true."""
    out, stack = [], []  # stack: whether each open group is kept
    test = re.compile(r"^\s*#\s*(ifdef|ifndef|if|elif|else|endif)\b(.*)$")
    for line in text.split("\n"):
        m = test.match(line)
        if not m:
            out.append(line if all(stack) else "")
            continue
        kind, rest = m.group(1), m.group(2).strip()
        macro = re.fullmatch(r"(?:defined\s*\(?\s*)?(\w+)\s*\)?", rest)
        if kind in ("ifdef", "ifndef"):
            stack.append((rest in defined) == (kind == "ifdef"))
        elif kind == "if":
            stack.append(rest.startswith("defined") and macro is not None
                         and macro.group(1) in defined
                         or not rest.startswith("defined"))
        elif kind in ("elif", "else") and stack:
            stack[-1] = True
        elif kind == "endif" and stack:
            stack.pop()
        out.append("")
    return "\n".join(out)


def registered(text, defined=frozenset()):
    """The names registered in the text, also through its macros, out of
    the code that the macros defined keep."""
    text = strip_comments(text).replace("\\\n", " ")
    text = preprocessed(text, defined)
    macros = {}
    for m in DEFINE.finditer(text):
        if REGISTER.search(m.group(3)):
            params = [p.strip() for p in m.group(2).split(",")]
            macros[m.group(1)] = (params, m.group(3))
    body = DEFINE.sub("", text)
    for name, (params, macro) in macros.items():
        for m in re.finditer(r"\b%s\s*\(" % name, body):
            args, _ = balanced(body, m.end())
            args = [a.strip() for a in args.split(",")]
            expanded = macro
            for p, a in zip(params, args):
                expanded = re.sub(r"\b%s\b" % re.escape(p), a, expanded)
            body += "\n" + expanded
    names = []
    for m in REGISTER.finditer(body):
        arg, _ = balanced(body, m.end())
        names.append(normalise(arg))
    for m in RECORD.finditer(body):
        arg, _ = balanced(body, m.end())
        arg = re.sub(r"\s+", "", arg)
        name = re.fullmatch(r'"(\w+)"|(\w+)::_private_name\(\)', arg)
        if name:
            names.append(name.group(1) or name.group(2))
    return names


def cmake_commands(text):
    """The commands of a CMakeLists.txt, as (name, argument) pairs."""
    text = re.sub(r"#[^\n]*", "", text)
    for m in re.finditer(r"\b(\w+)\s*\(", text):
        arg, _ = balanced(text, m.end())
        yield m.group(1).lower(), arg


def names(externals, words):
    """The externals that the words name, as a word or its end (e.g.,
    cplex in MCFClass::MCFCplex)."""
    tokens = {t.lower() for w in words for t in re.split(r"[\W_]+", w)
              if t}
    return [e for e in externals
            if any(t == e or t.endswith(e) for t in tokens)]


def definitions(text):
    """The macros that a CMakeLists.txt defines for the sources."""
    found = set()
    for cmd, arg in cmake_commands(text):
        if cmd in ("add_compile_definitions", "target_compile_definitions"):
            for w in arg.split():
                found.add(w.split("=")[0].lstrip("-D"))
    return found


def run_time(conds):
    """The option *_RUNTIME under which the conditions hold, by which the
    target opens the library of its externals when it is used instead of
    linking it, None if none."""
    for c in conds:
        m = re.search(r"(?<!NOT )\b(\w+_RUNTIME)\b", c)
        if m:
            return m.group(1)
    return None


def opened(runtime, key, exts, opt):
    """Records in runtime[key] the externals exts as opened at run time
    under the option opt."""
    if opt:
        runtime.setdefault(key, {}).update({e: opt for e in exts})


def targets(module, text, externals):
    """The target of each source of the module, the externals of each
    backend, which the condition of its if() names, those of each source,
    which the conditions of the if() that add it name, and those that a
    target or a source needs at run time only."""
    wrappers = {}  # macro(<name> <param>) that calls smspp_backend()
    for m in re.finditer(r"macro\s*\(\s*(\w+)\s+(\w+)\s*\)(.*?)endmacro",
                         text, re.S | re.I):
        if "smspp_backend" in m.group(3):
            wrappers[m.group(1).lower()] = True
    of, needs, conds, current = {}, {}, [], module
    of_src, runtime = {}, {}
    for cmd, arg in cmake_commands(text):
        words = arg.split()
        if cmd in ("if", "elseif"):
            if cmd == "elseif" and conds:
                conds.pop()
            conds.append(arg)
        elif cmd == "endif" and conds:
            conds.pop()
        elif cmd == "smspp_backend" or cmd in wrappers:
            current = words[1] if cmd == "smspp_backend" else words[0]
            needs[current] = set(names(externals, conds))
            opened(runtime, current, needs[current], run_time(conds))
        elif cmd in ("target_sources", "add_library",
                     "target_link_libraries") and words:
            tgt = words[0]
            if tgt == "${_bk}":
                tgt = current
            elif tgt.startswith("${modName}"):
                tgt = module + tgt[len("${modName}"):]
            if tgt.endswith("_module") or "::" in tgt:
                continue
            if cmd == "add_library" and tgt != module:
                needs[tgt] = set(names(externals, conds))
            if cmd == "target_link_libraries":
                needs.setdefault(tgt, set()).update(
                    names(externals, words[1:]))
                continue
            for w in words[1:]:
                if w.endswith(".cpp"):
                    w = pathlib.PurePosixPath(w).as_posix()
                    of[w] = tgt
                    of_src.setdefault(w, set()).update(
                        names(externals, conds))
                    opened(runtime, w, names(externals, conds),
                           run_time(conds))
    return of, needs, of_src, runtime


def externals_of_packages():
    """The records of packages.tsv of the dependencies (not the tools, nor
    what their installers build with), by name, each with the modules whose
    installers install it."""
    found = {}
    text = re.sub(r"\\\n", " ", (ROOT / "packages.tsv").read_text())
    for line in text.splitlines():
        f = line.split()
        if line[:1].strip() and not line.startswith("#") and len(f) > 1 \
           and f[1] in ("dep", "opt"):
            found[f[0]] = {m.group(1) for w in f[2:8]
                           for m in [re.match(r"@(\w+)/", w)] if m}
    return found


def run_time_programs(mod, text, records, names_of):
    """The records of packages.tsv that the installer of the module mod
    installs and that its CMakeLists.txt (text) does not name, i.e., the
    programs that a class runs, by the class whose name begins with each."""
    code = re.sub(r"#[^\n]*", "", text)
    named = set(names(records, re.findall(r"[\w.:-]+", code)))
    found = {}
    for e, mods in records.items():
        if mod not in mods or e in named:
            continue
        cls = [n for n in names_of if n.lower().startswith(e)]
        if not cls:
            sys.exit(f"gen_class_map.py: {e} of packages.tsv, installed by "
                     f"{mod}, is no external of its build, and no class of "
                     f"{mod} begins with it")
        for n in cls:
            found.setdefault(n, set()).add(e)
    return found


def umbrella():
    """The modules of the umbrella, the modules each needs, and those that
    are private."""
    text = (ROOT / "CMakeLists.txt").read_text()
    modules = [m for m in re.findall(r"smspp_option\(BUILD_(\w+)", text)
               if m not in ("tools", "tests", "experiments")]
    deps = {}
    block = re.search(r"set\(SMSPP_MODULE_DEPENDENCIES(.*?)\)", text, re.S)
    for line in re.findall(r'"([^"]+)"', block.group(1)):
        words = line.split()
        deps[words[0]] = words[1:]
    private, path = set(), None
    for line in (ROOT / ".gitmodules").read_text().splitlines():
        line = line.strip()
        if line.startswith("path ="):
            path = line.split("=", 1)[1].strip()
        elif line == "update = none" and path:
            private.add(path)
    return modules, deps, private


def record(fields):
    """The record, going on in the next line where it is longer than
    WIDTH."""
    if len(" ".join(fields)) <= WIDTH:
        return " ".join(fields)
    lines, cur = [], ""
    for f in fields:
        if cur and len(cur) + 1 + len(f) + 2 > WIDTH:
            lines.append(cur + " \\")
            cur = "    " + f
        else:
            cur = cur + " " + f if cur else f
    return "\n".join(lines + [cur])


def read_map(text):
    """The records of a map, by class."""
    text = re.sub(r"\\\n", " ", text)
    recs = {}
    for line in text.splitlines():
        if line.strip() and not line.startswith("#"):
            f = line.split()
            recs[f[0]] = f
    return recs


def generate(old):
    modules, deps, private = umbrella()
    acronyms = {d: (a, req) for d, a, _, req, _, _ in MODULES}
    records = externals_of_packages()
    known = set(records)
    recs, missing = {}, []
    for mod in modules:
        src = ROOT / mod / "src"
        cml = ROOT / mod / "CMakeLists.txt"
        if not (src.is_dir() and cml.is_file()):
            kept = {k: v for k, v in old.items() if v[1] == mod}
            if mod in private:
                recs.update(kept)
                continue
            sys.exit(f"gen_class_map.py: the sources of {mod} are not there")
        acr, req = acronyms.get(mod, ("-", []))
        of, backend, of_src, runtime = targets(mod, cml.read_text(), known)
        defined = definitions(cml.read_text())
        found = {}
        for f in sorted(src.rglob("*.cpp")):
            rel = f.relative_to(ROOT / mod).as_posix()
            names = registered(f.read_text(errors="replace"), defined)
            if not names:
                continue
            if rel not in of:
                missing.append(f"{mod}/{rel}")
                continue
            tgt = of[rel]
            ext = set(req) | backend.get(tgt, set()) | of_src.get(rel, set())
            run = {**runtime.get(tgt, {}), **runtime.get(rel, {})}
            for n in names:
                found[n] = (tgt, ext, run)
        programs = run_time_programs(mod, cml.read_text(), records, found)
        for n, (tgt, ext, run) in found.items():
            run = {**{e: "" for e in programs.get(n, set())}, **run}
            ext = sorted(ext | set(run))
            recs[n] = [n, mod, tgt, acr,
                       ",".join(deps.get(mod, [])) or "-",
                       ",".join(e if e not in run else
                                e + ":run=" + run[e] if run[e] else
                                e + ":run" for e in ext) or "-",
                       "private" if mod in private else "-"]
    if missing:
        sys.exit("gen_class_map.py: no target has " + ", ".join(missing))
    return HEADER + "".join(record(recs[k]) + "\n" for k in sorted(recs))


def table_target(file, targets):
    """The target of the plugin of a table, out of its file name."""
    base = pathlib.PurePath(file).name.split(".")[0]
    if base not in targets and base.startswith("lib"):
        base = base[3:]
    return base


def plugin_dir(build):
    """The directory of the plugins of the build tree in build, its
    SMSpp_PLUGIN_DIR, which holds the tables of all the plugins of the
    modules and none of those of the tests; the whole tree if its cache does
    not say it."""
    cache = pathlib.Path(build) / "CMakeCache.txt"
    if cache.is_file():
        m = re.search(r"^SMSpp_PLUGIN_DIR:\w+=(.*)$", cache.read_text(),
                      re.M)
        if m and pathlib.Path(m.group(1)).is_dir():
            return pathlib.Path(m.group(1))
    return pathlib.Path(build)


def check_tables(recs, build):
    errors = []
    targets = {r[2] for r in recs.values()}
    for table in sorted(plugin_dir(build).rglob("*.smspp")):
        for line in table.read_text().splitlines():
            f = line.split(None, 1)
            # the line of the core that wrote the table, "@core <version>
            # <build>", names no class [see SMSpp_core_identity() in SMS++]
            if len(f) < 2 or f[0].startswith("@"):
                continue
            tgt = table_target(f[1].strip(), targets)
            if f[0] not in recs:
                errors.append(f"{f[0]} of {table.name} is not in the map")
            elif recs[f[0]][2] != tgt:
                errors.append(f"{f[0]} is in {tgt}, not in {recs[f[0]][2]}")
    return sorted(set(errors))


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--check", nargs="?", const="", metavar="BUILD")
    ap.add_argument("--tables", action="store_true")
    args = ap.parse_args()
    path = ROOT / MAP
    files = {MAP.parent / t: (ROOT / t).read_text() for t in TABLES}
    if not args.tables:
        old = path.read_text() if path.is_file() else ""
        files[MAP] = generate(read_map(old))
    if args.check is None:
        for t, text in files.items():
            (ROOT / t).write_text(text)
        return 0
    errors, warnings = [], []
    for t, text in files.items():
        if not (ROOT / t).is_file() or (ROOT / t).read_text() != text:
            msg = (f"{t} is not up to date: run packaging/gen_class_map.py "
                   "and commit it in SMS++")
            # the map lags behind a module pinned with a new class until the
            # merge request of Class map is merged: the build is checked
            # against the map written here
            if t == MAP and args.check:
                warnings.append(msg + " (or merge the merge request of the "
                                "workflow Class map)")
            else:
                errors.append(msg)
    if args.check and not args.tables:
        errors += check_tables(read_map(files[MAP]), args.check)
    for w in warnings:
        print("gen_class_map.py: warning: " + w, file=sys.stderr)
    for e in errors:
        print("gen_class_map.py: " + e, file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
