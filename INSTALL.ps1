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
    both next to this script. The compiler is that of Visual Studio 2022 or
    later, or of its Build Tools, with the C++ tools: an installation that
    is there is used (the latest, if there are more), and if there is none
    the script installs the Build Tools of the latest Visual Studio, from the
    bootstrapper of its Stable channel
    (https://aka.ms/vs/stable/vs_buildtools.exe). The programs of the build
    come from Chocolatey, and the libraries from vcpkg (vcpkg.json), whose
    ports are those of the latest vcpkg, whose commit is written as the
    builtin-baseline of vcpkg.json at each run: HiGHS, DAQP, qpOASES,
    ProxSuite, PIQP, OSQP, qpmad, quadprog, StOpt, abLEMON (the port
    ablemon), MiniSat (the port minisat-master-keying), LIBSVM and LIBLINEAR
    among them, DAQP, PIQP, qpmad, quadprog and ablemon from the SMS++ vcpkg
    registry (https://gitlab.com/smspp/vcpkg-registry). quadprog is under
    the GPL, so that a MILPSolver built with it is too. PIPS-IPM++, HPIPM,
    PERMON, CaDiCaL and RECORD are not installed on Windows (RECORD and
    COMBO use POSIX clocks and 128-bit integers, which MSVC does not have),
    so that the Solvers that wrap them are not built. Gurobi, MOSEK, SCIP,
    Clarabel (whose C interface is built with the Rust toolchain, cargo),
    the MiniZinc bundle that the FlatZincCSPSolver of CSPBlock runs and the
    planner Fast Downward that the FastDownwardSolver of PlanningBlock runs
    are installed by the installers in the tools of MILPSolver, CSPBlock and
    PlanningBlock [see Invoke-ModuleInstaller], taken from the clone of
    SMS++, which is made before them, or from the develop of the modules.

    Run again, the script brings up to date what it installed: Clarabel goes
    to its latest release and is built again only when it changed, Gurobi,
    MOSEK, SCIP and Torch are installed again when the version asked for
    changes (the old installation is set aside, and put back if the new one
    fails), and vcpkg and SMS++ are pulled; CPLEX, whose installer needs a
    license, is never touched once installed.

    An argument that is none of the parameters stops the script.

    .PARAMETER installRoot
    Where SMS++ is installed (in <installRoot>\smspp-project), C:\ by
    default.

    .PARAMETER cplexInstaller
    The installer of IBM ILOG CPLEX Optimization Studio, which is never
    downloaded.

    .PARAMETER withoutCplex
    Skips CPLEX; the other -without<Dependency> skip the dependencies of
    the same name (Gurobi, MOSEK, SCIP, Clarabel, Torch, the FlatZinc
    back-end of FlatZincCSPSolver, Fast Downward).

    .PARAMETER withoutSMSpp
    Installs the dependencies only.

    .PARAMETER withExperiments
    Also fetches and builds the private submodule experiments, which needs
    access to its repository; without it the script never touches it.

    .PARAMETER vcpkgBaseline
    The commit of vcpkg whose ports are taken, in place of that of the
    latest vcpkg (-updatevcpkg, which did it on demand, is now the
    default).

    .PARAMETER latestBuildTools
    Installs the Build Tools of the latest Visual Studio (or brings them up
    to date) and builds with them even when another Visual Studio is there.

    .PARAMETER withoutDefenderExclusions
    Does not add the Windows Defender path exclusions for the vcpkg and
    SMS++ directories, which are added by default to avoid spurious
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

    MAX_JOBS in the environment is the number of parallel jobs of the
    builds (by default, the logical processors).

    .EXAMPLE
    .\INSTALL.ps1 -installRoot <your-custom-path> -without<some-dependency>

    Inside the cloned repository.

    .EXAMPLE
    & ([scriptblock]::Create((New-Object System.Net.WebClient).DownloadString('https://gitlab.com/smspp/smspp-project/-/raw/develop/INSTALL.ps1'))) -installRoot <your-custom-path> -without<some-dependency>

    Without a clone of the SMS++ repository.
#>

# The options, given by name only: an argument that is none of them (e.g.,
# the --without-scip of INSTALL.sh) is refused, whereas by position it would
# be taken as the value of the first option that takes a string
# (-vcpkgBaseline), and the next ones as those of the others
[CmdletBinding(PositionalBinding=$false)]
param(
    [switch]$withoutCplex,
    [switch]$withoutGurobi,
    [switch]$withoutMosek,
    [switch]$withoutSCIP,
    [switch]$withoutClarabel,
    [switch]$withoutTorch,
    [switch]$withoutFlatzinc,
    [switch]$withoutFastdownward,
    [switch]$withoutSMSpp,
    [switch]$withExperiments,
    [switch]$updatevcpkg,
    [string]$vcpkgBaseline = "",
    [switch]$latestBuildTools,
    [switch]$withoutDefenderExclusions,
    [string]$installRoot = "C:\", # Default if not provided
    [string]$cplexInstaller = "", # Path to a user-provided CPLEX installer
    [switch]$dryRun,
    [switch]$help
)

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

# Remove trailing backslash from installRoot if present
$installRoot = $installRoot.TrimEnd('\')

# Default value for the maximum number of jobs is the number of logical processors if not already defined
$MAX_JOBS = $env:MAX_JOBS
if (-not $MAX_JOBS) {
    $MAX_JOBS = (Get-CimInstance Win32_Processor | Measure-Object -Property NumberOfLogicalProcessors -Sum).Sum
}

# Set the VCPKG_ROOT environment variable: the clone of vcpkg of SMS++,
# which is set again before SMS++ is built, as the environment of the
# compiler of Visual Studio, which an installer of a module may enter, sets
# it to the vcpkg that comes with Visual Studio
$VcpkgHome = "C:\vcpkg"
$env:VCPKG_ROOT = $VcpkgHome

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
    Start-Process -FilePath $candidate.FullName -ArgumentList "-unattend","-force" -Wait
    Write-Host "Microsoft MPI installed successfully (expected $ExpectedVersion)."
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

# The dependencies of the roles $Role (tool, core, dep, opt) of
# packages.tsv, in the order of its records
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
# environment
function Get-PkgList
{
    param([string]$Manager, [string[]]$Names)

    $list = @()
    foreach ($d in $Names) {
        $p = Get-PkgName $d $Manager
        if ((-not $p) -or ($p -eq '+') -or $p.StartsWith('@')) { continue }
        foreach ($q in $p -split ',') {
            if ($Manager -eq 'msys2') { $q = "$env:MINGW_PACKAGE_PREFIX-$q" }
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
                if ($p -match '^([^\[]+)\[(.*)\]$') {
                    choco install $Matches[1] --installargs $Matches[2] -y `
                        --limit-output
                } else {
                    choco install $p -y --limit-output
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

if (-not $env:SMSPP_TOOLCHAINS -or -not $env:SMSPP_PACKAGES) {
    Write-Error "toolchains.tsv and packages.tsv cannot be read."
    exit 1
}

# Detect the operating system, the toolchain [see toolchains.tsv] and its
# package manager: SMSPP_OS (windows) stands for the system of the machine,
# which -dryRun then plans for
$OS = [System.Environment]::OSVersion.Platform
if ($env:SMSPP_OS -eq "windows") { $OS = "Win32NT" }
$Toolchain = @(Get-TcKeys windows)[0]
$Manager = Get-TcField $Toolchain manager

# Whether the dependency $Name is to be installed, i.e., it has an option
# -without<Name> and it is not given
function Test-Installed
{
    param([string]$Name)

    return (-not (Get-Variable -Name "without$Name" -ValueOnly `
                               -ErrorAction SilentlyContinue))
}

# The installers of the modules that this run calls, in the order of
# packages.tsv: for each dependency that vcpkg does not give but that an
# installer of a module installs, as its record says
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

# With -dryRun, the plan of the run, and nothing else: the toolchain, the
# packages of Chocolatey and the ports of vcpkg, the dependencies that the
# script and the installers of the modules install and where, and how
# SMS++ is configured
if ($dryRun) {
    Write-Host "INSTALL.ps1 -dryRun: nothing is installed"
    Write-Host "system:     Windows ($Manager)"
    Write-Host "toolchain:  $Toolchain"
    Write-Host "root:       $installRoot"
    Write-Host "jobs:       $env:MAX_JOBS"
    $tools = (Get-TcField $Toolchain tools) -split ','
    Write-Host "packages:   $((Get-PkgList choco $tools) -join ' ')"
    Write-Host "ports:      those of vcpkg.json"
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
        $a = @(Get-TcCmakeArgs $Toolchain)
        if ((Get-TcField $Toolchain modules) -eq 'off') {
            $a += '-DSMSpp_BUILD_MODULE=OFF'
        }
        Write-Host ("SMS++:      $installRoot\smspp-project, by cmake -S . " +
                    "-B build -G <the Visual Studio found> $($a -join ' ')")
    }
    exit 0
}

# Detect operating system and execute the appropriate installation function
if ($OS -eq "Win32NT")
{
    Set-Location "C:\"

    Write-Host "Starting the installation process on Windows..."

    # Add Windows Defender path exclusions for the build directories before any build runs
    if (-not $withoutDefenderExclusions) {
        Add-DefenderExclusions -Paths @($env:VCPKG_ROOT, "$installRoot\smspp-project")
    }

    # Visual Studio, or its Build Tools, of version 2022 or later with the
    # C++ tools: an installation that is there is used, and with none, or
    # with -latestBuildTools, the Build Tools of the latest Visual Studio are
    # installed (or brought up to date) by the bootstrapper of its Stable
    # channel, which always installs the latest release, with the workload
    # of the C++ tools and its recommended components (the MSVC compiler,
    # the Windows SDK and the CMake of Visual Studio), unattended
    $vswhere = Join-Path ${env:ProgramFiles(x86)} `
                         "Microsoft Visual Studio\Installer\vswhere.exe"
    $vsTools = "Microsoft.VisualStudio.Component.VC.Tools.x86.x64"
    function Find-VisualStudio
    {
        param([string]$Product = "*", [string]$Range = "[17.0,")

        if (-not (Test-Path $vswhere)) { return $null }
        return (& $vswhere -latest -products $Product -version $Range `
                           -requires $vsTools -property installationPath)
    }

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
            Write-Error ("The bootstrapper of the Build Tools exited with " +
                         "$($p.ExitCode) [see the dd_*.log in $env:TEMP].")
            exit 1
        }
        $vsInstallPath = Find-VisualStudio -Product $buildToolsId
    }
    if (-not $vsInstallPath) {
        Write-Error "Found no Visual Studio 2022 or later with the C++ tools."
        exit 1
    }
    $vsVersion = & $vswhere -path $vsInstallPath `
                            -property installationVersion
    Write-Host "Using Visual Studio $vsVersion at $vsInstallPath"
    # vcpkg builds the ports with the same Visual Studio, not the latest one
    $env:VCPKG_VISUAL_STUDIO_PATH = $vsInstallPath

    # Install basic requirements using Chocolatey
    Write-Host "Installing basic requirements..."
    Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
    if (-not (Test-Path "C:\ProgramData\chocolatey")) {
        Set-ExecutionPolicy Bypass -Scope Process -Force
        [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
        Invoke-Expression ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
        Import-Module $env:ChocolateyInstall\helpers\chocolateyProfile.psm1
        refreshenv
    }
    choco feature disable -n=showDownloadProgress
    # the programs of the toolchain [see toolchains.tsv], which vcpkg does not
    # give
    Install-Pkg choco ((Get-TcField $Toolchain tools) -split ',')
    # Python 3, which builds Fast Downward and runs its driver, if there is
    # none (the alias of the Microsoft Store that Windows may have in the
    # PATH is no Python)
    if (-not $withoutFastdownward) {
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

    # Detect cmake-gui availability
    $cmakeGuiCmd = Get-Command cmake-gui -ErrorAction SilentlyContinue
    if (-not $cmakeGuiCmd) {
        $cmakeGuiCmd = Get-Command "cmake-gui.exe" -ErrorAction SilentlyContinue
    }
    $HAS_CMAKE_GUI = ($null -ne $cmakeGuiCmd) -and (-not ($env:CI -eq "true"))

    # Install vcpkg
    Write-Host "Installing vcpkg..."
    if (-not (Test-Path $env:VCPKG_ROOT)) {
        git clone https://github.com/microsoft/vcpkg.git $env:VCPKG_ROOT
        Set-Location $env:VCPKG_ROOT
        .\bootstrap-vcpkg.bat
    } else {
        Set-Location $env:VCPKG_ROOT
        git pull
        .\bootstrap-vcpkg.bat
    }
    $env:VCPKG_FEATURE_FLAGS = 'manifests,registries'

    # Install CPLEX
    if (-not $withoutCplex) {
        Write-Host "Installing CPLEX..."
        $CPLEX_ROOT = "C:\IBM\ILOG\CPLEX_Studio"
        if (-not (Test-Path $CPLEX_ROOT)) {
            Set-Location "C:\"
            if (-not $cplexInstaller -or -not (Test-Path $cplexInstaller)) {
                Write-Host "CPLEX installer not provided. Download IBM ILOG CPLEX Optimization"
                Write-Host "Studio yourself (e.g. through the IBM Academic Initiative) and either"
                Write-Host "install it manually or re-run with -cplexInstaller <path-to-installer>."
                Write-Host "Skipping CPLEX."
                $withoutCplex = $true
            } else {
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
        } else {
            Write-Host "... CPLEX installed successfully."
        }
    }

    # Gurobi, MOSEK, SCIP and Clarabel are installed by MILPSolver, once
    # SMS++ is cloned [see Invoke-ModuleInstaller]

    # Install Torch
    if (-not $withoutTorch) {
        Write-Host "Installing or updating Torch..."
        $Torch_ROOT = "C:\torch"
        # the version of the record torch of deps.tsv
        $TORCH_VERSION = Get-DepVersion torch
        if (Test-VersionDiffers -Root $Torch_ROOT -Version $TORCH_VERSION) {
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
        } else {
            Write-Host "... Torch already at its version."
        }
    }

    # Install / Upgrade Microsoft MPI, at the version of the port msmpi of
    # the vcpkg at hand, from the installer that the port names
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
    # This enforces the expected version:
    # - If not installed -> install
    # - If installed but different version -> uninstall old + install new
    Write-Host "Ensuring Microsoft MPI version $expectedMsmpiVersion..."
    Ensure-MsMpiVersion -ExpectedVersion $expectedMsmpiVersion -VcpkgDownloadsDir $downloadsDir
    Write-Host "... Microsoft MPI is aligned with expected version $expectedMsmpiVersion."

    Write-Host "Installation completed successfully on Windows."
}
else
{
    Write-Host "This script does not support the detected operating system."
    exit 1
}

# Clone SMS++ into $SMSPP_ROOT with its submodules, or bring the clone up to
# date, at most once per run: it is done before the dependencies that the
# modules install themselves, so that their installers are taken from the
# submodules, at the commits that the umbrella pins [see Invoke-ModuleInstaller]
$SMSPP_ROOT = "$installRoot\smspp-project"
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
    if (Test-Path $SMSPP_ROOT) {
        Set-Location $SMSPP_ROOT
        # a checkout that is on no branch, or on one with no upstream (say,
        # the one of a CI), is left at its commit
        git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "SMSpp already exists. Pulling latest changes..."
            # the submodules are updated below, to the commits pinned
            # the builtin-baseline that a run wrote [see vcpkgBaseline] is
            # put back before the pull, which takes the one of the repository
            git checkout -- vcpkg.json
            git @skipExperiments -c fetch.recurseSubmodules=false pull
        } else {
            Write-Host "SMSpp is on no branch with an upstream: left at its commit."
        }
    } else {
        Write-Host "Repository not found locally. Cloning SMSpp..."
        git clone --branch develop https://gitlab.com/smspp/smspp-project.git $SMSPP_ROOT
        Set-Location $SMSPP_ROOT
    }
    # the submodules, the private experiments left out unless asked for
    git submodule sync --recursive
    git @skipExperiments submodule update --init --recursive
    if ($withExperiments) {
        git config submodule.experiments.update checkout
        git submodule update --init experiments
    }
    Set-Location $here
}

# Run the installer $Script of the module $Module with the parameters $Extra:
# the copy in the submodule of the checkout of SMS++ (at the commit it pins)
# if there is one, that of $env:SMSPP_INSTALLERS_REF (develop by default) of
# the repository of the module otherwise, downloaded into a file. Every
# installer takes the same parameters [see its header]: -Prefix and -Backend
# (in $Extra), -Jobs and -EnvFile. The env-file it writes says where the
# dependency is (<NAME>_ROOT) and its programs or DLLs (BINDIR), which go on
# the system Path.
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
    & $installer -EnvFile $envFile @Extra
    if (Test-Path $envFile) {
        foreach ($line in Get-Content $envFile) {
            $key, $value = $line -split '=', 2
            if ($key -eq 'BINDIR') {
                Add-ToSystemPath -PathToAdd $value
                $env:Path = "$value;$env:Path"
            }
        }
        Remove-Item $envFile
    }
}

# Install the dependencies that a module installs itself, by the installer in
# its tools, before SMS++ is built [see Get-ModuleInstallers]: the back-ends
# of MILPSolver that vcpkg does not give (Gurobi, SCIP, MOSEK, Clarabel), the
# MiniZinc bundle that the FlatZincCSPSolver of CSPBlock runs, and the
# planner Fast Downward that the FastDownwardSolver of PlanningBlock runs, so
# that its tests find them
if (-not $withoutSMSpp) { Sync-SMSpp }
foreach ($i in Get-ModuleInstallers) {
    Write-Host "Installing or updating $($i.Name) by the installer of $($i.Module)..."
    Invoke-ModuleInstaller -Module $i.Module -Script $i.Script -Extra $i.Extra
}

# Install SMSPP
if (-not $withoutSMSpp)
{
    Write-Host "Compiling SMSpp..."

    Sync-SMSpp
    Set-Location $SMSPP_ROOT
    $experimentsFlag = if ($withExperiments) { '-DBUILD_experiments=ON' } else { '-DBUILD_experiments=OFF' }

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
        Write-Error ("No CMake here has the generator of Visual Studio " +
                     "${vsMajor}: install a newer CMake.")
        exit 1
    }
    Write-Host "Configuring with $cmakeExe and the generator $vsGenerator"
    # the toolset and the compilers of the toolchain, and the C++20 modules
    # off where it does not build them [see toolchains.tsv]
    $tcFlags = @(Get-TcCmakeArgs $Toolchain)
    if ((Get-TcField $Toolchain modules) -eq 'off') {
        $tcFlags += '-DSMSpp_BUILD_MODULE=OFF'
    }
    # vcpkg removes the build tree and the package of each port once it is
    # installed, which keeps the disk taken by the build to the installed
    # ports
    & $cmakeExe -S . -B 'build' -G $vsGenerator `
        "-DCMAKE_GENERATOR_INSTANCE=$vsInstallPath" `
        '-DVCPKG_INSTALL_OPTIONS=--clean-after-build' `
        "-DCMAKE_INSTALL_PREFIX=$SMSPP_ROOT" '-Wno-dev' `
        @tcFlags $experimentsFlag
    # run cmake-gui
    if ($HAS_CMAKE_GUI) {
        # select submodules, then Configure and Generate the build files
        Start-Process -FilePath $cmakeGuiCmd.Source -ArgumentList 'build' -Wait
    }

    <## Build Debug
    & cmake '--build' 'build' '--config' 'Debug' "-j $MAX_JOBS"
    & cmake '--install' 'build' '--config' 'Debug'#>

    # Build Release
    & $cmakeExe '--build' 'build' '--config' 'Release' "-j $MAX_JOBS"
    & $cmakeExe '--install' 'build' '--config' 'Release'

    # Add SMSpp to the system PATH
    $SMSPP_BIN = "$SMSPP_ROOT\bin"
    Add-ToSystemPath -PathToAdd $SMSPP_BIN

    $VCPKG_BIN = Join-Path $SMSPP_ROOT "build\vcpkg_installed\$env:VCPKG_TARGET_TRIPLET\bin"
    Add-ToSystemPath -PathToAdd $VCPKG_BIN

    refreshenv
}
