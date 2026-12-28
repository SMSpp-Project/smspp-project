<#
    .SYNOPSIS
    Installs SMS++ and all its dependencies on Windows.

    .DESCRIPTION
    Installs SMS++ and all its dependencies on Windows: it clones the
    smspp-project repositories, if they are not there, and builds and
    installs them.

    The toolchain (the compilers, the generator of CMake, and the package
    manager of the libraries) is a record of toolchains.tsv, and how each
    dependency is installed with that manager is a record of packages.tsv,
    both next to this script: only the programs and the libraries of the
    toolchain chosen are installed. With msvc, the compiler is that of
    Visual Studio 2022 or later, or of its Build Tools, with the C++ tools:
    an installation that is there is used (the latest, if there are more),
    and if there is none the script installs the Build Tools of the latest
    Visual Studio, from the bootstrapper of its Stable channel
    (https://aka.ms/vs/stable/vs_buildtools.exe). The programs of the build
    come from Chocolatey, and the libraries from vcpkg (vcpkg.json, one
    feature per dependency that can be skipped), whose ports are those of
    the latest vcpkg, whose commit is written as the builtin-baseline of
    vcpkg.json at each run: HiGHS, DAQP, qpOASES, ProxSuite, PIQP, OSQP,
    qpmad, quadprog, StOpt, abLEMON (the port ablemon), MiniSat (the port
    minisat-master-keying), LIBSVM and LIBLINEAR, DAQP, PIQP, qpmad,
    quadprog and ablemon from the SMS++ vcpkg registry
    (https://gitlab.com/smspp/vcpkg-registry). quadprog is under the GPL, so
    that a MILPSolver built with it is too. PIPS-IPM++, HPIPM, PERMON,
    PDHCG, CaDiCaL and RECORD are not installed with msvc (RECORD and COMBO use
    POSIX clocks and 128-bit integers, which MSVC does not have), so that
    the Solvers that wrap them are not built. Gurobi, MOSEK, SCIP, Clarabel
    (whose C interface is built with the Rust toolchain, cargo), the
    MiniZinc bundle that the FlatZincCSPSolver of CSPBlock runs and the
    planner Fast Downward that the FastDownwardSolver of PlanningBlock runs
    are installed by the installers in the tools of MILPSolver, CSPBlock and
    PlanningBlock [see Invoke-ModuleInstaller], taken from the clone of
    SMS++, which is made before them, or from the develop of the modules.
    Skipping a dependency that an SMS++ module needs disables that module,
    as packages.tsv says (e.g., -withoutStopt disables SDDPBlock).

    With ucrt64 (the GCC of the environment UCRT64 of MSYS2) and clang64
    (the Clang of CLANG64), the script installs MSYS2 in C:\msys64 where it
    is not there, from the archive of its latest base, brings its packages
    up to date, and hands over to INSTALL.sh, which it runs in a shell of
    the environment with the same options, written as INSTALL.sh writes
    them: the compilers and the libraries are the packages of MSYS2, the
    dependencies that MSYS2 does not have are built by the installers of
    the modules (or, for the builds of Windows of Gurobi, MOSEK, SCIP and
    the MiniZinc bundle, installed by their installers in PowerShell), and
    nothing of Visual Studio, Chocolatey, vcpkg or MS-MPI is installed.

    Run again, the script brings up to date what it installed: Clarabel goes
    to its latest release and is built again only when it changed, Gurobi,
    MOSEK, SCIP and Torch are installed again when the version asked for
    changes (the old installation is set aside, and put back if the new one
    fails), and vcpkg and SMS++ are pulled; CPLEX, whose installer needs a
    license, is never touched once installed.

    The options of INSTALL.sh are those of this script, one to one, and an
    option that has no meaning for the toolchain or the method chosen is
    refused, as is an argument that is none of the parameters. The script
    is made of the sections of INSTALL.sh, in the same order: (1) the
    options, (2) the helpers of the installations, (3) those of deps.tsv and
    (4) those of the tables, (5) the system and the toolchain, (6) the
    bootstrap of the toolchain, (7) the packages of its manager, (8) CPLEX,
    Torch and MS-MPI, (9) the clone of SMS++, (10) the dependencies that the
    modules install, (11) SMS++, (12) the environment.

    .PARAMETER toolchain
    The toolchain, a record of toolchains.tsv for Windows (msvc, the
    default, clang-cl, ucrt64 or clang64, or wsl, with which the script
    only says whether WSL is there and prints the command that installs
    SMS++ in its distribution, with the options given, for the user to run
    there);
    without it, SMSPP_TOOLCHAIN in the environment, else, on a terminal, the
    one chosen from a menu of those of Windows, else the first of them.

    .PARAMETER method
    build (the default) builds the dependencies and SMS++; package installs
    the binary package of SMS++ of the channel of the toolchain, which
    vcpkg does not have (a project takes the port smspp of the SMS++ vcpkg
    registry in its own vcpkg.json), and builds nothing.

    .PARAMETER installRoot
    Where SMS++ is installed (in <installRoot>\smspp-project), C:\ by
    default.

    .PARAMETER jobs
    The parallel jobs of the builds, by default MAX_JOBS in the
    environment, else the logical processors.

    .PARAMETER cplexInstaller
    The installer of IBM ILOG CPLEX Optimization Studio, which is never
    downloaded.

    .PARAMETER withoutCplex
    Skips CPLEX; each -without<Dependency> skips the dependency of
    packages.tsv of the same name (-withoutGurobi, -withoutHighs,
    -withoutStopt, -withoutAblemon, -withoutFlatzinc, -withoutFastdownward,
    and so on), and -withoutLemon is the old name of -withoutAblemon.

    .PARAMETER withPermon
    Installs PERMON, which is installed only if asked for, where the
    toolchain has it (not msvc).

    .PARAMETER withoutSMSpp
    Installs the dependencies only.

    .PARAMETER withExperiments
    Also fetches and builds the private submodule experiments, which needs
    access to its repository; without it the script never touches it.

    .PARAMETER vcpkgBaseline
    With a toolchain on vcpkg, the commit of vcpkg whose ports are taken,
    in place of that of the latest vcpkg (-updatevcpkg, which did it on
    demand, is now the default).

    .PARAMETER latestBuildTools
    With a toolchain of Visual Studio, installs the Build Tools of the
    latest Visual Studio (or brings them up to date) and builds with them
    even when another Visual Studio is there.

    .PARAMETER withoutDefenderExclusions
    Does not add the Windows Defender path exclusions for the vcpkg (or
    MSYS2) and SMS++ directories, which are added by default to avoid spurious
    "Permission denied" / "File exists" errors when an antivirus locks or
    quarantines freshly built executables (a third-party antivirus has to
    exclude those paths too).

    .PARAMETER dryRun
    Prints what the script would install and how it would configure SMS++,
    and stops.

    .PARAMETER help
    Prints this text and stops.

    .NOTES
    Author: Donato Meoli.

    Run this script in PowerShell as administrator. If the execution policy
    refuses it, allow scripts for the current session by

        Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force

    or for the whole system by

        Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope LocalMachine -Force

    .EXAMPLE
    .\INSTALL.ps1 -installRoot <dir> -without<Dependency>

    Inside the cloned repository.

    .EXAMPLE
    & ([scriptblock]::Create((New-Object System.Net.WebClient).DownloadString('https://gitlab.com/smspp/smspp-project/-/raw/develop/INSTALL.ps1'))) -installRoot <dir> -without<Dependency>

    Without a clone of the SMS++ repository.
#>

# ----- 1. the options --------------------------------------------------------

# The options, given by name only: an argument that is none of them (e.g.,
# the --without-scip of INSTALL.sh) is refused, whereas by position it would
# be taken as the value of the first option that takes a string. The
# switches -without<Name> and -with<Name> are the dependencies of
# packages.tsv, of roles dep and opt, all of them [see ./installers check]
[CmdletBinding(PositionalBinding=$false)]
param(
    [string]$toolchain = "",
    [string]$method = "build",
    [string]$installRoot = "C:\",
    [int]$jobs = 0,
    [string]$cplexInstaller = "",
    [switch]$withoutCplex,
    [switch]$withoutTorch,
    [switch]$withoutGurobi,
    [switch]$withoutMosek,
    [switch]$withoutSCIP,
    [switch]$withoutHighs,
    [switch]$withoutDaqp,
    [switch]$withoutQpoases,
    [switch]$withoutProxsuite,
    [switch]$withoutPiqp,
    [switch]$withoutOsqp,
    [switch]$withoutQpmad,
    [switch]$withoutHpipm,
    [switch]$withPermon,
    [switch]$withoutQuadprog,
    [switch]$withoutClarabel,
    [switch]$withoutPdhcg,
    [switch]$withoutPips,
    [switch]$withoutCadical,
    [switch]$withoutMinisat,
    [switch]$withoutRecord,
    [switch]$withoutStopt,
    [Alias("withoutLemon")][switch]$withoutAblemon,
    [switch]$withoutLibsvm,
    [switch]$withoutLiblinear,
    [switch]$withoutFlatzinc,
    [switch]$withoutFastdownward,
    [switch]$withoutSMSpp,
    [switch]$withExperiments,
    [string]$vcpkgBaseline = "",
    [switch]$latestBuildTools,
    [switch]$withoutDefenderExclusions,
    [switch]$updatevcpkg,   # the default now, kept for the scripts that pass it
    [switch]$dryRun,
    [switch]$help
)

# Remove trailing backslash from installRoot if present
$installRoot = $installRoot.TrimEnd('\')

# ----- 2. the helpers of the installations -----------------------------------

# Stops the script with the message $Message, prefixed by the name of the
# script, and the exit code $Code (2, a wrong option, by default)
function Stop-With
{
    param([string]$Message, [int]$Code = 2)

    [Console]::Error.WriteLine("INSTALL.ps1: $Message")
    exit $Code
}

# A native command (git, choco, vcpkg, CMake), whose non-zero exit code
# PowerShell lets pass, as set -e does not in INSTALL.sh: the run stops
# with that code and what failed, instead of going on to a later step that
# fails for it with a message of its own (say, an install after a build
# that did not link)
function Invoke-Native
{
    param([string]$What, [scriptblock]$Command)

    $global:LASTEXITCODE = 0
    & $Command
    if ($LASTEXITCODE -ne 0) {
        Stop-With "$What failed (exit code $LASTEXITCODE)." $LASTEXITCODE
    }
}


# Whether the dependency installed in $Root is not at the version $Version
# (or is not there at all): an installation older than this check has no
# .smspp-version, and it is taken as being at the version asked for
function Test-VersionDiffers
{
    param(
        [Parameter(Mandatory=$true)][string]$Root,
        [Parameter(Mandatory=$true)][string]$Version
    )

    if (-not (Test-Path $Root)) { return $true }
    $versionFile = Join-Path $Root ".smspp-version"
    if (-not (Test-Path $versionFile)) {
        Set-Content -Path $versionFile -Value $Version
        return $false
    }
    return ((Get-Content $versionFile -Raw).Trim() -ne $Version)
}

# Before a dependency is installed again, its installation is moved aside:
# it is removed once the new one is in place [see Set-InstalledVersion], and
# put back if the installation fails [see Restore-SetAside]
function Set-Aside
{
    param([Parameter(Mandatory=$true)][string]$Root)

    if (Test-Path $Root) {
        Remove-Item "$Root.old" -Recurse -Force -ErrorAction SilentlyContinue
        Move-Item -Path $Root -Destination "$Root.old"
    }
}

function Restore-SetAside
{
    param([Parameter(Mandatory=$true)][string]$Root)

    if (Test-Path "$Root.old") {
        Remove-Item $Root -Recurse -Force -ErrorAction SilentlyContinue
        Move-Item -Path "$Root.old" -Destination $Root
    }
}

# The version $Version of the dependency just installed in $Root, and the
# installation it replaced removed
function Set-InstalledVersion
{
    param(
        [Parameter(Mandatory=$true)][string]$Root,
        [Parameter(Mandatory=$true)][string]$Version
    )

    if (Test-Path $Root) {
        Set-Content -Path (Join-Path $Root ".smspp-version") -Value $Version
    }
    Remove-Item "$Root.old" -Recurse -Force -ErrorAction SilentlyContinue
}


# ----- 3. the helpers of deps.tsv --------------------------------------------

# ----- BEGIN smspp deps helpers -------------------------------------------- #
# The same in INSTALL.ps1 and in every tools/install_*.ps1 of the modules of  #
# SMS++, as the CI of the umbrella checks: the version and the file of a      #
# dependency, read from deps.tsv of the umbrella [see its head].              #
# --------------------------------------------------------------------------- #

# deps.tsv: $env:SMSPP_DEPS, the one of the checkout that this script is in,
# or the one of the develop of the umbrella, downloaded
$script:SmsppDeps = $env:SMSPP_DEPS
if (-not $script:SmsppDeps -or -not (Test-Path $script:SmsppDeps)) {
    $script:SmsppDeps = $null
    if ($PSScriptRoot) {
        foreach ($f in (Join-Path $PSScriptRoot "deps.tsv"),
                       (Join-Path $PSScriptRoot "..\..\deps.tsv")) {
            if (Test-Path $f) {
                $script:SmsppDeps = (Resolve-Path $f).Path
                break
            }
        }
    }
    if (-not $script:SmsppDeps) {
        $f = Join-Path ([System.IO.Path]::GetTempPath()) "smspp-deps.tsv"
        try {
            Invoke-WebRequest -UseBasicParsing -OutFile $f -Uri `
                "https://gitlab.com/smspp/smspp-project/-/raw/develop/deps.tsv"
            $script:SmsppDeps = $f
        } catch {
        }
    }
    if ($script:SmsppDeps) { $env:SMSPP_DEPS = $script:SmsppDeps }
}

# The field $Field (name, kind, source, tag, cap, fallback, linux, macos or
# windows) of the record $Name of deps.tsv, "" if it is "-"
function Get-DepField
{
    param([string]$Name, [string]$Field)

    $cols = @{ name = 0; kind = 1; source = 2; tag = 3; cap = 4;
               fallback = 5; linux = 6; macos = 7; windows = 8 }
    if (-not $script:SmsppDeps) { return "" }
    $text = (Get-Content -Raw $script:SmsppDeps) -replace '\\\r?\n\s*', ' '
    foreach ($line in $text -split '\r?\n') {
        $f = $line.Trim() -split '\s+'
        if ($f[0] -eq $Name) {
            $i = $cols[$Field]
            if (($i -lt $f.Count) -and ($f[$i] -ne '-')) { return $f[$i] }
            return ""
        }
    }
    return ""
}

# The template $Template of the record $Name for the version $Version, with
# the other {<key>} given by $Extra [see deps.tsv]
function Expand-DepTemplate
{
    param([string]$Name, [string]$Template, [string]$Version = "",
          [hashtable]$Extra = @{})

    $re = Get-DepField $Name tag
    $tag = $Version
    if ($re -and $Version) {
        $t = $re.TrimStart('^').TrimEnd('$')
        $tag = $t.Substring(0, $t.IndexOf('(')) + $Version +
               $t.Substring($t.IndexOf(')') + 1)
        $tag = $tag.Replace('\', '')
    }
    $s = $Template.Replace('{v}', $Version).Replace('{tag}', $tag)
    $s = $s.Replace('{cap}', (Get-DepField $Name cap))
    $s = $s.Replace('{vnodot}', $Version.Replace('.', ''))
    foreach ($k in $Extra.Keys) { $s = $s.Replace("{$k}", "$($Extra[$k])") }
    while ($s -match '\{([a-z0-9-]+)\}') {
        $key = $Matches[1]
        $s = $s.Replace("{$key}", (Get-DepField $key source))
    }
    return $s
}

# The repository or the address of the record $Name
function Get-DepSource
{
    param([string]$Name)

    return (Expand-DepTemplate $Name (Get-DepField $Name source))
}

# The address of the file of the record $Name at the version $Version for
# Windows, with the {<key>} given by $Extra
function Get-DepUrl
{
    param([string]$Name, [string]$Version, [hashtable]$Extra = @{})

    $t = Get-DepField $Name windows
    if (-not $t) { return "" }
    return (Expand-DepTemplate $Name $t $Version $Extra)
}

# Whether the address $Url answers
function Test-DepAnswers
{
    param([string]$Url)

    try {
        Invoke-WebRequest -UseBasicParsing -Method Head -TimeoutSec 60 `
            -Uri $Url | Out-Null
        return $true
    } catch {
        return $false
    }
}

# The version of the record $Name to install: the latest [see deps.tsv], or
# its fallback if the latest cannot be read or has no file for Windows; $Extra
# are the {<key>} of its file, and $Cap, if given, the cap in place of that
# of the record
function Get-DepVersion
{
    param([string]$Name, [hashtable]$Extra = @{}, [string]$Cap = "")

    $kind = Get-DepField $Name kind
    $src = Get-DepSource $Name
    $re = Get-DepField $Name tag
    $cap = if ($Cap) { $Cap } else { Get-DepField $Name cap }
    $fb = Get-DepField $Name fallback
    $v = ""
    $t = ""
    switch ($kind) {
        "release" {
            try {
                $r = Invoke-WebRequest -UseBasicParsing -Method Head `
                    -TimeoutSec 60 `
                    -Uri "https://github.com/$src/releases/latest"
                $uri = $r.BaseResponse.ResponseUri
                if (-not $uri) {
                    $uri = $r.BaseResponse.RequestMessage.RequestUri
                }
                $t = ("$uri" -split '/tag/')[-1]
            } catch {
            }
        }
        "tag" {
            try {
                $tags = git ls-remote --tags --refs --sort=-v:refname $src `
                            2> $null |
                        ForEach-Object { ($_ -split 'refs/tags/')[-1] }
            } catch {
                $tags = @()
            }
            foreach ($g in $tags) {
                if ("$g" -notmatch $re) { continue }
                $w = if ($Matches[1]) { $Matches[1] } else { "$g" }
                if ((-not $cap) -or $w.StartsWith("$cap.")) {
                    $v = $w
                    break
                }
            }
        }
        "probe" {
            $v = $fb
            $n = 0
            if ($fb.Substring(0, $fb.LastIndexOf('.')) -eq $cap) {
                $n = [int]$fb.Substring($fb.LastIndexOf('.') + 1)
            }
            while (Test-DepAnswers `
                       (Get-DepUrl $Name "$cap.$($n + 1)" $Extra)) {
                $n++
                $v = "$cap.$n"
            }
        }
        "text" {
            try {
                $t = (Invoke-WebRequest -UseBasicParsing -TimeoutSec 60 `
                          -Uri $src).Content.ToString().Trim()
                if ($t.Substring(0, $t.LastIndexOf('.')) -eq $cap) {
                    $v = $t
                }
            } catch {
            }
            $t = ""
        }
        "commit" { $v = $fb }
    }
    if ($t -and ("$t" -match $re)) {
        $v = if ($Matches[1]) { $Matches[1] } else { "$t" }
    }
    # a version whose file for Windows is not there is not taken
    if ($v -and ($v -ne $fb) -and ($kind -ne "probe")) {
        $u = Get-DepUrl $Name $v $Extra
        if ($u -and -not (Test-DepAnswers $u)) { $v = "" }
    }
    if ($v) { return $v }
    return $fb
}
# ----- END smspp deps helpers ---------------------------------------------- #

# ----- 4. the helpers of the tables ------------------------------------------

# ----- BEGIN smspp toolchain helpers --------------------------------------- #
# The same in INSTALL.ps1 and in every tools/install_*.ps1 of the modules of  #
# SMS++, as the CI of the umbrella checks: the fields of a toolchain, and the #
# packages that give a dependency with a package manager, read from           #
# toolchains.tsv and packages.tsv of the umbrella [see their heads].          #
# --------------------------------------------------------------------------- #

# toolchains.tsv and packages.tsv: $env:SMSPP_TOOLCHAINS and
# $env:SMSPP_PACKAGES, those of the checkout that this script is in, or those
# of the develop of the umbrella, downloaded
foreach ($t in "TOOLCHAINS", "PACKAGES") {
    $v = "SMSPP_$t"
    $n = "$($t.ToLower()).tsv"
    $f = [Environment]::GetEnvironmentVariable($v)
    if (-not $f -or -not (Test-Path $f)) {
        $f = $null
        if ($PSScriptRoot) {
            foreach ($g in (Join-Path $PSScriptRoot $n),
                           (Join-Path $PSScriptRoot "..\..\$n")) {
                if (Test-Path $g) {
                    $f = (Resolve-Path $g).Path
                    break
                }
            }
        }
        if (-not $f) {
            $g = Join-Path ([System.IO.Path]::GetTempPath()) "smspp-$n"
            try {
                Invoke-WebRequest -UseBasicParsing -OutFile $g -Uri `
                    "https://gitlab.com/smspp/smspp-project/-/raw/develop/$n"
                $f = $g
            } catch {
            }
        }
        if ($f) { [Environment]::SetEnvironmentVariable($v, $f) }
    }
}

# The records of the table $Path, each an array of its fields, the records
# that go on in the next line joined and the comments left out
function Get-TcRecords
{
    param([string]$Path)

    if (-not $Path -or -not (Test-Path $Path)) { return @() }
    $text = (Get-Content -Raw $Path) -replace '\\\r?\n\s*', ' '
    $records = @()
    foreach ($line in $text -split '\r?\n') {
        $line = $line.Trim()
        if (-not $line -or $line.StartsWith('#')) { continue }
        $records += , ($line -split '\s+')
    }
    return $records
}

# The field $Field (key, os, manager, cc, cxx, generator, modules, bootstrap
# or tools) of the toolchain $Key of toolchains.tsv, "" if it is "-"
function Get-TcField
{
    param([string]$Key, [string]$Field)

    $cols = @{ key = 0; os = 1; manager = 2; cc = 3; cxx = 4;
               generator = 5; modules = 6; bootstrap = 7; tools = 8 }
    foreach ($f in @(Get-TcRecords $env:SMSPP_TOOLCHAINS)) {
        if ($f[0] -eq $Key) {
            $i = $cols[$Field]
            if (($i -lt $f.Count) -and ($f[$i] -ne '-')) { return $f[$i] }
            return ""
        }
    }
    return ""
}

# The toolchains of the system $Os (linux, macos or windows), its default
# first
function Get-TcKeys
{
    param([string]$Os)

    return @(Get-TcRecords $env:SMSPP_TOOLCHAINS |
             Where-Object { $_[1] -eq $Os } | ForEach-Object { $_[0] })
}

# The toolchain $Key, or else SMSPP_TOOLCHAIN in the environment, or else
# the first toolchain of Windows, its default
function Get-TcDefault
{
    param([string]$Key)

    if ($Key) { return $Key }
    if ($env:SMSPP_TOOLCHAIN) { return $env:SMSPP_TOOLCHAIN }
    return @(Get-TcKeys windows)[0]
}

# The package manager of the libraries of the toolchain $Key, its field
# manager
function Get-TcManager
{
    param([string]$Key)

    return (Get-TcField $Key manager)
}

# The field $Field (name, role, modules, dir, windir, or a manager: apt,
# aur, msys2, brew, choco, vcpkg) of the dependency $Name of packages.tsv,
# "" if it is "-"
function Get-PkgField
{
    param([string]$Name, [string]$Field)

    $cols = @{ name = 0; role = 1; apt = 2; aur = 3; msys2 = 4; brew = 5;
               choco = 6; vcpkg = 7; modules = 8; dir = 9; windir = 10 }
    foreach ($f in @(Get-TcRecords $env:SMSPP_PACKAGES)) {
        if ($f[0] -eq $Name) {
            $i = $cols[$Field]
            if (($i -lt $f.Count) -and ($f[$i] -ne '-')) { return $f[$i] }
            return ""
        }
    }
    return ""
}

# The dependencies of the roles $Role (tool, core, dep, opt, build,
# package) of packages.tsv, in the order of its records
function Get-PkgNames
{
    param([string[]]$Role)

    return @(Get-TcRecords $env:SMSPP_PACKAGES |
             Where-Object { $Role -contains $_[1] } |
             ForEach-Object { $_[0] })
}

# What the manager $Manager gives of the dependency $Name: the names of its
# packages separated by ",", + if nothing is to be installed,
# @<Module>/<what>[:<backend>] if an installer installs it, @cplex or
# @torch, and "" if it is not available [see packages.tsv]
function Get-PkgName
{
    param([string]$Name, [string]$Manager)

    return (Get-PkgField $Name $Manager)
}

# The packages that the manager $Manager installs for the dependencies
# $Names: those that an installer installs, and those that the manager does
# not have, are left out, and on msys2 each has the prefix of the
# environment, but a package msys:<name> of the environment MSYS (e.g.,
# make), which is <name>
function Get-PkgList
{
    param([string]$Manager, [string[]]$Names)

    $list = @()
    foreach ($d in $Names) {
        $p = Get-PkgName $d $Manager
        if ((-not $p) -or ($p -eq '+') -or $p.StartsWith('@')) { continue }
        foreach ($q in $p -split ',') {
            if ($Manager -eq 'msys2') {
                if ($q.StartsWith('msys:')) {
                    $q = $q.Substring(5)
                } else {
                    $q = "$env:MINGW_PACKAGE_PREFIX-$q"
                }
            }
            $list += $q
        }
    }
    return $list
}

# Installs by the manager $Manager the packages of the dependencies $Names
# [see Get-PkgList]: by Chocolatey (choco), whose packages may carry the
# arguments of their installer in brackets, e.g., cmake[ADD_CMAKE_TO_PATH=
# System]; vcpkg, whose ports are those of vcpkg.json, installs nothing here
function Install-Pkg
{
    param([string]$Manager, [string[]]$Names)

    foreach ($p in (Get-PkgList $Manager $Names)) {
        switch ($Manager) {
            "choco" {
                $global:LASTEXITCODE = 0
                if ($p -match '^([^\[]+)\[(.*)\]$') {
                    $n = $Matches[1]
                    choco install $n --installargs $Matches[2] -y `
                        --limit-output
                } else {
                    $n = $p
                    choco install $n -y --limit-output
                }
                # 1641 and 3010: installed, a reboot is wanted
                if ($LASTEXITCODE -notin 0, 1641, 3010) {
                    throw "Install-Pkg: choco install $n failed" +
                        " (exit code $LASTEXITCODE)"
                }
            }
            "vcpkg" { }
            default {
                throw "Install-Pkg: $Manager is not a manager of Windows"
            }
        }
    }
}

# The arguments of CMake that make it build with the toolchain $Key: its
# generator, but that of Visual Studio, which the script finds, its toolset
# (vs:<toolset>) and its compilers [see toolchains.tsv]
function Get-TcCmakeArgs
{
    param([string]$Key)

    $a = @()
    $g = Get-TcField $Key generator
    if ($g -match '^vs:(.+)$') {
        $a += @("-T", $Matches[1])
    } elseif ($g -and ($g -ne 'vs')) {
        $a += @("-G", $g)
    }
    $c = Get-TcField $Key cc
    if ($c) { $a += "-DCMAKE_C_COMPILER=$c" }
    $c = Get-TcField $Key cxx
    if ($c) { $a += "-DCMAKE_CXX_COMPILER=$c" }
    return $a
}
# ----- END smspp toolchain helpers ----------------------------------------- #

# ----- 5. the system and the toolchain ---------------------------------------

# The system, windows, as toolchains.tsv says, or $null where it is not
# Windows; SMSPP_OS (windows) stands for that of the machine, which -dryRun
# then plans for
function Get-SystemOs
{
    if ($env:SMSPP_OS -eq "windows") { return "windows" }
    if ([System.Environment]::OSVersion.Platform -eq "Win32NT") {
        return "windows"
    }
    return $null
}

# The toolchain ($script:Toolchain) and the manager of its libraries
# ($script:Manager), in this order: -toolchain, SMSPP_TOOLCHAIN in the
# environment, the choice from a menu of the toolchains of Windows, on a
# console and out of a CI, if there are more than one, and the first of them
function Select-Toolchain
{
    $keys = @(Get-TcKeys windows)
    $t = $toolchain
    if (-not $t) { $t = $env:SMSPP_TOOLCHAIN }
    if ((-not $t) -and ($keys.Count -gt 1) -and (-not $env:CI) -and
        [Environment]::UserInteractive -and
        (-not [Console]::IsInputRedirected)) {
        Write-Host "The toolchains of windows [see toolchains.tsv]:"
        for ($i = 0; $i -lt $keys.Count; $i++) {
            $d = if ($i -eq 0) { " (the default)" } else { "" }
            Write-Host "  $($i + 1)) $($keys[$i])$d"
        }
        $choice = Read-Host "The toolchain [1]"
        if (-not $choice) { $choice = "1" }
        if (($choice -notmatch '^[0-9]+$') -or ([int]$choice -lt 1) -or
            ([int]$choice -gt $keys.Count)) {
            Stop-With "${choice}: no such toolchain in the menu." 2
        }
        $t = $keys[[int]$choice - 1]
    }
    if (-not $t) { $t = $keys[0] }
    $os = Get-TcField $t os
    if ($os -ne "windows") {
        if ($os) {
            Stop-With ("$t is a toolchain of ${os}: run INSTALL.sh " +
                       "--toolchain=$t.")
        }
        Stop-With ("${t}: no such toolchain of windows; there are " +
                   "$($keys -join ' ') [see toolchains.tsv].")
    }
    $script:Toolchain = $t
    $script:Manager = Get-TcField $t manager
}

# Whether the dependency $Name is to be installed: it is neither skipped by
# -without<Name> nor unavailable with the manager, or it is asked for by
# -with<Name> [see Test-Options]
function Test-Installed
{
    param([string]$Name)

    return ($script:Installed -contains $Name)
}

# The options checked against the toolchain, the method and packages.tsv,
# and the dependencies to install ($script:Installed): those of role dep
# that -without<Name> does not skip and those of role opt that -with<Name>
# asks for, among those that the manager has. An option that has no meaning
# for the toolchain or for the method is refused.
function Test-Options
{
    $bootstrap = (Get-TcField $Toolchain bootstrap) -split ','
    if ($latestBuildTools -and ($bootstrap -notcontains "vs")) {
        Stop-With ("-latestBuildTools: an option of the toolchains of " +
                   "Visual Studio, not of $Toolchain.") 2
    }
    if ($vcpkgBaseline -and ($Manager -ne "vcpkg")) {
        Stop-With ("-vcpkgBaseline: an option of the toolchains on vcpkg, " +
                   "not of $Toolchain.") 2
    }
    $script:Installed = @()
    foreach ($d in (Get-PkgNames dep, opt)) {
        $role = Get-PkgField $d role
        $w = if ($role -eq "dep") { "without" } else { "with" }
        $given = [bool](Get-Variable -Name "$w$d" -ValueOnly `
                                     -ErrorAction SilentlyContinue)
        $has = [bool](Get-PkgName $d $Manager)
        if (($role -eq "opt") -and $given -and (-not $has)) {
            $n = (Get-Variable -Name "$w$d").Name
            Stop-With "-${n}: $d is not available with $Toolchain." 2
        }
        if ($has -and ((($role -eq "dep") -and (-not $given)) -or
                       (($role -eq "opt") -and $given))) {
            $script:Installed += $d
        }
    }
    switch ($method) {
        "build" { }
        "package" {
            foreach ($o in "installRoot", "jobs", "cplexInstaller",
                           "withoutSMSpp", "withExperiments") {
                if ($BoundOptions.ContainsKey($o)) {
                    Stop-With ("-${o}: no option of -method package, which " +
                               "installs the package of SMS++ as it is.") 2
                }
            }
            if (-not (Get-PkgName smspp $Manager)) {
                $how = ""
                if ($Manager -eq "vcpkg") {
                    $how = (": a project takes the port smspp of the SMS++ " +
                            "vcpkg registry in its vcpkg.json")
                }
                Stop-With ("-method package: no package of SMS++ for " +
                           "$Manager$how.") 2
            }
        }
        default {
            Stop-With "-method ${method}: neither build nor package." 2
        }
    }
    if ($withExperiments -and $withoutSMSpp) {
        Stop-With ("-withExperiments: the experiments are built with " +
                   "SMS++, which -withoutSMSpp skips.") 2
    }
    if ($jobs -lt 0) {
        Stop-With "-jobs ${jobs}: not a positive number." 2
    }
    if ($cplexInstaller -and -not (Test-Installed cplex)) {
        Stop-With "-cplexInstaller: CPLEX is skipped." 2
    }
}

# The parallel jobs of the builds ($script:MAX_JOBS), if -jobs and MAX_JOBS
# in the environment do not say: each compiler process may take up to about
# 1.5 GB on the heaviest SMS++ sources, so the jobs are the logical
# processors, bounded by the free memory, lest the compiler runs out of it
# (C1060: compiler is out of heap space)
function Select-Jobs
{
    $script:MAX_JOBS = if ($jobs -gt 0) { $jobs } else { $env:MAX_JOBS }
    if ($script:MAX_JOBS) { return }
    $script:MAX_JOBS = [Environment]::ProcessorCount
    $os = try { Get-CimInstance Win32_OperatingSystem } catch { $null }
    if ($os) {
        $memJobs = [math]::Max(1, [math]::Floor(
            $os.FreePhysicalMemory / 1024 / 1536))
        $script:MAX_JOBS = [math]::Min($script:MAX_JOBS, $memJobs)
    }
}

# ----- 6. the bootstrap of the toolchain -------------------------------------

# Visual Studio, or its Build Tools, of version 2022 or later with the C++
# tools: the latest installation of the product $Product (any by default)
# in the range of versions $Range
function Find-VisualStudio
{
    param([string]$Product = "*", [string]$Range = "[17.0,")

    $script:vswhere = Join-Path ${env:ProgramFiles(x86)} `
                          "Microsoft Visual Studio\Installer\vswhere.exe"
    $vsTools = "Microsoft.VisualStudio.Component.VC.Tools.x86.x64"
    if (-not (Test-Path $vswhere)) { return $null }
    return (& $vswhere -latest -products $Product -version $Range `
                       -requires $vsTools -property installationPath)
}

# Visual Studio, or its Build Tools, of version 2022 or later with the C++
# tools ($script:vsInstallPath, $script:vsVersion): an installation that is
# there is used, and with none, or with -latestBuildTools, the Build Tools of
# the latest Visual Studio are installed (or brought up to date) by the
# bootstrapper of its Stable channel, which always installs the latest
# release, with the workload of the C++ tools and its recommended components
# (the MSVC compiler, the Windows SDK and the CMake of Visual Studio),
# unattended
function Initialize-VisualStudio
{
    $buildToolsId = "Microsoft.VisualStudio.Product.BuildTools"
    $vsInstallPath = $null
    if (-not $latestBuildTools) { $vsInstallPath = Find-VisualStudio }
    if (-not $vsInstallPath) {
        $bootstrapper = Join-Path $env:TEMP "vs_buildtools.exe"
        Invoke-WebRequest -UseBasicParsing -OutFile $bootstrapper `
            -Uri "https://aka.ms/vs/stable/vs_buildtools.exe"
        # the Build Tools of the Stable channel (Visual Studio 2026, i.e.,
        # 18, or later) are updated in place, and installed otherwise, also
        # next to an older Visual Studio
        $current = Find-VisualStudio -Product $buildToolsId -Range "[18.0,"
        if ($current) {
            Write-Host "Updating the Build Tools of Visual Studio in $current"
            $vsArgs = @("update", "--installPath", "`"$current`"")
        } else {
            Write-Host "Installing the Build Tools of the latest Visual Studio"
            $vsArgs = @("--add", "Microsoft.VisualStudio.Workload.VCTools",
                        "--includeRecommended", "--nocache")
        }
        $vsArgs += @("--quiet", "--wait", "--norestart")
        $p = Start-Process -FilePath $bootstrapper -ArgumentList $vsArgs `
                           -Wait -PassThru
        Remove-Item $bootstrapper
        # 3010 and 1641: done, with a restart asked for or started
        if ($p.ExitCode -notin 0, 3010, 1641) {
            Stop-With ("The bootstrapper of the Build Tools exited with " +
                       "$($p.ExitCode) [see the dd_*.log in $env:TEMP].") 1
        }
        $vsInstallPath = Find-VisualStudio -Product $buildToolsId
    }
    if (-not $vsInstallPath) {
        Stop-With "Found no Visual Studio 2022 or later with the C++ tools." 1
    }
    $script:vsInstallPath = $vsInstallPath
    $script:vsVersion = & $vswhere -path $vsInstallPath `
                                   -property installationVersion
    Write-Host "Using Visual Studio $vsVersion at $vsInstallPath"
    # vcpkg builds the ports with the same Visual Studio, not the latest one
    $env:VCPKG_VISUAL_STUDIO_PATH = $vsInstallPath
}

# The Clang of Visual Studio (clang-cl) and its toolset of MSBuild
# (ClangCL), for the toolchain clang-cl: added to the Visual Studio found
# [see Initialize-VisualStudio] by its installer where they are not there
function Initialize-VsClang
{
    $components = @("Microsoft.VisualStudio.Component.VC.Llvm.Clang",
                    "Microsoft.VisualStudio.Component.VC.Llvm.ClangToolset")
    $has = & $vswhere -path $vsInstallPath -requires $components `
                      -property installationPath
    if ($has) {
        Write-Host "The Clang of Visual Studio is already installed."
        return
    }
    Write-Host "Adding the Clang of Visual Studio to $vsInstallPath..."
    $setup = Join-Path ${env:ProgramFiles(x86)} `
                 "Microsoft Visual Studio\Installer\setup.exe"
    $vsArgs = @("modify", "--installPath", "`"$vsInstallPath`"")
    foreach ($c in $components) { $vsArgs += @("--add", $c) }
    $vsArgs += @("--quiet", "--norestart")
    $p = Start-Process -FilePath $setup -ArgumentList $vsArgs -Wait -PassThru
    if ($p.ExitCode -notin 0, 3010, 1641) {
        Stop-With ("The installer of Visual Studio exited with " +
                   "$($p.ExitCode) adding its Clang.") 1
    }
}

function Add-DefenderExclusions
{
    param(
        [Parameter(Mandatory=$true)][string[]]$Paths
    )

    # Antivirus real-time scanning can lock or quarantine freshly built, unsigned executables
    # under the build trees (e.g. OpenBLAS getarch_2nd.exe, bkbench.exe), making CMake/vcpkg
    # fail to copy them ("Permission denied" / "File exists"). We exclude the build directories
    # from Windows Defender. CLI only, so it works on CI. Add-MpPreference only drives Defender:
    # it fails (0x800106ba) when a third-party antivirus (Avast, etc.) is the active provider,
    # in which case the user must add the same exclusions in their own antivirus, or disable it.
    if (Get-Command Add-MpPreference -ErrorAction SilentlyContinue) {
        foreach ($p in $Paths) {
            try {
                Add-MpPreference -ExclusionPath $p -ErrorAction Stop
                Write-Host "Added Windows Defender exclusion: $p"
            } catch {
                Write-Warning "Could not add Defender exclusion for ${p}: $($_.Exception.Message)"
            }
        }
    } else {
        Write-Host "Add-MpPreference not available; skipping Windows Defender exclusions."
    }

    # If a third-party antivirus is active, Defender exclusions do not apply to it: warn loudly.
    try {
        $thirdPartyAv = Get-CimInstance -Namespace 'root/SecurityCenter2' -ClassName AntiVirusProduct -ErrorAction Stop |
                Where-Object { $_.displayName -and $_.displayName -notmatch 'Windows Defender' }
        if ($thirdPartyAv) {
            $names = ($thirdPartyAv.displayName | Sort-Object -Unique) -join ', '
            Write-Warning "Third-party antivirus detected ($names); Windows Defender exclusions do not cover it."
            Write-Warning "Exclude these paths in your antivirus, or disable it during the build, to avoid"
            Write-Warning "'Permission denied' / 'File exists' errors on freshly built executables:"
            foreach ($p in $Paths) { Write-Warning "    $p" }
        }
    } catch {
        # root/SecurityCenter2 is unavailable on Windows Server / CI; nothing to warn about there.
    }
}

# MSYS2, for the toolchains whose manager is msys2, in $script:Msys2Root
# (C:\msys64, where the runners of GitHub have it): installed there, if it
# is not, from the archive of its latest base (the record msys2 of
# deps.tsv), then its packages brought up to date, twice, since an update of
# its core ends the first one
$script:Msys2Root = "C:\msys64"
function Initialize-Msys2
{
    $bash = Join-Path $Msys2Root "usr\bin\bash.exe"
    if (-not (Test-Path $bash)) {
        Write-Host "Installing MSYS2 in $Msys2Root..."
        $sfx = Join-Path $env:TEMP "msys2-base.sfx.exe"
        Invoke-WebRequest -UseBasicParsing -OutFile $sfx `
            -Uri (Get-DepSource msys2)
        & $sfx -y "-o$(Split-Path $Msys2Root)"
        if ($LASTEXITCODE -ne 0) { Stop-With "MSYS2 cannot be unpacked." 1 }
        Remove-Item $sfx
        # the first login, which makes the keys of pacman
        & $bash -lc " "
    }
    Write-Host "Updating the packages of MSYS2..."
    foreach ($i in 1, 2) {
        & $bash -lc "pacman -Syu --noconfirm"
        if ($LASTEXITCODE -ne 0) {
            Stop-With "pacman cannot update the packages of MSYS2." 1
        }
    }
}

# The options of this run in the form of INSTALL.sh, which has the same ones,
# one to one: for a toolchain of MSYS2 with it, and for WSL without it, the
# distribution taking its default
function Get-ShOptions
{
    $o = @()
    if ($Manager -eq "msys2") { $o += "--toolchain=$Toolchain" }
    foreach ($k in $BoundOptions.Keys) {
        $v = $BoundOptions[$k]
        switch -regex ($k) {
            '^(toolchain|withoutDefenderExclusions|updatevcpkg)$' { break }
            '^method$' { $o += "--method=$v"; break }
            '^installRoot$' {
                $o += "--install-root=$($v -replace '\\', '/')"
                break
            }
            '^jobs$' { $o += "--jobs=$v"; break }
            '^cplexInstaller$' {
                $o += "--cplex-installer=$($v -replace '\\', '/')"
                break
            }
            '^dryRun$' { $o += "--dry-run"; break }
            '^withoutSMSpp$' { $o += "--without-smspp"; break }
            '^withExperiments$' { $o += "--with-experiments"; break }
            '^without(.+)$' {
                $o += "--without-$($Matches[1].ToLower())"
                break
            }
            '^with(.+)$' { $o += "--with-$($Matches[1].ToLower())"; break }
        }
    }
    return $o
}

# Hand over to INSTALL.sh, the one next to this script or that of the
# develop of the umbrella, in a shell of the environment of MSYS2 of the
# toolchain (e.g., UCRT64 for ucrt64), with the options of this run [see
# Get-ShOptions] and the tables of this run, and exit with its code
function Invoke-InstallSh
{
    $sh = $null
    if ($PSScriptRoot) { $sh = Join-Path $PSScriptRoot "INSTALL.sh" }
    if (-not $sh -or -not (Test-Path $sh)) {
        $sh = Join-Path $env:TEMP "INSTALL.sh"
        Invoke-WebRequest -UseBasicParsing -OutFile $sh -Uri `
            "https://gitlab.com/smspp/smspp-project/-/raw/develop/INSTALL.sh"
    }
    foreach ($v in "SMSPP_DEPS", "SMSPP_TOOLCHAINS", "SMSPP_PACKAGES") {
        $f = [Environment]::GetEnvironmentVariable($v)
        if ($f) {
            [Environment]::SetEnvironmentVariable($v, ($f -replace '\\', '/'))
        }
    }
    $env:MSYSTEM = $Toolchain.ToUpper()
    $env:CHERE_INVOKING = "1"
    $words = @($sh -replace '\\', '/') + @(Get-ShOptions)
    $cmd = "exec bash " + (($words | ForEach-Object { "'$_'" }) -join ' ')
    Write-Host "INSTALL.sh in a shell of $($env:MSYSTEM): $cmd"
    & (Join-Path $Msys2Root "usr\bin\bash.exe") -lc $cmd
    exit $LASTEXITCODE
}

# With the toolchain wsl, which is only a pointer: whether WSL is there (by
# wsl --status), and the command that installs SMS++ in its distribution
# with the options of this run, which the user runs there, as sudo asks for
# a password and the distribution is the user's choice; the options of the
# toolchains of Visual Studio and of vcpkg are refused
function Show-WslPointer
{
    if ($latestBuildTools -or $vcpkgBaseline -or $withoutDefenderExclusions) {
        Stop-With ("-latestBuildTools, -vcpkgBaseline and " +
                   "-withoutDefenderExclusions: no options of wsl.") 2
    }
    $wsl = Get-Command wsl.exe -ErrorAction SilentlyContinue
    $ok = $false
    if ($wsl) {
        & $wsl.Source --status *> $null
        $ok = ($LASTEXITCODE -eq 0)
    }
    if (-not $ok) {
        Write-Host ("WSL is not installed: install it, with a distribution " +
                    "such as Ubuntu, by 'wsl --install' as administrator.")
    }
    $url = "https://gitlab.com/smspp/smspp-project/-/raw/develop/INSTALL.sh"
    Write-Host "In the distribution of WSL (e.g., by 'wsl'), run:"
    Write-Host ("    curl -s $url | sudo bash -s -- " +
                "$((Get-ShOptions) -join ' ')")
}

# The Windows Defender exclusions, the steps of the bootstrap of the
# toolchain [see toolchains.tsv], and its programs (its tools) by
# Chocolatey, which is installed first: Python 3 too, which builds Fast
# Downward and runs its driver, if there is none (the alias of the Microsoft
# Store that Windows may have in the PATH is no Python). With a toolchain of
# MSYS2, MSYS2 alone, and then INSTALL.sh, which installs the rest in its
# shell [see Invoke-InstallSh]: no Visual Studio, Chocolatey, vcpkg or
# MS-MPI
function Initialize-Toolchain
{
    # Windows Defender path exclusions for the build directories, before any
    # build runs
    if (-not $withoutDefenderExclusions) {
        $tree = if ($Manager -eq "msys2") { $Msys2Root } else { $env:VCPKG_ROOT }
        Add-DefenderExclusions -Paths @($tree, "$installRoot\smspp-project")
    }
    foreach ($step in ((Get-TcField $Toolchain bootstrap) -split ',')) {
        switch ($step) {
            "vs" { Initialize-VisualStudio }
            "vsclang" { Initialize-VsClang }
            "msys2" { Initialize-Msys2 }
            default {
                Stop-With "no bootstrap step $step [see toolchains.tsv]." 1
            }
        }
    }
    if ($Manager -eq "msys2") { Invoke-InstallSh }

    Write-Host "Installing the programs of the toolchain $Toolchain..."
    Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
    if (-not (Test-Path "C:\ProgramData\chocolatey")) {
        Set-ExecutionPolicy Bypass -Scope Process -Force
        [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
        Invoke-Expression ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
        Import-Module $env:ChocolateyInstall\helpers\chocolateyProfile.psm1
        refreshenv
    }
    Invoke-Native "choco feature disable" {
        choco feature disable -n=showDownloadProgress
    }
    Install-Pkg choco ((Get-TcField $Toolchain tools) -split ',')
    if (Test-Installed fastdownward) {
        $hasPython = $false
        try {
            & python -c "import sys; sys.exit(sys.version_info[0] != 3)" 2>$null
            $hasPython = ($LASTEXITCODE -eq 0)
        } catch {
        }
        if (-not $hasPython) { choco install python3 -y --limit-output }
    }
    Import-Module $env:ChocolateyInstall\helpers\chocolateyProfile.psm1
    refreshenv
}

# ----- 7. the packages of the manager ----------------------------------------

# vcpkg, cloned into $VcpkgHome or pulled, whose ports vcpkg.json lists: it
# builds them when SMS++ is configured [see Build-SMSpp]
function Install-Packages
{
    Write-Host "Installing vcpkg..."
    if (-not (Test-Path $env:VCPKG_ROOT)) {
        Invoke-Native "the clone of vcpkg" {
            git clone https://github.com/microsoft/vcpkg.git $env:VCPKG_ROOT
        }
    } else {
        Set-Location $env:VCPKG_ROOT
        Invoke-Native "the pull of vcpkg" { git pull }
    }
    Set-Location $env:VCPKG_ROOT
    Invoke-Native "the bootstrap of vcpkg" { .\bootstrap-vcpkg.bat }
    $env:VCPKG_FEATURE_FLAGS = 'manifests,registries'
}

# The features of vcpkg.json to build, one per dependency of packages.tsv
# that needs ports (those of the modules of the dependency with them): none
# if every dependency is installed, so that the default features (all of
# them) are, else the flags of CMake that build only those of the
# dependencies installed
function Get-VcpkgFeatures
{
    # that of the clone, or before it (e.g., with -dryRun) that of the tree
    # of the script
    $manifest = @("$SMSPP_ROOT\vcpkg.json", "$PSScriptRoot\vcpkg.json") |
        Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $manifest) { return @() }
    $features = (Get-Content -Raw $manifest |
                 ConvertFrom-Json).features.PSObject.Properties.Name
    $all = @()
    $on = @()
    foreach ($d in (Get-PkgNames dep, opt)) {
        if ($features -notcontains $d) { continue }
        $all += $d
        if (Test-Installed $d) { $on += $d }
    }
    if ($on.Count -eq $all.Count) { return @() }
    return @('-DVCPKG_MANIFEST_NO_DEFAULT_FEATURES=ON',
             "-DVCPKG_MANIFEST_FEATURES=$($on -join ';')")
}

# ----- 8. CPLEX, Torch and MS-MPI --------------------------------------------

# CPLEX, from the installer that -cplexInstaller gives, in C:\IBM, whose path
# has no spaces
function Install-Cplex
{
    if (-not (Test-Installed cplex)) { return }
    Write-Host "Installing CPLEX..."
    $CPLEX_ROOT = "C:\IBM\ILOG\CPLEX_Studio"
    if (Test-Path $CPLEX_ROOT) {
        Write-Host "... CPLEX installed successfully."
        return
    }
    Set-Location "C:\"
    if (-not $cplexInstaller -or -not (Test-Path $cplexInstaller)) {
        Write-Host "CPLEX installer not provided. Download IBM ILOG CPLEX Optimization"
        Write-Host "Studio yourself (e.g. through the IBM Academic Initiative) and either"
        Write-Host "install it manually or re-run with -cplexInstaller <path-to-installer>."
        Write-Host "Skipping CPLEX."
        $script:Installed = @($script:Installed | Where-Object { $_ -ne "cplex" })
        return
    }
    Start-Process -FilePath $cplexInstaller -Wait
    # Move "IBM" folder from "C:\Program Files" to "C:\", so that its path
    # has no spaces
    Move-Item -Path "C:\Program Files\IBM" -Destination "C:\IBM"
    # the installer creates ILOG\CPLEX_Studio<ver>; strip the version from the path
    $cplexVersioned = Get-ChildItem -Path "C:\IBM\ILOG" -Directory -Filter "CPLEX_Studio*" | Select-Object -First 1
    Move-Item -Path $cplexVersioned.FullName -Destination $CPLEX_ROOT -ErrorAction SilentlyContinue
    # Update the system PATH to ensure the SMS++ exe can correctly locate the cplex*.dll file
    Update-EnvironmentVariables -oldPattern "C:\Program Files\IBM\ILOG\$($cplexVersioned.Name)" -newValue $CPLEX_ROOT
    Write-Host "... CPLEX installed successfully."
}

# Torch (libtorch), at the version of the record torch of deps.tsv, in
# C:\torch
function Install-Torch
{
    if (-not (Test-Installed torch)) { return }
    Write-Host "Installing or updating Torch..."
    $Torch_ROOT = "C:\torch"
    $TORCH_VERSION = Get-DepVersion torch
    if (-not (Test-VersionDiffers -Root $Torch_ROOT -Version $TORCH_VERSION)) {
        Write-Host "... Torch already at its version."
        return
    }
    Set-Aside -Root $Torch_ROOT
    try {
        Set-Location "C:\"
        Invoke-WebRequest -UseBasicParsing -OutFile "C:\torch.zip" `
            -Uri (Get-DepUrl torch $TORCH_VERSION)
        Expand-Archive -Path "C:\torch.zip" -DestinationPath "C:\" -Force
        Remove-Item "C:\torch.zip"
        # The archive unpacks as libtorch, rename to the version-less torch
        Move-Item -Path "C:\libtorch" -Destination $Torch_ROOT -ErrorAction Stop
        # Update the system PATH to ensure the SMS++ exe can correctly locate the torch*.dll file
        Add-ToSystemPath -PathToAdd "$Torch_ROOT\lib"
        Set-InstalledVersion -Root $Torch_ROOT -Version $TORCH_VERSION
    } catch {
        Restore-SetAside -Root $Torch_ROOT
        throw
    }
    Write-Host "... Torch installed successfully."
}

function Get-MsMpiInstalledInfo {
    $uninstallRoots = @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )

    $items = foreach ($root in $uninstallRoots) {
        Get-ItemProperty $root -ErrorAction SilentlyContinue |
                Where-Object {
                    $_.DisplayName -match 'Microsoft MPI' -or $_.DisplayName -match 'MS-MPI'
                }
    }

    # Prefer runtime / redistributable if present, otherwise take the first match
    $runtime = $items |
            Where-Object { $_.DisplayName -match 'Redistributable|Runtime' } |
            Sort-Object DisplayVersion -Descending |
            Select-Object -First 1
    if ($runtime) { return $runtime }
    return ($items | Select-Object -First 1)
}

function Uninstall-ProgramSilent([string]$uninstallString) {
    if (-not $uninstallString) { return $false }

    # Typical values:
    #   MsiExec.exe /I{GUID}  or  MsiExec.exe /X{GUID}
    #   "C:\...\uninstall.exe" /uninstall ...
    $cmd = $uninstallString.Trim()

    if ($cmd -match 'MsiExec\.exe') {
        # Ensure we are uninstalling (use /X) and make it quiet
        $cmd = [regex]::Replace($cmd, '(?i)/i\{', '/X{')
        $cmd = [regex]::Replace($cmd, '(?i)\s/([i])\s', ' /X ')

        if ($cmd -notmatch '/X') {
            # fallback: if it doesn't contain /I or /X, leave it as-is
        }

        # Append quiet flags if not present
        if ($cmd -notmatch '/qn') { $cmd += ' /qn' }
        if ($cmd -notmatch 'REBOOT=ReallySuppress') { $cmd += ' REBOOT=ReallySuppress' }

        Start-Process -FilePath "cmd.exe" -ArgumentList "/c $cmd" -Wait -NoNewWindow
        return $true
    }

    # Non-MSI uninstaller: try to run it quietly
    Start-Process -FilePath "cmd.exe" -ArgumentList "/c $cmd /quiet /norestart" -Wait -NoNewWindow
    return $true
}

function Ensure-MsMpiVersion {
    param(
        [Parameter(Mandatory=$true)][string]$ExpectedVersion,
        [Parameter(Mandatory=$true)][string]$VcpkgDownloadsDir
    )

    $installed = Get-MsMpiInstalledInfo
    $installedVersion = if ($installed) { $installed.DisplayVersion } else { $null }

    if ($installed -and $installedVersion -eq $ExpectedVersion) {
        Write-Host "Microsoft MPI already installed with expected version $ExpectedVersion."
        return
    }

    if ($installed) {
        Write-Host "Microsoft MPI installed version is $installedVersion, expected $ExpectedVersion. Uninstalling..."
        $uninstallCmd = $installed.QuietUninstallString
        if (-not $uninstallCmd) { $uninstallCmd = $installed.UninstallString }

        $ok = Uninstall-ProgramSilent -uninstallString $uninstallCmd
        if (-not $ok) {
            throw "Could not determine a working uninstall command for Microsoft MPI. Uninstall manually and rerun."
        }
        Write-Host "Uninstall completed."
    } else {
        Write-Host "Microsoft MPI not found. Installing..."
    }

    # Pick the exact installer already downloaded by vcpkg (best option)
    $candidate = Get-ChildItem -Path $VcpkgDownloadsDir -Filter "msmpisetup-$ExpectedVersion*.exe" -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1

    if (-not $candidate) {
        throw "Expected MS-MPI installer not found in $VcpkgDownloadsDir. Run vcpkg once (so it downloads it), or place it there."
    }

    Write-Host "Installing Microsoft MPI from: $($candidate.FullName)"
    $p = Start-Process -FilePath $candidate.FullName `
        -ArgumentList "-unattend","-force" -Wait -PassThru
    # 3010: installed, a restart pending
    if (($p.ExitCode -ne 0) -and ($p.ExitCode -ne 3010)) {
        throw ("The installer of Microsoft MPI failed (exit code " +
               "$($p.ExitCode)).")
    }
    Write-Host "Microsoft MPI installed successfully (expected $ExpectedVersion)."
}

# Microsoft MPI, by which SDDPBlock runs in parallel, with StOpt, at the
# version of the port msmpi of the vcpkg at hand, from the installer that the
# port names: installed if it is not there, and installed again, the old one
# uninstalled, if its version differs
function Install-MsMpi
{
    if (-not (Test-Installed stopt)) { return }
    $msmpiPort = Get-Content -Raw (Join-Path $env:VCPKG_ROOT `
                                   "ports\msmpi\portfile.cmake")
    if ($msmpiPort -notmatch 'set\(MSMPI_VERSION "([^"]+)"\)') {
        throw "no version in the port msmpi of vcpkg"
    }
    $expectedMsmpiVersion = $Matches[1]
    if ($msmpiPort -notmatch '"(https://[^"]*/msmpisetup\.exe)"') {
        throw "no installer in the port msmpi of vcpkg"
    }
    $msmpiUrl = $Matches[1]
    Write-Host "Checking Microsoft MPI installation..."
    $downloadsDir = Join-Path $env:VCPKG_ROOT 'downloads'
    if (-not (Test-Path $downloadsDir)) {
        New-Item -ItemType Directory -Force -Path $downloadsDir | Out-Null
    }
    # the installer that vcpkg downloaded, if it did, else downloaded here
    $msmpiInstaller = Get-ChildItem -Path $downloadsDir `
                          -Filter "msmpisetup-$expectedMsmpiVersion*.exe" `
                          -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $msmpiInstaller) {
        $msmpiInstallerPath = Join-Path $downloadsDir `
                                  "msmpisetup-$expectedMsmpiVersion.exe"
        Invoke-WebRequest -UseBasicParsing -Uri $msmpiUrl `
                          -OutFile $msmpiInstallerPath
    }
    Write-Host "Ensuring Microsoft MPI version $expectedMsmpiVersion..."
    Ensure-MsMpiVersion -ExpectedVersion $expectedMsmpiVersion -VcpkgDownloadsDir $downloadsDir
    Write-Host "... Microsoft MPI is aligned with expected version $expectedMsmpiVersion."
}

# ----- 9. the clone of SMS++ -------------------------------------------------

# The SIDs of the others to whom the access list of $Dir grants the right to
# write in it, to append, to delete a child, or to change the list or the
# owner, by an entry that applies to it (only those of its own with
# -ExplicitOnly), "owner <SID>" if its owner is someone else: the others are
# all but the user, the administrators, the system and the installer of
# Windows, as for the loader of the plugins of SMS++, which does not read a
# table where they may write [see SMSFactoryDir.h in SMS++]
function Get-OtherWriters
{
    param([string]$Dir, [switch]$ExplicitOnly)

    $me = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $trusted = @($me, 'S-1-5-32-544', 'S-1-5-18',
                 ('S-1-5-80-956008885-3418522649-1831038044-1851230218-' +
                  '1271336226'))
    $write = 0x2 -bor 0x4 -bor 0x40 -bor 0x40000 -bor 0x80000 -bor
             0x10000000 -bor 0x40000000
    $sid = [System.Security.Principal.SecurityIdentifier]
    $only = [System.Security.AccessControl.PropagationFlags]::InheritOnly
    $acl = Get-Acl -LiteralPath $Dir
    $others = @()
    $owner = $acl.GetOwner($sid).Value
    if ($trusted -notcontains $owner) { $others += "owner $owner" }
    foreach ($r in $acl.GetAccessRules($true, -not $ExplicitOnly, $sid)) {
        if (($r.AccessControlType -eq 'Allow') -and
            (-not ($r.PropagationFlags -band $only)) -and
            (([int64]$r.FileSystemRights -band $write) -ne 0) -and
            ($trusted -notcontains $r.IdentityReference.Value)) {
            $others += $r.IdentityReference.Value
        }
    }
    return ($others | Select-Object -Unique)
}

# Closes $Dir to the others [see Get-OtherWriters], which C:\ lets create
# and change what is in it, so that the loader of the plugins reads the
# tables of the build tree and of the installation, and no one else puts a
# DLL where a program opens it at run time: the entries inherited and those
# of the others go, the user, the administrators and the system get the
# full control and the Users the right to read, which what is in it
# inherits; made so when it is not there, closed again when it is open
function Protect-Dir
{
    param([string]$Dir)

    if (-not (Test-Path $Dir)) {
        New-Item -ItemType Directory -Path $Dir | Out-Null
    } elseif (-not (Get-OtherWriters $Dir)) {
        return
    } else {
        Write-Host "Others may write in ${Dir}: it is closed to them."
    }
    $others = @(Get-OtherWriters $Dir -ExplicitOnly)
    $owner = $others | Where-Object { $_ -like 'owner *' }
    if ($owner) {
        Stop-With ("$Dir has the $($owner): run takeown /F " +
                   "`"$Dir`" as an administrator, then INSTALL.ps1 " +
                   "again.") 1
    }
    $me = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $remove = @()
    foreach ($o in $others) { $remove += @('/remove:g', "*$o") }
    & icacls $Dir /inheritance:r @remove `
        /grant:r "*${me}:(OI)(CI)F" '*S-1-5-32-544:(OI)(CI)F' `
        '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-545:(OI)(CI)RX' | Out-Null
    $left = Get-OtherWriters $Dir
    if (($LASTEXITCODE -ne 0) -or $left) {
        Stop-With ("icacls could not close $Dir to the others " +
                   "($($left -join ', ')).") 1
    }
}

# Runs $Action, which installs in $Dir, and closes $Dir to the others
# afterwards [see Protect-Dir] if $Action makes it or if it was closed
# before (say, by an earlier run), so that a directory of the user that is
# open stays as it is
function Install-Into
{
    param([string]$Dir, [scriptblock]$Action)

    $closed = (-not (Test-Path $Dir)) -or (-not (Get-OtherWriters $Dir))
    & $Action
    if ($closed -and (Test-Path $Dir)) { Protect-Dir $Dir }
}

# Clone SMS++ into $SMSPP_ROOT with its submodules, or bring the clone up to
# date, at most once per run: it is done before the dependencies that the
# modules install themselves, so that their installers are taken from the
# submodules, at the commits that the umbrella pins [see Invoke-ModuleInstaller]
$script:smsppSynced = $false
function Sync-SMSpp
{
    if ($script:smsppSynced) { return }
    $script:smsppSynced = $true
    $here = Get-Location
    # experiments is private: unless asked for, it is neither fetched nor updated, whatever
    # the local configuration says, so that git never stops to ask for credentials
    $skipExperiments = @()
    if (-not $withExperiments) {
        $skipExperiments = @('-c', 'submodule.experiments.update=none',
                             '-c', 'submodule.experiments.fetchRecurseSubmodules=false')
    }

    # Check if the SMSpp repository already exists
    $exists = Test-Path $SMSPP_ROOT
    Protect-Dir $SMSPP_ROOT
    if ($exists) {
        Set-Location $SMSPP_ROOT
        # a checkout that is on no branch, or on one with no upstream (say,
        # the one of a CI), is left at its commit
        git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "SMSpp already exists. Pulling latest changes..."
            # the submodules are updated below, to the commits pinned
            # the builtin-baseline that a run wrote [see vcpkgBaseline] is
            # put back before the pull, which takes the one of the repository
            Invoke-Native "the pull of SMS++" {
                git checkout -- vcpkg.json
                if ($LASTEXITCODE -eq 0) {
                    git @skipExperiments -c fetch.recurseSubmodules=false pull
                }
            }
        } else {
            Write-Host "SMSpp is on no branch with an upstream: left at its commit."
        }
    } else {
        Write-Host "Repository not found locally. Cloning SMSpp..."
        Invoke-Native "the clone of SMS++" {
            git clone --branch develop `
                https://gitlab.com/smspp/smspp-project.git $SMSPP_ROOT
        }
        Set-Location $SMSPP_ROOT
    }
    # the submodules, the private experiments left out unless asked for
    Invoke-Native "the sync of the submodules" {
        git submodule sync --recursive
    }
    Invoke-Native "the update of the submodules" {
        git @skipExperiments submodule update --init --recursive
    }
    if ($withExperiments) {
        Invoke-Native "the update of experiments" {
            git config submodule.experiments.update checkout
            if ($LASTEXITCODE -eq 0) {
                git submodule update --init experiments
            }
        }
    }
    Set-Location $here
}

# ----- 10. the dependencies that the modules install -------------------------

# Run the installer $Script of the module $Module with the parameters $Extra:
# the copy in the submodule of the checkout of SMS++ (at the commit it pins) if
# there is one, that of $env:SMSPP_INSTALLERS_REF (develop by default) of the
# repository of the module otherwise, downloaded into a file. Every installer
# takes the same parameters [see its header]: -Prefix and -Backend (in $Extra),
# -Toolchain, -Jobs and -EnvFile. The env-file it writes says where the
# dependency is (<NAME>_ROOT, which is kept in $script:RootVars) and its
# programs or DLLs (BINDIR), which go on the system Path.
$script:RootVars = [ordered]@{}
function Invoke-ModuleInstaller
{
    param(
        [Parameter(Mandatory=$true)][string]$Module,
        [Parameter(Mandatory=$true)][string]$Script,
        [hashtable]$Extra = @{}
    )

    $installer = Join-Path $SMSPP_ROOT "$Module\tools\$Script"
    if (-not (Test-Path $installer)) {
        $ref = if ($env:SMSPP_INSTALLERS_REF) { $env:SMSPP_INSTALLERS_REF } else { "develop" }
        $installer = Join-Path $env:TEMP $Script
        Invoke-WebRequest -UseBasicParsing -OutFile $installer -Uri "https://gitlab.com/smspp/$($Module.ToLower())/-/raw/$ref/tools/$Script"
    }
    $envFile = Join-Path $env:TEMP "$Module-$Script.env"
    Remove-Item $envFile -ErrorAction SilentlyContinue
    # 3 is a dependency that the installer does not give on this system,
    # which it says, as in INSTALL.sh; any other failure stops the run
    $global:LASTEXITCODE = 0
    & $installer -Toolchain $Toolchain -Jobs $MAX_JOBS -EnvFile $envFile @Extra
    if (($LASTEXITCODE -ne 0) -and ($LASTEXITCODE -ne 3)) {
        Stop-With "$Module\tools\$Script failed (exit code $LASTEXITCODE)." `
            $LASTEXITCODE
    }
    if (Test-Path $envFile) {
        foreach ($line in Get-Content $envFile) {
            $key, $value = $line -split '=', 2
            if ($key -eq 'BINDIR') {
                Add-ToSystemPath -PathToAdd $value
                $env:Path = "$value;$env:Path"
            } elseif ($key -like '*_ROOT') {
                $script:RootVars[$key] = $value
            }
        }
        Remove-Item $envFile
    }
}

# The installers of the modules that this run calls, in the order of
# packages.tsv: for each dependency that the manager does not give but that
# an installer of a module installs, as its record says
# (@<Module>/<what>[:<backend>]), and that is not skipped, the dependency,
# the module, the installer (install_<what>.ps1) and its parameters
function Get-ModuleInstallers
{
    foreach ($d in (Get-PkgNames dep, opt)) {
        $e = Get-PkgName $d $Manager
        if ($e -notmatch '^@([^/]+)/([^:]+)(:(.+))?$') { continue }
        if (-not (Test-Installed $d)) { continue }
        $module = $Matches[1]
        $what = $Matches[2]
        $extra = @{}
        if ($Matches[4]) { $extra.Backend = $Matches[4] }
        $dir = [Environment]::ExpandEnvironmentVariables(
            (Get-PkgField $d windir))
        if ($dir -notmatch '^[A-Za-z]:\\') { $dir = "C:\$dir" }
        $extra.Prefix = $dir
        [pscustomobject]@{ Name = $d; Module = $module;
                           Script = "install_$what.ps1"; Extra = $extra }
    }
}

# Install the dependencies that a module installs itself, by the installer in
# its tools, before SMS++ is built [see Get-ModuleInstallers]: the back-ends
# of MILPSolver that vcpkg does not give (Gurobi, SCIP, MOSEK, Clarabel), the
# MiniZinc bundle that the FlatZincCSPSolver of CSPBlock runs, and the
# planner Fast Downward that the FastDownwardSolver of PlanningBlock runs, so
# that its tests find them
function Install-ModuleDeps
{
    if (-not $withoutSMSpp) { Sync-SMSpp }
    foreach ($i in Get-ModuleInstallers) {
        Write-Host "Installing or updating $($i.Name) by the installer of $($i.Module)..."
        Install-Into $i.Extra.Prefix {
            Invoke-ModuleInstaller -Module $i.Module -Script $i.Script `
                -Extra $i.Extra
        }
    }
}

# ----- 11. SMS++ -------------------------------------------------------------

# The flags of CMake for SMS++, but the generator: those of the toolchain,
# the C++20 modules off where the toolchain does not build them [see
# toolchains.tsv], the experiments, the features of vcpkg.json [see
# Get-VcpkgFeatures], each module that needs a dependency that is not
# installed (whose record of packages.tsv names it) turned off, and each
# prefix that an installer of a module wrote
function Get-SMSppCmakeArgs
{
    $a = @("-DCMAKE_INSTALL_PREFIX=$SMSPP_ROOT", '-Wno-dev')
    $a += @(Get-TcCmakeArgs $Toolchain)
    if ((Get-TcField $Toolchain modules) -eq 'off') {
        $a += '-DSMSpp_BUILD_MODULE=OFF'
    }
    if ($withExperiments) {
        $a += '-DBUILD_experiments=ON'
    } else {
        $a += '-DBUILD_experiments=OFF'
    }
    $a += @(Get-VcpkgFeatures)
    foreach ($d in (Get-PkgNames dep, opt)) {
        if (Test-Installed $d) { continue }
        foreach ($m in ((Get-PkgField $d modules) -split ',')) {
            if ($m) { $a += "-DBUILD_$m=OFF" }
        }
    }
    foreach ($k in $script:RootVars.Keys) {
        $a += "-D$k=$($script:RootVars[$k] -replace '\\', '/')"
    }
    return $a
}

# Configure, build and install SMS++ in $SMSPP_ROOT, from its clone, with the
# ports of vcpkg at the commit of the vcpkg at hand, or at -vcpkgBaseline,
# and the generator of CMake for the Visual Studio found [see
# Initialize-VisualStudio]; cmake-gui, where there is one and out of a CI,
# lets one choose the modules before the build
function Build-SMSpp
{
    Write-Host "Compiling SMSpp..."

    Sync-SMSpp
    Set-Location $SMSPP_ROOT

    $env:VCPKG_ROOT = $VcpkgHome

    # the ports of vcpkg are those of the vcpkg at hand, pulled above: its
    # commit is written as the builtin-baseline of vcpkg.json, unless
    # -vcpkgBaseline names another one (the baseline in the file is the one
    # the weekly bump of the CI last tried [see deps-bump.yml])
    $ManifestPath = Join-Path $SMSPP_ROOT 'vcpkg.json'
    $Baseline = if ($vcpkgBaseline) { $vcpkgBaseline } else {
        (& git -C $env:VCPKG_ROOT rev-parse HEAD).Trim()
    }
    $manifest = [System.IO.File]::ReadAllText($ManifestPath)
    $manifest = $manifest -replace '"builtin-baseline":\s*"[0-9a-f]+"',
        ('"builtin-baseline": "' + $Baseline + '"')
    $utf8 = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText($ManifestPath, $manifest, $utf8)
    Write-Host "The ports of vcpkg at its commit $Baseline"

    Set-Location $SMSPP_ROOT

    # Configure once using multi-config
    $env:VCPKG_BINARY_SOURCES = 'clear;default' # avoid stale cached binaries
    $env:CMAKE_TOOLCHAIN_FILE = "$env:VCPKG_ROOT/scripts/buildsystems/vcpkg.cmake"
    $env:VCPKG_TARGET_TRIPLET="x64-windows"
    # the generator of CMake for the Visual Studio located above, e.g.
    # "Visual Studio 18 2026", read from the generators that CMake lists, so
    # that no version is written here: the CMake in the PATH, or else the
    # one that comes with Visual Studio, as a CMake older than a Visual
    # Studio does not know its generator. CMAKE_GENERATOR_INSTANCE makes it
    # take that installation where there are more of the same version
    $vsMajor = $vsVersion.Split('.')[0]
    function Find-VsGenerator
    {
        param([string]$Cmake)

        $line = (& $Cmake --help) -match "Visual Studio $vsMajor \d{4}" |
                Select-Object -First 1
        if ($line -match "(Visual Studio $vsMajor \d{4})") {
            return $Matches[1]
        }
        return $null
    }
    $cmakeExe = 'cmake'
    $vsGenerator = Find-VsGenerator -Cmake $cmakeExe
    if (-not $vsGenerator) {
        $cmakeExe = Join-Path $vsInstallPath ("Common7\IDE\" +
            "CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe")
        if (Test-Path $cmakeExe) {
            $vsGenerator = Find-VsGenerator -Cmake $cmakeExe
        }
    }
    if (-not $vsGenerator) {
        Stop-With ("No CMake here has the generator of Visual Studio " +
                   "${vsMajor}: install a newer CMake.") 1
    }
    Write-Host "Configuring with $cmakeExe and the generator $vsGenerator"
    # vcpkg removes the build tree and the package of each port once it is
    # installed, which keeps the disk taken by the build to the installed
    # ports
    $flags = @(Get-SMSppCmakeArgs)
    Invoke-Native "the configuration of SMS++" {
        & $cmakeExe -S . -B 'build' -G $vsGenerator `
            "-DCMAKE_GENERATOR_INSTANCE=$vsInstallPath" `
            '-DVCPKG_INSTALL_OPTIONS=--clean-after-build' @flags
    }
    # run cmake-gui
    $cmakeGuiCmd = Get-Command cmake-gui -ErrorAction SilentlyContinue
    if (-not $cmakeGuiCmd) {
        $cmakeGuiCmd = Get-Command "cmake-gui.exe" -ErrorAction SilentlyContinue
    }
    if (($null -ne $cmakeGuiCmd) -and (-not ($env:CI -eq "true"))) {
        # select submodules, then Configure and Generate the build files
        Start-Process -FilePath $cmakeGuiCmd.Source -ArgumentList 'build' -Wait
    }

    # Build Release
    Invoke-Native "the build of SMS++" {
        & $cmakeExe '--build' 'build' '--config' 'Release' "-j $MAX_JOBS"
    }
    Invoke-Native "the installation of SMS++" {
        & $cmakeExe '--install' 'build' '--config' 'Release'
    }
}

# ----- 12. the environment ---------------------------------------------------

function Add-ToSystemPath
{
    param(
        [Parameter(Mandatory=$true)][string]$PathToAdd
    )

    if (-not (Test-Path $PathToAdd)) {
        Write-Host "Path not found, skipping: $PathToAdd"
        return
    }

    $systemPath = [System.Environment]::GetEnvironmentVariable("Path", [System.EnvironmentVariableTarget]::Machine)

    if ($systemPath -notlike "*$PathToAdd*") {
        $systemPath = "$PathToAdd;$systemPath"
        [System.Environment]::SetEnvironmentVariable("Path", $systemPath, [System.EnvironmentVariableTarget]::Machine)
        Write-Host "Added to system Path: $PathToAdd"
    } else {
        Write-Host "Already in system Path: $PathToAdd"
    }
}

function Update-EnvironmentVariables
{
    param (
        [string]$oldPattern,
        [string]$newValue
    )

    # Escape the old pattern for regex use
    $escapedPattern = [regex]::Escape($oldPattern)

    # Get all environment variables
    $envVars = [System.Environment]::GetEnvironmentVariables([System.EnvironmentVariableTarget]::Machine)

    # Iterate over each environment variable
    foreach ($envVar in $envVars.GetEnumerator()) {
        $envVarName = $envVar.Key
        $envVarValue = $envVar.Value

        # Check if the environment variable value contains the old pattern
        if ($envVarValue -match $escapedPattern) {
            # Replace the old pattern with the new value
            $newEnvVarValue = $envVarValue -replace $escapedPattern, $newValue
            # Update the environment variable
            [System.Environment]::SetEnvironmentVariable($envVarName, $newEnvVarValue, [System.EnvironmentVariableTarget]::Machine)
            Write-Host "Updated $envVarName in the system Path."
        }
    }
    Write-Host "All relevant environment variables have been updated."
}

# SMS++ and the DLLs of the ports of vcpkg on the system Path
function Export-Env
{
    Add-ToSystemPath -PathToAdd "$SMSPP_ROOT\bin"
    Add-ToSystemPath -PathToAdd (Join-Path $SMSPP_ROOT `
        "build\vcpkg_installed\$env:VCPKG_TARGET_TRIPLET\bin")
    refreshenv
}

# ----- the run ---------------------------------------------------------------

# With -dryRun, the plan of the run, and nothing else: the toolchain, the
# programs of Chocolatey and the ports of vcpkg, the dependencies that the
# script and the installers of the modules install and where, and how
# SMS++ is configured
function Write-Plan
{
    Write-Host "INSTALL.ps1 -dryRun: nothing is installed"
    Write-Host "system:     windows ($Manager)"
    Write-Host "toolchain:  $Toolchain"
    Write-Host "method:     $method"
    if ($Manager -eq "msys2") {
        Write-Host "msys2:      $Msys2Root, its packages brought up to date"
        Write-Host ("INSTALL.sh: in a shell of $($Toolchain.ToUpper()), " +
                    "$((Get-ShOptions) -join ' ')")
        return
    }
    Write-Host "root:       $installRoot"
    Write-Host "jobs:       $MAX_JOBS"
    $tools = (Get-TcField $Toolchain tools) -split ','
    Write-Host "programs:   $((Get-PkgList choco $tools) -join ' ')"
    $ports = foreach ($d in (Get-PkgNames core, dep, opt)) {
        if (((Get-PkgField $d role) -eq 'core') -or (Test-Installed $d)) {
            Get-PkgList $Manager @($d)
        }
    }
    Write-Host "packages:   $($ports -join ' ')"
    foreach ($d in "cplex", "torch") {
        if (Test-Installed $d) {
            Write-Host ("{0,-11} by INSTALL.ps1" -f "${d}:")
        }
    }
    Write-Host "msmpi:      by INSTALL.ps1"
    foreach ($i in Get-ModuleInstallers) {
        $b = if ($i.Extra.Backend) { " -Backend $($i.Extra.Backend)" } else { "" }
        Write-Host ("installer:  $($i.Name) by $($i.Module)\tools\" +
                    "$($i.Script)$b -Prefix $($i.Extra.Prefix)")
    }
    if (-not $withoutSMSpp) {
        Write-Host ("SMS++:      $SMSPP_ROOT, by cmake -S . -B build -G " +
                    "<the Visual Studio found> " +
                    "$((Get-SMSppCmakeArgs) -join ' ')")
    }
}

$BoundOptions = $PSBoundParameters
if ($help) {
    if ($PSCommandPath) {
        Get-Help $PSCommandPath -Detailed
    } else {
        Write-Host ("[see the head of INSTALL.ps1 in " +
                    "https://gitlab.com/smspp/smspp-project/-/raw/develop/" +
                    "INSTALL.ps1]")
    }
    exit 0
}
if (-not $env:SMSPP_TOOLCHAINS -or -not $env:SMSPP_PACKAGES) {
    Stop-With "toolchains.tsv and packages.tsv cannot be read." 1
}
if (-not (Get-SystemOs)) {
    Write-Host "This script does not support the detected operating system."
    exit 1
}

# the clone of vcpkg of SMS++, which is set again before SMS++ is built, as
# the environment of the compiler of Visual Studio, which an installer of a
# module may enter, sets it to the vcpkg that comes with Visual Studio
$VcpkgHome = "C:\vcpkg"
$env:VCPKG_ROOT = $VcpkgHome
$SMSPP_ROOT = "$installRoot\smspp-project"

Select-Toolchain
if ((Get-TcField $Toolchain bootstrap) -eq "wsl") {
    Show-WslPointer
    exit 0
}
Test-Options
Select-Jobs
if ($method -eq "build") {
    Write-Host "Building with $MAX_JOBS parallel jobs (-jobs <n> to change it)"
}
if ($dryRun) {
    Write-Plan
    exit 0
}

Set-Location "C:\"
Write-Host "Starting the installation process with the toolchain $Toolchain..."
Initialize-Toolchain
Install-Into $env:VCPKG_ROOT { Install-Packages }
Install-Into "C:\IBM" { Install-Cplex }
Install-Into "C:\torch" { Install-Torch }
Install-MsMpi
Write-Host "Installation of the dependencies completed successfully."
Install-ModuleDeps
if (-not $withoutSMSpp) {
    Build-SMSpp
    Export-Env
}
