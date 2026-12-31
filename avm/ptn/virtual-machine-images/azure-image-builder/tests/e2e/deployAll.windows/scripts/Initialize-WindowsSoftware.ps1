#requires -Version 6.0

#region Functions
function LogInfo($message) {
    Log 'Info' $message
}

function LogError($message) {
    Log 'Error' $message
}

function LogWarning($message) {
    Log 'Warning' $message
}

function Log {

    <#
    .SYNOPSIS
    Creates a log file and stores logs based on categories with tab seperation

    .PARAMETER category
    Category to put into the trace

    .PARAMETER message
    Message to be loged

    .EXAMPLE
    Log 'Info' 'Message'

    #>

    param (
        [Parameter(Mandatory = $false)]
        [string] $category = 'Info',

        [Parameter(Mandatory = $true)]
        [string] $message
    )

    $date = Get-Date
    $content = "[$date]`t$category`t`t$message`n"
    Write-Verbose $Content -Verbose

    $FilePath = Join-Path ([System.IO.Path]::GetTempPath()) 'log.log'
    if (-not (Test-Path $FilePath)) {
        Write-Verbose "Log file not found, create new in path: [$FilePath]" -Verbose
        $null = New-Item -ItemType 'File' -Path $FilePath -Force
    }
    Add-Content -Path $FilePath -Value $content -ErrorAction 'Stop'
}

function Install-CustomModule {

    <#
    .SYNOPSIS
    Installes given PowerShell modules

    .DESCRIPTION
    Installes given PowerShell modules

    .PARAMETER Module
    Required. Modules to be installed, must be Object
    @{
        Name = 'Name'
        Version = '1.0.0'
        Sha256 = '<reviewed package SHA-256>' # Optional. Omit to skip integrity verification.
    }

    .PARAMETER InstalledModuleList
    Optional. Modules that are already installed on the machine. Can be fetched via 'Get-Module -ListAvailable'

    .EXAMPLE
    Install-CustomModule -Module ($Modules | Where-Object Name -eq 'Pester')

    Installs the locked Pester package after verifying its SHA-256.
    #>

    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory = $true)]
        [Hashtable] $Module,

        [Parameter(Mandatory = $false)]
        [object[]] $InstalledModuleList = @()
    )

    if ($Module.Name -notmatch '^[a-zA-Z0-9][a-zA-Z0-9._-]*$' -or
        $Module.Version -notmatch '^\d+(\.\d+){1,3}$' -or
        ($Module.Sha256 -and $Module.Sha256 -notmatch '^[a-fA-F0-9]{64}$')) {
        LogError('Module [{0}] requires an exact name and stable version; SHA-256 must contain 64 hexadecimal characters when provided.' -f $Module.Name)
        return
    }

    if ($InstalledModuleList | Where-Object { $_.Name -eq $Module.Name -and $_.Version -eq [version] $Module.Version }) {
        LogInfo("Module [$($Module.Name)] is already installed with locked version [$($Module.Version)].")
        return
    }
    if (-not $PSCmdlet.ShouldProcess("Module [$($Module.Name)] version [$($Module.Version)]", 'Install package')) {
        return
    }

    # Remove exsisting module in session
    if (Get-Module $Module.Name -ErrorAction 'SilentlyContinue') {
        try {
            Remove-Module $Module.Name -Force
        } catch {
            LogError('Unable to remove module [{0}] because of exception [{1}]. Stack Trace: [{2}]' -f $Module.Name, $_.Exception, $_.ScriptStackTrace)
        }
    }

    # Install found module
    $moduleImportInputObject = @{
        name       = $Module.Name
        Repository = 'PSGallery'
    }
    if ($Module.Version) {
        $moduleImportInputObject['RequiredVersion'] = $Module.Version
    }

    # Resolve only the locked module name and version.
    $foundModules = @(Find-Module @moduleImportInputObject -ErrorAction Stop)
    if ($foundModules.Count -ne 1 -or $foundModules[0].Name -ne $Module.Name -or
        [version] $foundModules[0].Version -ne [version] $Module.Version) {
        LogError('Repository result does not match locked module [{0} {1}].' -f $Module.Name, $Module.Version)
        return
    }

    foreach ($foundModule in $foundModules) {

        # Check if already installed as required
        if ($alreadyInstalled = $InstalledModuleList | Where-Object { $_.Name -eq $Module.Name }) {
            if ($Module.Version) {
                $alreadyInstalled = $alreadyInstalled | Where-Object { $_.Version -eq $Module.Version }
            } else {
                # Get latest in case of multiple
                $alreadyInstalled = ($alreadyInstalled | Sort-Object -Property Version -Descending)[0]
            }
            LogInfo('[{0}] Module is already installed with version [{1}]' -f $alreadyInstalled.Name, $alreadyInstalled.Version) -Verbose
            continue
        }

        # Check if not to be excluded
        if ($Module.ExcludeModules -and $Module.excludeModules.contains($foundModule.Name)) {
            LogInfo('[{0}] Module is configured to be ignored.' -f $foundModule.Name) -Verbose
            continue
        }

        if ($PSCmdlet.ShouldProcess('Module [{0}]' -f $foundModule.Name, 'Install')) {
            $dependenciesAlreadyAvailable = Get-AreDependenciesAvailable -InstalledModuleList $InstalledModuleList -Module $foundModule
            if ($dependenciesAlreadyAvailable) {
                LogInfo('[{0}] Install module with version [{1}] exluding dependencies.' -f $foundModule.Name, $foundModule.Version) -Verbose
                Install-RawModule -ModuleName $foundModule.Name -ModuleVersion $foundModule.Version -Sha256 $Module.Sha256
            } else {
                LogInfo('[{0}] Install module with version [{1}] including dependencies' -f $foundModule.Name, $foundModule.Version) -Verbose
                foreach ($dependencyName in $Module.Dependencies) {
                    $dependencyModule = @($Modules | Where-Object { $_.Name -eq $dependencyName })
                    if ($dependencyModule.Count -ne 1) {
                        LogError('Module [{0}] requires a unique locked dependency [{1}].' -f $Module.Name, $dependencyName)
                    }
                    Install-CustomModule -Module $dependencyModule[0] -InstalledModuleList (Get-Module -ListAvailable)
                }
                if (-not (Get-AreDependenciesAvailable -InstalledModuleList (Get-Module -ListAvailable) -Module $foundModule)) {
                    LogError('Locked dependencies for module [{0}] are unavailable.' -f $Module.Name)
                }
                Install-RawModule -ModuleName $foundModule.Name -ModuleVersion $foundModule.Version -Sha256 $Module.Sha256
            }
        }

        if ($installed = (Get-Module -Name $foundModule.Name -ListAvailable | Where-Object { $_.Version -eq $foundModule.Version })) {

            # Adding new module to list of 'already installed' modules
            $InstalledModuleList += $installed

            $installPath = Split-Path (Split-Path (Split-Path $installed[0].Path))
            LogInfo('[{0}] Module was installed in path [{2}]' -f $installed[0].Name, $installed[0].Version, $installPath) -Verbose
        } else {
            LogError('Installation of module [{0}] failed' -f $foundModule.Name)
        }
    }
}

