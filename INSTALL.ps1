<#
    .SYNOPSIS
    This script installs SMS++ and all its dependencies.

    .DESCRIPTION
    This script performs the installation of SMS++ and all its dependencies.
    If not already present, it clones the smspp-project repositories, then builds and installs them.

    You can use the `-installRoot <your-custom-path>` option to specify your SMS++ custom installation root.
    You can use the `-cplexInstaller <path-to-installer>` option to point to your own CPLEX installer.
    You can use the `-updatevcpkg` option to update the builtin-baseline in vcpkg.json.
    The compiler is that of Visual Studio 2022 or later, or of its Build Tools, with the
    C++ tools: an installation that is there is used (the latest, if there are more), and
    if there is none the script installs the Build Tools of the latest Visual Studio, from
    the bootstrapper of its Stable channel (https://aka.ms/vs/stable/vs_buildtools.exe).
    You can use the `-latestBuildTools` option to install those Build Tools (or bring them
    up to date) and build with them even when another Visual Studio is there.
    You can use the `-withoutCplex` option to skip the installation of CPLEX.
    You can use the `-withoutGurobi` option to skip the installation of Gurobi.
    You can use the `-withoutMosek` option to skip the installation of MOSEK.
    You can use the `-withoutSCIP` option to skip the installation of SCIP.
    You can use the `-withoutClarabel` option to skip the installation of Clarabel, whose C
    interface is built with the Rust toolchain (cargo).
    Note that PIPS-IPM++ (PIPSMILPSolver) is not supported on Windows, so there is no related option.
    Note that HPIPM (HPIPMMILPSolver), which is in no vcpkg registry, is not installed on Windows,
    so there is no related option.
    Note that PERMON (PERMONMILPSolver), which is in no vcpkg registry, is not installed on Windows,
    so there is no related option.
    Note that HiGHS, DAQP, qpOASES, ProxSuite, PIQP, OSQP, qpmad, quadprog, StOpt, abLEMON (the
    port ablemon), LIBSVM and LIBLINEAR come from vcpkg (vcpkg.json), so there are no related options:
    DAQP, PIQP, qpmad, quadprog and ablemon, which the default registry of vcpkg does not carry,
    come from the SMS++ vcpkg registry (https://gitlab.com/smspp/vcpkg-registry). quadprog is
    under the GPL, so that a MILPSolver built with it is too.
    Note that MiniSat comes from vcpkg (vcpkg.json, the port minisat-master-keying), while
    CaDiCaL is not packaged for Windows, so there are no related options: SATBlock is built
    with MiniSATSolver and without CaDiCaLSATSolver.
    Note that RECORD and COMBO use POSIX clocks and 128-bit integers, which MSVC does not have,
    so there are no related options: BinaryKnapsackBlock is built without the Solver that wrap them.
    You can use the `-withoutTorch` option to skip the installation of Torch.
    You can use the `-withoutFlatzinc` option to skip the installation of the FlatZinc
    backend (the MiniZinc bundle) used by FlatZincCSPSolver; CSPBlock still builds without
    it, only solving a CSPBlock through an external solver needs it.
    You can use the `-withoutFastdownward` option to skip the installation of the planner
    Fast Downward used by FastDownwardSolver; PlanningBlock still builds without it.
    The MiniZinc bundle, Fast Downward, and Gurobi, MOSEK, SCIP and Clarabel
    are installed by their modules, by the installers in the tools of CSPBlock,
    PlanningBlock and MILPSolver [see Invoke-ModuleInstaller], taken from the
    clone of SMS++, which is made before them, or from the develop of the
    modules.
    You can use the `-withoutSMSpp` option to skip the installation of SMS++.
    Run again, the script brings up to date what it installed: Clarabel goes to its latest
    release and is built again only when it changed, Gurobi, MOSEK, SCIP and Torch are installed
    again when the version asked for changes (the old installation is set aside, and put back if
    the new one fails), and vcpkg and SMS++ are pulled; CPLEX, whose installer needs a license,
    is never touched once installed.
    You can use the `-withExperiments` option to also fetch and build the private experiments
    submodule, which needs access to its repository; without it the script never touches it.
    You can use the `-withoutDefenderExclusions` option to skip adding the Windows Defender path
    exclusions for the vcpkg and SMS++ directories (added by default to avoid spurious
    "Permission denied" / "File exists" errors when an antivirus locks or quarantines freshly
    built executables; if you run a third-party antivirus you must exclude those paths in it too).

    .AUTHOR
    Donato Meoli

    .NOTES
    Ensure that you run this script using PowerShell as administrator.

    If you encounter an error about script execution policies, use the following command to temporarily allow
    script execution for the current session:

        Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force

    otherwise, you can modify the script execution policy overall in the system by:

        Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope LocalMachine -Force

    .EXAMPLES
    If you are inside the cloned repository:

        .\INSTALL.ps1 -installRoot <your-custom-path> -without<some-dependency>

    If you have not yet cloned the SMS++ repository, you can run the script directly:

        & ([scriptblock]::Create((New-Object System.Net.WebClient).DownloadString('https://gitlab.com/smspp/smspp-project/-/raw/develop/INSTALL.ps1'))) -installRoot <your-custom-path> -without<some-dependency>

#>

# Default values indicating if dependencies should be installed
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
    [switch]$latestBuildTools,
    [switch]$withoutDefenderExclusions,
    [string]$installRoot = "C:\", # Default if not provided
    [string]$cplexInstaller = "" # Path to a user-provided CPLEX installer
)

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

# Detect operating system and execute the appropriate installation function
$OS = [System.Environment]::OSVersion.Platform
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
    choco install git wget -y --limit-output
    choco install cmake --installargs 'ADD_CMAKE_TO_PATH=System' -y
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
        # the version of INSTALL.sh, on which the CI tests BundleSolverML:
        # a new one is taken in both together, as LibTorch changes its C++ API
        $TORCH_VERSION = "2.16.0"
        if (Test-VersionDiffers -Root $Torch_ROOT -Version $TORCH_VERSION) {
            Set-Aside -Root $Torch_ROOT
            try {
                Set-Location "C:\"
                $TORCH_INSTALLER = "libtorch-win-shared-with-deps-$TORCH_VERSION%2Bcpu.zip"
                Invoke-WebRequest -Uri "https://download.pytorch.org/libtorch/cpu/$TORCH_INSTALLER" -OutFile "C:\torch.zip"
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
    # vcpkg
    $expectedMsmpiVersion = "10.1.12498.52"
    Write-Host "Checking Microsoft MPI installation..."
    $downloadsDir = Join-Path $env:VCPKG_ROOT 'downloads'
    if (-not (Test-Path $downloadsDir)) {
        New-Item -ItemType Directory -Force -Path $downloadsDir | Out-Null
    }
    # Optional: ensure the correct installer exists (use vcpkg downloads if present, otherwise download it)
    $msmpiInstaller = Get-ChildItem -Path $downloadsDir -Filter "msmpisetup-$expectedMsmpiVersion*.exe" -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $msmpiInstaller) {
        Write-Host "Expected MS-MPI installer not found in vcpkg downloads. Downloading..."
        $msmpiInstallerPath = Join-Path $downloadsDir "msmpisetup-$expectedMsmpiVersion.exe"
        # This is the same CDN url vcpkg used in your log for .52 (runtime setup)
        $msmpiUrl = "https://download.microsoft.com/download/7/2/7/72731ebb-b63c-4170-ade7-836966263a8f/msmpisetup.exe"
        Invoke-WebRequest -Uri $msmpiUrl -OutFile $msmpiInstallerPath
    }
    else {
        $msmpiInstallerPath = $msmpiInstaller.FullName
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
# its tools, before SMS++ is built: the backends of MILPSolver that vcpkg does
# not give (Gurobi, SCIP, MOSEK, Clarabel), the MiniZinc bundle that the
# FlatZincCSPSolver of CSPBlock runs, and the planner Fast Downward that the
# FastDownwardSolver of PlanningBlock runs, so that its tests find them
if (-not $withoutSMSpp) { Sync-SMSpp }
if (-not $withoutGurobi) {
    Invoke-ModuleInstaller -Module MILPSolver -Script install_milp_backends.ps1 `
        -Extra @{ Backend = "gurobi"; Prefix = "C:\gurobi" }
}
if (-not $withoutMosek) {
    Invoke-ModuleInstaller -Module MILPSolver -Script install_milp_backends.ps1 `
        -Extra @{ Backend = "mosek"; Prefix = "C:\Program Files\Mosek" }
}
if (-not $withoutSCIP) {
    Invoke-ModuleInstaller -Module MILPSolver -Script install_milp_backends.ps1 `
        -Extra @{ Backend = "scip"; Prefix = "C:\Program Files\SCIPOptSuite" }
}
if (-not $withoutClarabel) {
    Invoke-ModuleInstaller -Module MILPSolver -Script install_milp_backends.ps1 `
        -Extra @{ Backend = "clarabel"; Prefix = "C:\clarabel" }
}
if (-not $withoutFlatzinc) {
    Write-Host "Installing or updating the FlatZinc backend (the MiniZinc bundle)..."
    Invoke-ModuleInstaller -Module CSPBlock -Script install_flatzinc_backends.ps1 -Extra @{ Prefix = "C:\minizinc" }
}
if (-not $withoutFastdownward) {
    Write-Host "Installing or updating the planner Fast Downward..."
    Invoke-ModuleInstaller -Module PlanningBlock -Script install_fast_downward.ps1 -Extra @{ Prefix = "C:\fast-downward" }
}

# Install SMSPP
if (-not $withoutSMSpp)
{
    Write-Host "Compiling SMSpp..."

    Sync-SMSpp
    Set-Location $SMSPP_ROOT
    $experimentsFlag = if ($withExperiments) { '-DBUILD_experiments=ON' } else { '-DBUILD_experiments=OFF' }

    $env:VCPKG_ROOT = $VcpkgHome

    # Update builtin-baseline in vcpkg.json to match the current vcpkg commit
    if ($updatevcpkg) {
        $ManifestPath = Join-Path $SMSPP_ROOT 'vcpkg.json'
        $Baseline = (& git -C $env:VCPKG_ROOT rev-parse HEAD).Trim()
        $manifestJson = Get-Content $ManifestPath -Raw | ConvertFrom-Json
        $manifestJson.'builtin-baseline' = $Baseline
        $manifestJson | ConvertTo-Json -Depth 10 | Set-Content $ManifestPath -Encoding UTF8
    }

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
    # no C++20 modules: MSVC stops with an internal error (C1001) on the
    # interfaces of the modules, while the small one of the configuration
    # check builds [see SMS++/cmake/CheckModule.cmake]
    & $cmakeExe -S . -B 'build' -G $vsGenerator `
        "-DCMAKE_GENERATOR_INSTANCE=$vsInstallPath" `
        "-DCMAKE_INSTALL_PREFIX=$SMSPP_ROOT" '-Wno-dev' `
        '-DSMSpp_BUILD_MODULE=OFF' $experimentsFlag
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