function Install-RawModule {
    <#
    .SYNOPSIS
    Install a module without any of its dependencies

    .DESCRIPTION
    Modules are downloaded from the PSGallery and stored in the first path of the PSModulePath environment variable

    .PARAMETER ModuleName
    Mandatory. The name of the module to install

    .PARAMETER ModuleVersion
    Mandatory. The name of the module version to install

    .PARAMETER Sha256
    Optional. The reviewed SHA-256 of the nupkg, checked before extraction.
    When omitted or empty, integrity verification is skipped with a warning.

    .EXAMPLE
    Install-RawModule -ModuleName 'Az.Compute' -ModuleVersion '4.27.0' -Sha256 '<reviewed package SHA-256>'

    Install module 'Az.Compute' in version '4.27.0' in the default PSModule installation path
    #>

    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory)]
        [string] $ModuleName,

        [Parameter(Mandatory)]
        [string] $ModuleVersion,

        [Parameter(Mandatory = $false)]
        [ValidatePattern('^([a-fA-F0-9]{64})?$')]
        [string] $Sha256
    )

    if (-not $PSCmdlet.ShouldProcess("Module [$ModuleName] version [$ModuleVersion]", 'Download and install')) {
        return
    }

    $url = "https://www.powershellgallery.com/api/v2/package/$ModuleName/$ModuleVersion"

    $downloadFolder = Join-Path ([System.IO.Path]::GetTempPath()) ('modulesToInstall-' + [guid]::NewGuid().ToString('N'))
    $downloadPath = Join-Path $downloadFolder "$ModuleName.$ModuleVersion.zip" # Assuming [.zip] instead of [.nupkg]
    $expandedRootPath = Join-Path $downloadFolder 'formattedModules'
    $expandedPath = Join-Path $expandedRootPath (Split-Path $downloadPath -LeafBase)
    $newModuleRootFolder = Join-Path $expandedRootPath $ModuleName
    $newModuleRawVersionFolder = (Join-Path $newModuleRootFolder (Split-Path $expandedPath -Leaf))

    $psModulesPath = ($env:PSModulePath -split ';')[0]

    $finalVersionPath = Join-Path $psModulesPath $ModuleName $ModuleVersion

    try {
        # 1. Download nupkg package
        if (-not (Test-Path $downloadFolder)) {
            if ($PSCmdlet.ShouldProcess("Folder [$downloadFolder]", 'Create')) {
                $null = New-Item $downloadFolder -ItemType 'Directory'
            }
        }
        if (-not (Test-Path $downloadPath)) {
            if ($PSCmdlet.ShouldProcess("From url [$url] to path [$downloadPath]", 'Download')) {
                (New-Object System.Net.WebClient).DownloadFile($Url, $downloadPath)
            }
        }
        if ($Sha256) {
            if ((Get-FileHash -LiteralPath $downloadPath -Algorithm SHA256 -ErrorAction Stop).Hash -ne $Sha256) {
                LogError "SHA-256 mismatch for module [$ModuleName] version [$ModuleVersion]."
                return
            }
        } else {
            LogWarning("No SHA-256 provided for module [$ModuleName] version [$ModuleVersion]; integrity verification is skipped.")
        }

        if ($IsWindows) {
            # Not supported in Linux
            if ($PSCmdlet.ShouldProcess("File in path [$downloadFolder]", 'Unblock')) {
                $null = Unblock-File -Path $downloadPath
            }
        }


        # 2. Expand Achive
        if (-not (Test-Path $expandedPath)) {
            if ($PSCmdlet.ShouldProcess("File [$downloadPath] to path [$expandedPath]", 'Expand/Unzip')) {
                $null = Expand-Archive -Path $downloadPath -DestinationPath $expandedPath -PassThru -ErrorAction Stop
            }
        }

        # 3. Remove files & folders - Optional
        foreach ($fileOrFolderToRemove in @('PSGetModuleInfo.xml', '[Content_Types].xml', '_rels', 'package')) {
            $filePath = Join-Path $expandedPath $fileOrFolderToRemove
            if (Test-Path -LiteralPath $filePath) {
                if ($PSCmdlet.ShouldProcess("Item [$filePath]", 'Remove')) {
                    $null = Remove-Item -LiteralPath $filePath -Force -Recurse -ErrorAction Stop
                }
            }
        }

        # 4. Rename folder

        # Rename-Item -Path $expandedPath -NewName
        if (-not (Test-Path $newModuleRootFolder)) {
            if ($PSCmdlet.ShouldProcess("Folder [$newModuleRootFolder]", 'Create')) {
                $null = New-Item -Path $newModuleRootFolder -ItemType 'Directory'
            }
            if ($PSCmdlet.ShouldProcess("All items from [$expandedPath] to path [$newModuleRootFolder]", 'Move')) {
                $null = Move-Item -LiteralPath $expandedPath -Destination $newModuleRootFolder -Force -ErrorAction Stop
            }
            if ($PSCmdlet.ShouldProcess("Folder [$newModuleRawVersionFolder] to name [$ModuleVersion]", 'Rename')) {
                $null = Rename-Item -Path (Join-Path $newModuleRootFolder (Split-Path $expandedPath -Leaf)) -NewName $ModuleVersion -ErrorAction Stop
            }
        }

        # 5. Move folder
        if (-not (Test-Path $finalVersionPath)) {
            if ($PSCmdlet.ShouldProcess("All items from [$newModuleRootFolder] to path [$psModulesPath]", 'Move')) {
                $null = New-Item -Path (Join-Path $psModulesPath $ModuleName) -ItemType Directory -Force -ErrorAction Stop
                $null = Move-Item -LiteralPath (Join-Path $newModuleRootFolder $ModuleVersion) -Destination $finalVersionPath -ErrorAction Stop
            }
        }
    } catch {
        LogError("Installation of module [$ModuleName] failed: $_")
    } finally {
        if (Test-Path -LiteralPath $downloadFolder) {
            Remove-Item -LiteralPath $downloadFolder -Recurse -Force -ErrorAction Stop
        }
    }
}

function Get-AreDependenciesAvailable {
    <#
    .SYNOPSIS
    Check if all depenencies for a given module are already available in the locked version.

    .DESCRIPTION
    Check if all depenencies for a given module are already available in the locked version.
    Returns '$true' if they are, otherwise '$false'

    .PARAMETER InstalledModuleList
    Optional. A list of already installed modules.

    .PARAMETER Module
    Optional. The module to check the dependencies  for

    .EXAMPLE
    Get-AreDependenciesAvailable -InstalledModuleList (Get-Module -ListAvailable) -Module (Find-Module 'Az.Compute')

    Check if all dependencies of 'Az.Compute' are part of the already installed modules.
    #>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [object[]] $InstalledModuleList = @(),

        [Parameter(Mandatory = $false)]
        [PSCustomObject] $Module
    )

    foreach ($depenency in $Module.dependencies) {

        $dependencyModuleName = $depenency.Name
        $dependencyModuleMinimumVersion = [version] ($depenency.minimumVersion)

        $dependencyModule = @($Modules | Where-Object { $_.Name -eq $dependencyModuleName })
        if ($dependencyModule.Count -ne 1 -or [version] $dependencyModule[0].Version -lt $dependencyModuleMinimumVersion) {
            LogError "Dependency [$dependencyModuleName] requires a compatible locked version."
        }

        $matchingModulesByName = $InstalledModuleList | Where-Object { $_.Name -eq $dependencyModuleName }
        $matchingModules = $matchingModulesByName | Where-Object { ([version] $_.Version) -eq [version] $dependencyModule[0].Version }

        if ($matchingModules.Count -eq 0) {
            return $false
        }
    }

    return $true
}

function Set-PowerShellOutputRedirectionBugFix {

    [CmdletBinding(SupportsShouldProcess)]
    param ()

    $poshMajorVerion = $PSVersionTable.PSVersion.Major

    if ($poshMajorVerion -lt 4) {
        try {
            # http://www.leeholmes.com/blog/2008/07/30/workaround-the-os-handles-position-is-not-what-filestream-expected/ plus comments
            $bindingFlags = [Reflection.BindingFlags] 'Instance,NonPublic,GetField'
            $objectRef = $host.GetType().GetField('externalHostRef', $bindingFlags).GetValue($host)
            $bindingFlags = [Reflection.BindingFlags] 'Instance,NonPublic,GetProperty'
            $consoleHost = $objectRef.GetType().GetProperty('Value', $bindingFlags).GetValue($objectRef, @())
            [void] $consoleHost.GetType().GetProperty('IsStandardOutputRedirected', $bindingFlags).GetValue($consoleHost, @())
            $bindingFlags = [Reflection.BindingFlags] 'Instance,NonPublic,GetField'
            $field = $consoleHost.GetType().GetField('standardOutputWriter', $bindingFlags)

            if ($PSCmdlet.ShouldProcess('OutputWriter field [Out]', 'Set')) {
                $field.SetValue($consoleHost, [Console]::Out)
            }

            [void] $consoleHost.GetType().GetProperty('IsStandardErrorRedirected', $bindingFlags).GetValue($consoleHost, @())
            $field2 = $consoleHost.GetType().GetField('standardErrorWriter', $bindingFlags)

            if ($PSCmdlet.ShouldProcess('OutputWriter field [Error]', 'Set')) {
                $field2.SetValue($consoleHost, [Console]::Error)
            }
        } catch {
            LogInfo( 'Unable to apply redirection fix.')
        }
    }
}

function Get-Downloader {
    param (
        [string]$url
    )

    $downloader = New-Object System.Net.WebClient

    $defaultCreds = [System.Net.CredentialCache]::DefaultCredentials
    if ($null -ne $defaultCreds) {
        $downloader.Credentials = $defaultCreds
    }

    if ($env:chocolateyIgnoreProxy -eq 'true') {
        Write-Debug 'Explicitly bypassing proxy due to user environment variable'
        $downloader.Proxy = [System.Net.GlobalProxySelection]::GetEmptyWebProxy()
    } else {
        # check if a proxy is required
        $explicitProxy = $env:chocolateyProxyLocation
        $explicitProxyUser = $env:chocolateyProxyUser
        $explicitProxyPassword = $env:chocolateyProxyPassword
        if ($null -ne $explicitProxy -and $explicitProxy -ne '') {
            # explicit proxy
            $proxy = New-Object System.Net.WebProxy($explicitProxy, $true)
            if ($null -ne $explicitProxyPassword -and $explicitProxyPassword -ne '') {
                $passwd = ConvertTo-SecureString $explicitProxyPassword -AsPlainText -Force
                $proxy.Credentials = New-Object System.Management.Automation.PSCredential ($explicitProxyUser, $passwd)
            }

            Write-Debug "Using explicit proxy server '$explicitProxy'."
            $downloader.Proxy = $proxy

        } elseif (-not $downloader.Proxy.IsBypassed($url)) {
            # system proxy (pass through)
            $creds = $defaultCreds
            if ($null -eq $creds) {
                Write-Debug 'Default credentials were null. Attempting backup method'
                $cred = Get-Credential
                $creds = $cred.GetNetworkCredential()
            }

            $proxyaddress = $downloader.Proxy.GetProxy($url).Authority
            Write-Debug "Using system proxy server '$proxyaddress'."
            $proxy = New-Object System.Net.WebProxy($proxyaddress)
            $proxy.Credentials = $creds
            $downloader.Proxy = $proxy
        }
    }

    return $downloader
}

function Get-DownloadString {
    param (
        [string]$url
    )
    $downloader = Get-Downloader $url

    return $downloader.DownloadString($url)
}

function Get-DownloadedFile {
    param (
        [string]$url,
        [string]$file
    )
    LogInfo( "Downloading $url to $file")
    $downloader = Get-Downloader $url

    $downloader.DownloadFile($url, $file)
}

function Set-SecurityProtocol {

    [CmdletBinding(SupportsShouldProcess)]
    param (
    )

    # Attempt to set highest encryption available for SecurityProtocol.
    # PowerShell will not set this by default (until maybe .NET 4.6.x). This
    # will typically produce a message for PowerShell v2 (just an info
    # message though)
    try {
        # Set TLS 1.2 (3072), then TLS 1.1 (768), then TLS 1.0 (192), finally SSL 3.0 (48)
        # Use integers because the enumeration values for TLS 1.2 and TLS 1.1 won't
        # exist in .NET 4.0, even though they are addressable if .NET 4.5+ is
        # installed (.NET 4.5 is an in-place upgrade).
        if ($PSCmdlet.ShouldProcess('Security protocol', 'Set')) {
            [System.Net.ServicePointManager]::SecurityProtocol = 3072 -bor 768 -bor 192 -bor 48
        }
    } catch {
        LogInfo( 'Unable to set PowerShell to use TLS 1.2 and TLS 1.1 due to old .NET Framework installed. If you see underlying connection closed or trust errors, you may need to do one or more of the following: (1) upgrade to .NET Framework 4.5+ and PowerShell v3, (2) specify internal Chocolatey package location (set $env:chocolateyDownloadUrl prior to install or host the package internally), (3) use the Download + PowerShell method of install. See https://chocolatey.org/install for all install options.')
    }
}

function Install-Choco {

    LogInfo( 'Install choco')

    LogInfo( 'Invoke install.ps1 content')
    $chocTempDir = Join-Path ([System.IO.Path]::GetTempPath()) 'chocolatey'
    $tempDir = Join-Path $chocTempDir 'chocInstall'
    if (-not [System.IO.Directory]::Exists($tempDir)) { [void][System.IO.Directory]::CreateDirectory($tempDir) }
    $file = Join-Path $tempDir 'chocolatey.zip'

    Set-PowerShellOutputRedirectionBugFix

    Set-SecurityProtocol

    LogInfo( 'Getting latest version of the Chocolatey package for download.')
    $url = 'https://chocolatey.org/api/v2/Packages()?$filter=((Id%20eq%20%27chocolatey%27)%20and%20(not%20IsPrerelease))%20and%20IsLatestVersion'
    [xml]$result = Get-DownloadString $url
    $url = $result.feed.entry.content.src

    # Download the Chocolatey package
    LogInfo("Getting Chocolatey from $url.")
    Get-DownloadedFile $url $file

    # Determine unzipping method
    # 7zip is the most compatible so use it by default
    $7zaExe = Join-Path $tempDir '7za.exe'
    $unzipMethod = '7zip'
    if ($env:chocolateyUseWindowsCompression -eq 'true') {
        LogInfo( 'Using built-in compression to unzip')
        $unzipMethod = 'builtin'
    } elseif (-not (Test-Path ($7zaExe))) {
        LogInfo( 'Downloading 7-Zip commandline tool prior to extraction.')
        # download 7zip
        Get-DownloadedFile 'https://chocolatey.org/7za.exe' "$7zaExe"
    }

    # unzip the package
    LogInfo("Extracting $file to $tempDir...")
    if ($unzipMethod -eq '7zip') {
        LogInfo('Unzip with 7zip')
        $params = "x -o`"$tempDir`" -bd -y `"$file`""
        # use more robust Process as compared to Start-Process -Wait (which doesn't
        # wait for the process to finish in PowerShell v3)
        $process = New-Object System.Diagnostics.Process
        $process.StartInfo = New-Object System.Diagnostics.ProcessStartInfo($7zaExe, $params)
        $process.StartInfo.RedirectStandardOutput = $true
        $process.StartInfo.UseShellExecute = $false
        $process.StartInfo.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden
        $process.Start() | Out-Null
        $process.BeginOutputReadLine()
        $process.WaitForExit()
        $exitCode = $process.ExitCode
        $process.Dispose()
        $errorMessage = "Unable to unzip package using 7zip. Perhaps try setting `$env:chocolateyUseWindowsCompression = 'true' and call install again. Error:"
        switch ($exitCode) {
            0 { LogInfo('Processed zip'); break }
            1 { throw "$errorMessage Some files could not be extracted" }
            2 { throw "$errorMessage 7-Zip encountered a fatal error while extracting the files" }
            7 { throw "$errorMessage 7-Zip command line error" }
            8 { throw "$errorMessage 7-Zip out of memory" }
            255 { throw "$errorMessage Extraction cancelled by the user" }
            default { throw "$errorMessage 7-Zip signalled an unknown error (code $exitCode)" }
        }
    } else {
        LogInfo('Unzip without 7zip')
        if ($PSVersionTable.PSVersion.Major -lt 5) {
            try {
                $shellApplication = New-Object -com shell.application
                $zipPackage = $shellApplication.NameSpace($file)
                $destinationFolder = $shellApplication.NameSpace($tempDir)
                $destinationFolder.CopyHere($zipPackage.Items(), 0x10)
            } catch {
                throw "Unable to unzip package using built-in compression. Set `$env:chocolateyUseWindowsCompression = 'false' and call install again to use 7zip to unzip. Error: `n $_"
            }
        } else {
            $null = Expand-Archive -Path $file -DestinationPath $tempDir -Force -PassThru
        }
    }

    # Call chocolatey install
    LogInfo( 'Installing chocolatey on this machine')
    $toolsFolder = Join-Path $tempDir 'tools'
    $chocInstallPS1 = Join-Path $toolsFolder 'chocolateyInstall.ps1'

    & $chocInstallPS1

    LogInfo( 'Ensuring chocolatey commands are on the path')
    $chocInstallVariableName = 'ChocolateyInstall'
    $chocoPath = [Environment]::GetEnvironmentVariable($chocInstallVariableName)
    if ($null -eq $chocoPath -or $chocoPath -eq '') {
        $chocoPath = "$env:ALLUSERSPROFILE\Chocolatey"
    }

    if (-not (Test-Path ($chocoPath))) {
        $chocoPath = "$env:SYSTEMDRIVE\ProgramData\Chocolatey"
    }

    $chocoExePath = Join-Path $chocoPath 'bin'

    if ($($env:Path).ToLower().Contains($($chocoExePath).ToLower()) -eq $false) {
        $env:Path = [Environment]::GetEnvironmentVariable('Path', [System.EnvironmentVariableTarget]::Machine)
    }

    LogInfo( 'Ensuring chocolatey.nupkg is in the lib folder')
    $chocoPkgDir = Join-Path $chocoPath 'lib\chocolatey'
    $nupkg = Join-Path $chocoPkgDir 'chocolatey.nupkg'
    if (-not [System.IO.Directory]::Exists($chocoPkgDir)) { [System.IO.Directory]::CreateDirectory($chocoPkgDir); }
    Copy-Item "$file" "$nupkg" -Force -ErrorAction SilentlyContinue
}


function Uninstall-AzureRM {
    <#
    .SYNOPSIS
    Removes AzureRM from system

    .EXAMPLE
    Uninstall-AzureRM
    Removes AzureRM from system

    #>

    LogInfo('Remove Modules from context start')
    Get-Module 'AzureRM.*' | Remove-Module
    LogInfo('Remaining AzureRM modules: {0}' -f ((Get-Module 'AzureRM.*').Name -join ' | '))
    LogInfo('Remove Modules from context end')

    # Uninstall AzureRm Modules
    try {
        Get-Module 'AzureRm.*' -ListAvailable | Uninstall-Module -Force
    } catch {
        LogError("Unable to remove AzureRM Module: $($_.Exception) found, $($_.ScriptStackTrace)")
    }

    try {
        $AzureRMModuleFolder = 'C:\Program Files (x86)\Microsoft SDKs\Azure\PowerShell\ResourceManager\AzureResourceManager'
        if (Test-Path $AzureRMModuleFolder) {
            $null = Remove-Item $AzureRMModuleFolder -Force -Recurse
            LogInfo("Removed $AzureRMModuleFolder")
        }
    } catch {
        LogError("Unable to remove $AzureRMModuleFolder")
    }

    LogInfo('Remaining installed AzureRMModule: {0}' -f ((Get-Module 'AzureRM.*' -ListAvailable).Name -join ' | '))
}

function Copy-FileAndFolderList {

    param(
        [string] $sourcePath,
        [string] $targetPath
    )

    $itemsFrom = Get-ChildItem $sourcePath
    foreach ($item in $itemsFrom) {
        if ($item.PSIsContainer) {
            $subsourcePath = $sourcePath + '\' + $item.BaseName
            $subtargetPath = $targetPath + '\' + $item.BaseName
            $null = Copy-FileAndFolderList -sourcePath $subsourcePath -targetPath $subtargetPath
        } else {
            $sourceItemPath = $sourcePath + '\' + $item.Name
            $targetItemPath = $targetPath + '\' + $item.Name
            if (-not (Test-Path $targetItemPath)) {
                # only copies non-existing files
                if (-not (Test-Path $targetPath)) {
                    # if folder doesn't exist, creates it
                    $null = New-Item -ItemType 'directory' -Path $targetPath
                }
                $null = Copy-Item $sourceItemPath $targetItemPath
            } else {
                Write-Verbose "[$sourceItemPath] already exists"
            }
        }
    }
}
#endregion

$StartTime = Get-Date
$progressPreference = 'SilentlyContinue'
LogInfo('###############################################')
LogInfo('#   Entering Initialize-WindowsSoftware.ps1   #')
LogInfo('###############################################')

LogInfo( 'Set Execution Policy')
Set-ExecutionPolicy Bypass -Scope Process -Force

#######################
##   Install Choco    #
#######################
LogInfo('Install-Choco start')
$null = Install-Choco

LogInfo("Enable Choco's global confirmation")
choco feature enable -n allowGlobalConfirmation # Enable automatic confirmation for installations
LogInfo('Install-Choco end')

##########################
##   Install Azure CLI   #
##########################
LogInfo('Install azure cli start')
$null = choco install azure-cli -y -v
LogInfo('Install azure cli end')

###########################
##   Install BICEP CLI   ##
###########################
LogInfo('Install BICEP start')
choco install bicep
LogInfo('Install BICEP end')

###############################
##   Install Extensions CLI   #
###############################

LogInfo('Install cli exentions start')
$Extensions = @(
    'azure-devops'
)
foreach ($extension in $Extensions) {
    if ((az extension list-available -o json | ConvertFrom-Json).Name -notcontains $extension) {
        Write-Verbose "Adding CLI extension '$extension'"
        az extension add --name $extension
    }
}
LogInfo('Install cli exentions end')

##########################
##   Install Az Bicep    #
##########################
LogInfo('Install az bicep exention start')
az bicep install
LogInfo('Install az bicep exention end')

########################
##   Install docker    #
########################
LogInfo('Install docker start')
choco install docker
LogInfo('Install docker end')

#########################
##   Install Kubectl    #
#########################
LogInfo('Install kubectl start')
$null = choco install kubernetes-cli -y -v
LogInfo('Install kubectl end')

########################
##   Install Docker    #
########################
LogInfo('Install docker start')
$null = choco install docker -y -v
# $null = choco install docker-desktop
LogInfo('Install docker end')

#################################
##   Install PowerShell Core    #
#################################
LogInfo('Install powershell core start')
$null = choco install powershell-core -y -v
LogInfo('Install powershell core end')

###########################
##   Install Terraform   ##
###########################
LogInfo('Install Terraform start')
$null = choco install terraform -y -v
LogInfo('Install Terraform end')

#######################
##   Install Nuget   ##
#######################
LogInfo('Update Package Provider Nuget start')
$null = Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force
LogInfo('Update Package Provider Nuget end')

#######################
##   Install AzCopy   #
#######################
LogInfo('Install az copy start')
Invoke-WebRequest -Uri 'https://aka.ms/downloadazcopy-v10-windows' -OutFile 'AzCopy.zip' -UseBasicParsing
$null = Expand-Archive './AzCopy.zip' './AzCopy' -Force -PassThru
Get-ChildItem './AzCopy/*/azcopy.exe' | Move-Item -Destination 'C:\Users\user\AzCopy\AzCopy.exe'
$userenv = [System.Environment]::GetEnvironmentVariable('Path', 'User')
[System.Environment]::SetEnvironmentVariable('PATH', $userenv + ';C:\Users\user\AzCopy', 'User')
LogInfo('Install az copy end')

###############################
##   Install PowerShellGet   ##
###############################
LogInfo('Install latest PowerShellGet start')
$null = Install-Module 'PowerShellGet' -Force
LogInfo('Install latest PowerShellGet end')

LogInfo('Import PowerShellGet start')
$null = Import-PackageProvider PowerShellGet -Force
LogInfo('Import PowerShellGet end')

####################################
##   Install PowerShell Modules   ##
####################################
$Modules = @(
    # Candidate versions and SHA-256 values from the approved proxy; review updates together.
    @{ Name = 'Pester'; Version = '5.7.1'; Sha256 = '4A27904C6814A5FBE4758F8E49861F6A1994AEE77B71165A5C43C0371BA6C580'; Dependencies = @() },
    @{ Name = 'PSScriptAnalyzer'; Version = '1.25.0'; Sha256 = '14E634C828EB98EFB9F40B2918BA90F139ED5ECCDF663A2A747736D996995D60'; Dependencies = @() },
    @{ Name = 'powershell-yaml'; Version = '0.4.12'; Sha256 = 'D4602BC7A4A093766520422D53CA8B09ACDE162286FAE11E2EE6C8EDFEA07810'; Dependencies = @() },
    @{ Name = 'Logging'; Version = '4.8.5'; Sha256 = '4661D44197DAEDFEE7EB251781646EE2A52541F812207FA2013A557528BF47D1'; Dependencies = @() },
    @{ Name = 'PoshRSJob'; Version = '1.7.4.4'; Sha256 = '7DC59805BC9476992733CDE20CC57DD3051E3B454B1E3E9512FAC8C1F764B9DA'; Dependencies = @() },
    @{ Name = 'ThreadJob'; Version = '2.1.0'; Sha256 = '914B4CBDE1E189CDF782878AFD9D2C6869DE9644F1E99B93DCD0BFFEBC5BB805'; Dependencies = @('Microsoft.PowerShell.ThreadJob') },
    @{ Name = 'JWTDetails'; Version = '1.0.3'; Sha256 = '8B40F95BD606B92EC5447080FD3C6AD381ABD7FE999251BF116FD1CC44FA7E90'; Dependencies = @() },
    @{ Name = 'OMSIngestionAPI'; Version = '1.6.0'; Sha256 = '9BC7FDD9CFA41C76E6FE9957EAFE95B075B4455D9F686BE47BA629642E66B24B'; Dependencies = @() },
    @{ Name = 'Az.Accounts'; Version = '5.5.5'; Sha256 = '53A3BEF479550D3557C324F4CDE9726724A56ED7A367A24ED2CA6630C3A0498F'; Dependencies = @() },
    @{ Name = 'Az.Advisor'; Version = '3.0.0'; Sha256 = '1077D6B978CE4EF4E2A5A8E524E135B9C14A3BD9FE86B89EAD5125F8415F2132'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Aks'; Version = '7.2.2'; Sha256 = '74B85E1A301A6B2C11F1D8AC03C762CAD5CE4D6EEB3A64E8F9F849C444AFF68D'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.AnalysisServices'; Version = '1.3.0'; Sha256 = '8419D8F54DA2BFA14164F3894482EE3DEC2C7C760A0C7D37CEFDD52B2E4D67F7'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.ApiManagement'; Version = '4.2.2'; Sha256 = 'E2F617FD3E5F7406B70B58496D146303FB89F56466478D0745B4582458495C06'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.App'; Version = '2.0.1'; Sha256 = 'E71F1C975469664C67E1B1790A6F6816B64FAD222A2B4B5322D941819BD884F6'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.AppConfiguration'; Version = '2.2.0'; Sha256 = '34E656CFAA57C65565FDFAA61212198B474B7CB18B93B793306D653A8552A6BE'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.ApplicationInsights'; Version = '3.0.0'; Sha256 = 'C8B21D69D756C85C92080DC41F21B85B9FCC5369B5B246722F791B3A39DC3447'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.ArcResourceBridge'; Version = '2.0.0'; Sha256 = '305165B6FAAAA3275FB1D76CDB97A5911F10ADA551875D9D5F254EF02AFF154F'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.ArizeAI'; Version = '1.0.0'; Sha256 = 'B8BD121559C566619795EDE0367E20BB8724756920623686860D46F6804A4D6C'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Attestation'; Version = '3.1.0'; Sha256 = '1CD005E8D477065D627E94FF25DE8E94169BF363245D3A4E1D8D401B84FECF51'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Automanage'; Version = '2.0.0'; Sha256 = '3B30F7661274E5051444121175753AC39E211361FAF59EE1E2668306BA32743D'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Automation'; Version = '1.13.0'; Sha256 = '0990336396A76188B0F443B94228D015553B34ED2295692285C75DB61AD39C9D'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Batch'; Version = '4.1.3'; Sha256 = 'A29F7716A6EE7D4E1668B98B7149AC6AA51E4A332D18450A517088161CACB5EC'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Billing'; Version = '2.3.0'; Sha256 = '135C9277060115A17B4006090AD2C09C3CB3AA093779C8987BFB4FDBB5A22D80'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Cdn'; Version = '7.0.0'; Sha256 = '5B3E4B480110A76DF6157099D0AEFE7C9F72078D0E3947EE08A929253449C076'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.CloudService'; Version = '3.0.0'; Sha256 = 'F3CE194BAF49197F1940DB31B8EE2969F3D98CC00C312954BCE9E2212217F458'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.CognitiveServices'; Version = '1.17.1'; Sha256 = '8C2A3DA19F85A0EA40637790F951259963ED6B2328F477622D69E6DCC65B7938'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Compute'; Version = '11.12.0'; Sha256 = '32697724B2593A89B3DDAB57A425C6A812EA14A981C1B41E594FE77A76E96EA9'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.ConfidentialLedger'; Version = '2.0.0'; Sha256 = 'F2FBEE72A74E640FDFCB2BA61364064673A36ECE473463B915F013A47BB15C07'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.ConnectedMachine'; Version = '1.2.0'; Sha256 = '6D436D13B9CAC1DC6D82CEFB02B160C5F2039C468E1C0C1C7F178144DD87CBED'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.ContainerInstance'; Version = '5.1.0'; Sha256 = 'FC891959D507A9B39D903D8FF7AEA59F564252BB7407E8FB8C7BA74D23AF630A'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.ContainerRegistry'; Version = '5.2.1'; Sha256 = '957CB262CFF17E859A00DB0106BF3AE8D77DFF30B7FEAC913B69C738F08C824F'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.CosmosDB'; Version = '1.22.0'; Sha256 = '756EE3BDB3D4CB731ADB5751AB5A46E9BBD438CC46D23C14666C929BD4A44F4C'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.DataBoxEdge'; Version = '1.3.0'; Sha256 = '10546114E8A6F5F0CBE7FB9B9243E9DCE0EE3D507DD5268CB2E8C33510F3AD1D'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Databricks'; Version = '2.0.0'; Sha256 = '06CE1CD515259157A8D047439BD3668F2A61BFA79A36A58259E1037551580A14'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.DataFactory'; Version = '1.20.2'; Sha256 = 'CBAE389F709496213C60972B9FC12CF9474549AF85ADB1FEC7FCFAB2BEE5D062'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.DataLakeAnalytics'; Version = '1.2.0'; Sha256 = '940038E15CBEA528DD362BD2B24520DCE44C96441DE12C4601A15337BF5C4A59'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.DataLakeStore'; Version = '1.6.0'; Sha256 = 'E1356570DA2B12F2D86DD7A6033BB5CF03800F20953694CDF3CE03B712039C1F'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.DataMigration'; Version = '1.1.1'; Sha256 = '7C3F6F8419ECC53F4C7A9A3AEEF91070ACBFD1468320586396F68C80A4BFEBA1'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.DataProtection'; Version = '3.1.1'; Sha256 = '9C307C10AB536F83BC7E76EDC9B62849B6025BFBD67DC7F145F92F5670A0CAE1'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.DataShare'; Version = '1.2.0'; Sha256 = 'A4463F20FFAE345432110B399EED8B99BC9875BDF80D31C71497BD55F57FA5B1'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.DataTransfer'; Version = '1.0.0'; Sha256 = '332975AA80ACEC56948467A7A16D1F03C423CF39CBC288F55B0C3875704BED05'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.DesktopVirtualization'; Version = '6.0.0'; Sha256 = '9A18893336CA89DE78BB624695B51D5C6939BC3AC5A927E3A3CB029D62B04EF5'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.DevCenter'; Version = '3.0.0'; Sha256 = '32AD14E7C1B5EA620638177350DA54D56F0BEEACD20EAF64069982A26C04F39A'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.DeviceRegistry'; Version = '1.0.0'; Sha256 = 'DB9A89590383B4BF85A2126D888FC29A8B4062478CFEF429A0C80AFB8C0A81E7'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.DevTestLabs'; Version = '1.2.0'; Sha256 = '294AC4C7AC6C2ACAFE3865CD86B05D4658C76CA0F684F181845B306C081BADE6'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Dns'; Version = '2.2.0'; Sha256 = '6D47B1B4A40875CB48D9DA43803BAE22AC7F859EA33EF5CF969370737FAEB698'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.DnsResolver'; Version = '2.0.0'; Sha256 = '63C8DCB06D9D30FB48014FF55DF706C8D84C96E52160ED1E2A09B74EDAE609D3'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.ElasticSan'; Version = '1.7.0'; Sha256 = 'CF4ECD93B594A88EA7FCD68EC69E8986EC12C05B3F7C3C487B490020E2FDF367'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.EventGrid'; Version = '2.3.0'; Sha256 = '77EFFD46DB250A3F07429D7B6058861528D56C73F0BFBE3B3FE826AA80B6599C'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.EventHub'; Version = '5.8.0'; Sha256 = '93A9A6E5F5E44400F144C6120EE8971FB62D58AEDD60091FC0ECF82641BCF91D'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Fabric'; Version = '1.0.0'; Sha256 = 'A01C206DFAB90C182679D3C11CC9EDDC13B48D5A553ECB3E7DC6AB75EBA6F668'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.FirmwareAnalysis'; Version = '1.0.0'; Sha256 = '93FB00BE7E40EB37F44CAC882CA3ED6EEE8EE038B670A441172086FB482404F7'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.FrontDoor'; Version = '2.3.0'; Sha256 = '658F6E496A31B13421A852E8A9B722E914D451A2258FADCD81BFE9E78B9DAFBD'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Functions'; Version = '5.0.1'; Sha256 = 'AF4FD72DAAE063FE4CA2AA90C5345FA6FBBCC8A1406E5530C89840B60CA366CB'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.HDInsight'; Version = '6.5.0'; Sha256 = 'AC03FD7B951D504E59E143C7B93ED02E0999043FDE11C1BAD8FA428628038B37'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.HealthcareApis'; Version = '3.0.0'; Sha256 = 'E163728FE3ED30B538944948D12229A920E99EBA20A652A21FCE62D2DBE5CA57'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.HealthDataAIServices'; Version = '1.0.0'; Sha256 = '064E51A677D0B857031543414305AFAA53A4219558311A9087F0968185CF0CA0'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.ImageBuilder'; Version = '0.5.0'; Sha256 = '86A8E29D5327E9D725C05BD8C726E10529C1F50EDD6E5561CA32D7005015CE32'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.IotHub'; Version = '2.9.3'; Sha256 = '60FB8389942534B88050051D6512FF99C8108A5513841946D8DD606D7F0CB6FC'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.KeyVault'; Version = '6.6.2'; Sha256 = 'BDA0942EA2BC6D2944516A73831ED2BEC12667A1FCB6B261B7E827C1E43C9D5C'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Kusto'; Version = '3.1.0'; Sha256 = 'B94BEF55E7FEDD35B570C11071FE682DF3B9F46E94490A1B06555918DF8071EE'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.LambdaTest'; Version = '1.0.0'; Sha256 = '506EC37E38F59EC7310AFCB1C234A8B54A32939D6E6EF74302446381BD9FE923'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.LoadTesting'; Version = '2.0.0'; Sha256 = 'D459FA60E0D4487041810A5392B5A38506E093A74F93B40DC00F8551B0AE1E38'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.LogicApp'; Version = '1.7.0'; Sha256 = 'BDA598A1EC1633BDFD43621BDCA7589C7F396C0CC665AB88DFB218D37C967E4F'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.MachineLearning'; Version = '1.3.0'; Sha256 = '7F3D75EE2DF5907A54D0DE0AA6CF1FBF1EC270D678D437A8862292D5D357804D'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.MachineLearningServices'; Version = '2.0.0'; Sha256 = '48A8F2FC8B8D57934B25773B30189A7D77EB4D3BBC1EE0AB94951905AF509965'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Maintenance'; Version = '1.7.1'; Sha256 = '933D1CE165A29A4C2059326A8536D114307D365897E5803E1BF8FA6B6126D669'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.ManagedServiceIdentity'; Version = '2.1.0'; Sha256 = '79C003480E56C64A496C3A200D76C98338AF42903B635141DDC58178FBEA9E2A'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.ManagedServices'; Version = '4.0.0'; Sha256 = '1927FF963D54DF0857059EB3A5A675B5512800CF41A68B92869567AFB4840856'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.MarketplaceOrdering'; Version = '2.2.0'; Sha256 = 'CCDF1E960358DD6B27A46CBEB55BB04FD6CD4E5E5E807FE4A26261239ADDEA08'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Migrate'; Version = '3.2.0'; Sha256 = 'AC97EEF0DA97A1D948CEC0877492D157ACE15E37479DF1CE8FFB76BA12CB66E5'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Monitor'; Version = '8.1.0'; Sha256 = '219BF34D27DD6D21457207F827CE17FD4ED8D60AFD0D16ED874A49344FDB640A'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.MySql'; Version = '2.0.0'; Sha256 = '8C69747D302D5ECD70F6C750608C05489D96AA92C11DFC7104A6685EEA9B6592'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.NetAppFiles'; Version = '2.1.0'; Sha256 = '3F9231403018A027D719B59708B934F114DE7B46B3A36D7C32555D96B9866DEF'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Network'; Version = '8.6.0'; Sha256 = 'CD57C66E1AC91F0EE63B949DB2C643A6BE069D15D9ECE43189EE9ABAEE456304'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.NetworkCloud'; Version = '3.0.0'; Sha256 = 'D2CF8C076E6A178EBFA5A82865A714CC662D02C91A113DD922F115DF01B912AA'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Nginx'; Version = '2.0.0'; Sha256 = 'E9C5E80DAEEEC149B0C94766E11663F3AB77DF1AF4EC746823CD0DC3B39EFFE0'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.NotificationHubs'; Version = '1.3.0'; Sha256 = '8BD7A7EA9E4AB27B40CE7DF3AAF0302CED19B76454E51185611A134340D0D404'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.OperationalInsights'; Version = '3.4.1'; Sha256 = '654AB0CBFB38DBACDAD09ED1BF562221602CE9DD56F3C4BD162723BA88EF0644'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Oracle'; Version = '2.0.0'; Sha256 = 'B393F774661BEA6FA99F4D7BB178C68E95F700A8C2FBA93BB057262AAB68EA90'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.PolicyInsights'; Version = '2.0.0'; Sha256 = '88FA1ED509DFFFCFBA37C9597B855200640634E625FA1DC6D5CEBC857C30B241'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.PostgreSql'; Version = '1.4.1'; Sha256 = 'A603C0F6C6F666BBB9188207B257DB8DF8C60097EE24BC6DD73E9B32D3F2D67F'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.PowerBIEmbedded'; Version = '2.2.0'; Sha256 = '66E2FB13F7D5219E003A80708BBEEB90AC54906A100A7D3EB1955054C8AE70D2'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.PrivateDns'; Version = '1.3.0'; Sha256 = '763874CBD5F3B84FDF1EE4374058580403E4824184AC4164D6A31AB477106B5E'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.RecoveryServices'; Version = '7.17.0'; Sha256 = 'EE5DEBBD761654E99D30D50E3A09DE900DDE43E70C4E10D87CCFB77246B33976'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.RedisCache'; Version = '1.12.0'; Sha256 = '8D5B5A02FAC58A4472F02C136B158CA1006670A48998F3D9E4B6F5DBC8BD26B7'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.RedisEnterpriseCache'; Version = '2.1.0'; Sha256 = '09F9D7CE374F8B150B55CDA66A670B26EEB3B43E13D5642386E259F666B845A2'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Relay'; Version = '3.1.0'; Sha256 = 'CF64A023490DB89586FF77ECA9437CA8F1C73D4109CFF94891F0043108D94B5E'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.ResourceGraph'; Version = '1.3.0'; Sha256 = '55A7A30D33B83BB2DE451153C5C6DA91A175EF3CCB05466216CA6DDC03AC0693'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.ResourceMover'; Version = '2.0.0'; Sha256 = '30F936793905DDDE6B01FC3DC54BD02206D9572AD27D1D948901EC6A5DC55DCE'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Resources'; Version = '10.2.3'; Sha256 = '1F2F6B18A37C5067B9C486A1F23413B8B307440A796E0F2ECE8B36766090701C'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Security'; Version = '1.10.0'; Sha256 = '8684E1C3D8F1E8F4CBE9719FF1EE318A632689AE0754A8D4CC3469FCA02A86DD'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.SecurityInsights'; Version = '4.0.0'; Sha256 = 'DCD247162407A621FDBD79870BDDEB87A10E1F6F25738ED648E57B0C3DA75787'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.ServiceBus'; Version = '4.4.1'; Sha256 = '342DA4BB897E849CEA453FEFF92E170949C4EB77E366DAADD985BA0F3B3EA984'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.ServiceFabric'; Version = '5.2.0'; Sha256 = 'BED0B0D516A33E498F47680860E7FC0D0B53B71E21434161FB85F74F350DAAC1'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.SignalR'; Version = '3.0.0'; Sha256 = 'AEB7475F1BF6A9CFBE28282D0A5CC668734F7A54BE61BA26E28CA48B6AF76F15'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Sql'; Version = '7.3.0'; Sha256 = '65ADF64171FE0E0419704137CB58C5C3DAFC0E08DD2BABEED59858C2F5277B4E'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.SqlVirtualMachine'; Version = '3.0.0'; Sha256 = 'C37035AB2F1ECB185D45BF65B9DB884B86CD6469266FE94823691E27CF0783A9'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.StackHCI'; Version = '3.0.1'; Sha256 = '629185C512ADF5F4B1466D7AB6461C0949BA73F26D32FC067797D70DE8B3560D'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.StackHCIVM'; Version = '2.0.0'; Sha256 = '9D98AB66A48C9DBFAC9946E79244730F6CDA453328AC55D0DD203DE7ADDFA443'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Storage'; Version = '9.8.0'; Sha256 = '7C188E2DD712DD3059B8A10CA46604FDFF4F063744B7BD9A6E51E90DEE7A5FEC'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.StorageAction'; Version = '2.0.0'; Sha256 = 'F18C46E10BA9A348A4EC37C8FC0450A0B04DD8A95526EBB28BCCA46862048D56'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.StorageDiscovery'; Version = '1.0.0'; Sha256 = 'E39D53E01A201BFF81A75CCDEE8C66BE1C32C4AAAA69B4903368009F28DEACE9'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.StorageMover'; Version = '2.2.0'; Sha256 = 'FBFE2BC306B94F8FBA799ACA6299872BE85D32414DD695D5E4C7295D7BC67AC6'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.StorageSync'; Version = '2.7.2'; Sha256 = '887E7657FB3E1A6895D66E8E85F5884F90E4686AA2A97896025C262030937701'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.StorageTable'; Version = '1.0.7'; Sha256 = '952E285A5EB5ED4D7E81D07C9D7651516DE108E13BCEF892CBF269826D6CACCB'; Dependencies = @() },
    @{ Name = 'Az.StreamAnalytics'; Version = '3.0.0'; Sha256 = '026BF57C016A2603145E270FF685EF0F727E8FB50C6E4921A35D1C2DF7F63D7D'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Subscription'; Version = '0.12.0'; Sha256 = '79EA8B7F0DFF9F0A6D23B1729022F840884C8F8D93B92D83E07D878DE5F43102'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Support'; Version = '2.1.0'; Sha256 = 'D2B0D6FB242007EF8776C9DE97CDF3353612BB2C199B7CB098C04FDE1A14F836'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Synapse'; Version = '3.3.0'; Sha256 = '102D61C8ED99C393F627DCA37FBE42B118FAD0F60C49E0C19A55D35C9F92719B'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.TrafficManager'; Version = '1.6.0'; Sha256 = 'F3E4B23C784AD66893933B935FF65725E2362E21626F064F1ED348D2D67200DF'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Websites'; Version = '4.3.1'; Sha256 = 'AA694676BD112FFE4FFBAAA637BDEF1F46CB623189D93ABD95307DE99142CFD7'; Dependencies = @('Az.Accounts') },
    @{ Name = 'Az.Workloads'; Version = '2.0.0'; Sha256 = '0A9B1C565290844602BE4BE15BEF19662E5C67DFA8C89E2CC3111FE37B7F15CF'; Dependencies = @('Az.Accounts') },
    @{ Name = 'ImportExcel'; Version = '7.8.10'; Sha256 = 'D8A1D79DC8CF10C0EEA30B68B70459B3FB4CAC0042FB756FCB23890671857E4C'; Dependencies = @() },
    @{ Name = 'Microsoft.PowerShell.ThreadJob'; Version = '2.2.0'; Sha256 = '1678C5A5A5CF8AE65E127ECC77DFB7241513A61A1A398A4F79F44F12767108BC'; Dependencies = @() }
)
$count = 0
LogInfo('Try installing:')
$modules | ForEach-Object {
    LogInfo('- [{0}]. [{1}]' -f $count, $_.Name)
    $count++
}

# Load already installed modules
$installedModules = Get-Module -ListAvailable

LogInfo('Install-CustomModule start')
$count = 0
foreach ($Module in $Modules) {
    LogInfo('=====================')
    LogInfo('HANDLING MODULE [{0}] [{1}/{2}]' -f $Module.Name, $count, $Modules.Count)
    LogInfo('=====================')
    # Installing New Modules and Removing Old
    $null = Install-CustomModule -Module $Module -InstalledModuleList $installedModules
    $count++
}
LogInfo('Install-CustomModule end')

#########################################
##   Post Installation Configuration   ##
#########################################
LogInfo('Copy PS modules to expected location start')
$targetPath = 'C:\program files\powershell\7\Modules'
$sourcePaths = @('C:\Users\packer\Documents\PowerShell\Modules')
foreach ($sourcePath in $sourcePaths) {
    if (Test-Path $sourcePath) {
        LogInfo("Copying from [$sourcePath] to [$targetPath]")
        $null = Copy-FileAndFolderList -sourcePath $sourcePath -targetPath $targetPath
    }
}
LogInfo('Copy PS modules end')

#########################################
##   Post Installation Configuration   ##
#########################################
if (Get-Module AzureRm* -ListAvailable) {
    LogInfo('Un-install ARM start')
    Uninstall-AzureRm
    LogInfo('Un-install ARM end')
}

$elapsedTime = (Get-Date) - $StartTime
$totalTime = '{0:HH:mm:ss}' -f ([datetime]$elapsedTime.Ticks)
LogInfo("Execution took [$totalTime]")
LogInfo('##############################################')
LogInfo('#   Exiting Initialize-WindowsSoftware.ps1   #')
LogInfo('##############################################')

return 0
#endregion
