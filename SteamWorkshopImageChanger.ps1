<#
.SYNOPSIS
    Steam Workshop Image Changer
.DESCRIPTION
    A beautifully themed PowerShell script to change the preview image of Steam Workshop items.
    Uses the Steamworks SDK via your running Steam client - no separate login required!
#>

param(
    [Parameter(Position=0)]
    [string]$ImagePath,

    [Parameter(Position=1)]
    [string]$PublishedFileId,

    [Parameter(Position=2)]
    [string]$AppId
)

# ══════════════════════════════════════════════════════════════════════════════
# THEME CONFIGURATION
# ══════════════════════════════════════════════════════════════════════════════

$Script:BoxWidth = 72

$Script:Colors = @{
    Primary   = "Cyan"
    Secondary = "DarkCyan"
    Accent    = "Magenta"
    Success   = "Green"
    Warning   = "Yellow"
    Error     = "Red"
    Muted     = "DarkGray"
    Text      = "White"
    Highlight = "White"
}

# ══════════════════════════════════════════════════════════════════════════════
# UI HELPER FUNCTIONS
# ══════════════════════════════════════════════════════════════════════════════

function Write-Banner {
    $c1 = $Script:Colors.Primary
    $c2 = $Script:Colors.Accent
    $c3 = $Script:Colors.Muted

    Write-Host ""
    Write-Host "  ╔═══════════════════════════════════════════════════════════════════════╗" -ForegroundColor $c1
    Write-Host "  ║                                                                       ║" -ForegroundColor $c1
    Write-Host "  ║   " -ForegroundColor $c1 -NoNewline
    Write-Host "███████╗████████╗███████╗ █████╗ ███╗   ███╗" -ForegroundColor $c1 -NoNewline
    Write-Host "                        ║" -ForegroundColor $c1
    Write-Host "  ║   " -ForegroundColor $c1 -NoNewline
    Write-Host "██╔════╝╚══██╔══╝██╔════╝██╔══██╗████╗ ████║" -ForegroundColor $c1 -NoNewline
    Write-Host "                        ║" -ForegroundColor $c1
    Write-Host "  ║   " -ForegroundColor $c1 -NoNewline
    Write-Host "███████╗   ██║   █████╗  ███████║██╔████╔██║" -ForegroundColor $c1 -NoNewline
    Write-Host "                        ║" -ForegroundColor $c1
    Write-Host "  ║   " -ForegroundColor $c1 -NoNewline
    Write-Host "╚════██║   ██║   ██╔══╝  ██╔══██║██║╚██╔╝██║" -ForegroundColor DarkCyan -NoNewline
    Write-Host "                        ║" -ForegroundColor $c1
    Write-Host "  ║   " -ForegroundColor $c1 -NoNewline
    Write-Host "███████║   ██║   ███████╗██║  ██║██║ ╚═╝ ██║" -ForegroundColor DarkCyan -NoNewline
    Write-Host "                        ║" -ForegroundColor $c1
    Write-Host "  ║   " -ForegroundColor $c1 -NoNewline
    Write-Host "╚══════╝   ╚═╝   ╚══════╝╚═╝  ╚═╝╚═╝     ╚═╝" -ForegroundColor DarkCyan -NoNewline
    Write-Host "                        ║" -ForegroundColor $c1
    Write-Host "  ║                                                                       ║" -ForegroundColor $c1
    Write-Host "  ║   " -ForegroundColor $c1 -NoNewline
    Write-Host "Workshop Image Changer" -ForegroundColor $c2 -NoNewline
    Write-Host "                                      " -NoNewline
    Write-Host "v1.2" -ForegroundColor $c3 -NoNewline
    Write-Host "   ║" -ForegroundColor $c1
    Write-Host "  ║                                                                       ║" -ForegroundColor $c1
    Write-Host "  ╚═══════════════════════════════════════════════════════════════════════╝" -ForegroundColor $c1
    Write-Host ""
}

function Write-Box {
    param(
        [string]$Title,
        [string[]]$Lines,
        [switch]$NoInnerPadding
    )

    $w = $Script:BoxWidth
    $innerWidth = $w - 4
    $hLine = "═" * ($w - 2)

    # Top border
    Write-Host "  ╔$hLine╗" -ForegroundColor $Script:Colors.Secondary

    # Title
    if ($Title) {
        $titlePadTotal = $innerWidth - $Title.Length
        $titlePadLeft = [math]::Floor($titlePadTotal / 2)
        $titlePadRight = $titlePadTotal - $titlePadLeft
        Write-Host "  ║" -ForegroundColor $Script:Colors.Secondary -NoNewline
        Write-Host (" " * $titlePadLeft) -NoNewline
        Write-Host $Title -ForegroundColor $Script:Colors.Accent -NoNewline
        Write-Host (" " * $titlePadRight) -NoNewline
        Write-Host "║" -ForegroundColor $Script:Colors.Secondary
        Write-Host "  ╠$hLine╣" -ForegroundColor $Script:Colors.Secondary
    }

    # Empty line before content
    if (!$NoInnerPadding) {
        Write-Host "  ║" -ForegroundColor $Script:Colors.Secondary -NoNewline
        Write-Host (" " * $innerWidth) -NoNewline
        Write-Host "║" -ForegroundColor $Script:Colors.Secondary
    }

    # Content lines
    foreach ($line in $Lines) {
        $textLen = $line.Length
        $padRight = $innerWidth - $textLen
        if ($padRight -lt 0) { $padRight = 0; $line = $line.Substring(0, $innerWidth) }
        Write-Host "  ║ " -ForegroundColor $Script:Colors.Secondary -NoNewline
        Write-Host $line -ForegroundColor $Script:Colors.Text -NoNewline
        Write-Host (" " * ($padRight - 1)) -NoNewline
        Write-Host "║" -ForegroundColor $Script:Colors.Secondary
    }

    # Empty line after content
    if (!$NoInnerPadding) {
        Write-Host "  ║" -ForegroundColor $Script:Colors.Secondary -NoNewline
        Write-Host (" " * $innerWidth) -NoNewline
        Write-Host "║" -ForegroundColor $Script:Colors.Secondary
    }

    # Bottom border
    Write-Host "  ╚$hLine╝" -ForegroundColor $Script:Colors.Secondary
}

function Write-Status {
    param(
        [string]$Message,
        [ValidateSet("Info", "Success", "Warning", "Error", "Progress")]
        [string]$Type = "Info"
    )

    $iconMap = @{
        "Info"     = @("●", $Script:Colors.Primary)
        "Success"  = @("✓", $Script:Colors.Success)
        "Warning"  = @("!", $Script:Colors.Warning)
        "Error"    = @("✗", $Script:Colors.Error)
        "Progress" = @("⚙", $Script:Colors.Accent)
    }

    $icon = $iconMap[$Type][0]
    $color = $iconMap[$Type][1]

    Write-Host "  $icon " -ForegroundColor $color -NoNewline
    Write-Host $Message -ForegroundColor $Script:Colors.Text
}

function Read-StyledInput {
    param([string]$Prompt)
    Write-Host ""
    Write-Host "  → " -ForegroundColor $Script:Colors.Accent -NoNewline
    Write-Host "${Prompt}: " -ForegroundColor $Script:Colors.Text -NoNewline
    return Read-Host
}

# ══════════════════════════════════════════════════════════════════════════════
# CORE FUNCTIONS
# ══════════════════════════════════════════════════════════════════════════════

function Open-ImageFilePicker {
    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    $dialog.Title = "Select Preview Image"
    $dialog.Filter = "Image Files (*.jpg;*.jpeg;*.png;*.gif)|*.jpg;*.jpeg;*.png;*.gif|All Files (*.*)|*.*"
    $dialog.InitialDirectory = [Environment]::GetFolderPath('MyPictures')
    if ($dialog.ShowDialog() -eq 'OK') { return $dialog.FileName }
    return $null
}

function Get-CurrentSteamUser {
    try {
        # Get Steam installation path from registry
        $steamPath = (Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -ErrorAction SilentlyContinue).SteamPath

        if (!$steamPath) {
            # Try alternate registry location
            $steamPath = (Get-ItemProperty -Path "HKLM:\SOFTWARE\WOW6432Node\Valve\Steam" -ErrorAction SilentlyContinue).InstallPath
        }

        if (!$steamPath -or !(Test-Path $steamPath)) {
            return $null
        }

        # Read loginusers.vdf to find the most recently logged in user
        $loginUsersPath = Join-Path $steamPath "config\loginusers.vdf"

        if (!(Test-Path $loginUsersPath)) {
            return $null
        }

        $content = Get-Content $loginUsersPath -Raw

        # Parse VDF to find users - look for most recent login
        $users = @()
        $pattern = '"(\d{17})"\s*\{[^}]*"PersonaName"\s*"([^"]+)"[^}]*"MostRecent"\s*"(\d)"'
        $matches = [regex]::Matches($content, $pattern, [System.Text.RegularExpressions.RegexOptions]::Singleline)

        foreach ($match in $matches) {
            $users += @{
                SteamId64   = $match.Groups[1].Value
                PersonaName = $match.Groups[2].Value
                MostRecent  = $match.Groups[3].Value -eq "1"
            }
        }

        # Return the most recent user, or the first one found
        $currentUser = $users | Where-Object { $_.MostRecent } | Select-Object -First 1
        if (!$currentUser -and $users.Count -gt 0) {
            $currentUser = $users[0]
        }

        if ($currentUser) {
            return @{
                SteamId64   = $currentUser.SteamId64
                PersonaName = $currentUser.PersonaName
                ProfileUrl  = "https://steamcommunity.com/profiles/$($currentUser.SteamId64)"
            }
        }
    }
    catch {
        # Silently fail - we'll fall back to manual entry
    }

    return $null
}

function Get-UserWorkshopItems {
    param([string]$SteamProfileUrl)

    Write-Status "Fetching your Workshop items..." -Type Progress
    $items = @()

    try {
        Add-Type -AssemblyName System.Web
        $profileUrl = $SteamProfileUrl.TrimEnd('/')
        $workshopUrl = "$profileUrl/myworkshopfiles/?browsefilter=myfiles&sortmethod=lastupdated"

        $response = Invoke-WebRequest -Uri $workshopUrl -UseBasicParsing -TimeoutSec 20

        # Pattern to find workshop items
        $itemPattern = 'id="sharedfile_(\d+)"'
        $titlePattern = 'class="workshopItemTitle[^"]*">([^<]+)<'

        $idMatches = [regex]::Matches($response.Content, $itemPattern)
        $titleMatches = [regex]::Matches($response.Content, $titlePattern)

        for ($i = 0; $i -lt [math]::Min($idMatches.Count, $titleMatches.Count); $i++) {
            $itemId = $idMatches[$i].Groups[1].Value
            $itemTitle = [System.Web.HttpUtility]::HtmlDecode($titleMatches[$i].Groups[1].Value.Trim())

            $items += @{
                Id       = $itemId
                Title    = $itemTitle
                AppId    = $null
                GameName = ""
            }
        }

        # Fetch app IDs for each item
        foreach ($item in $items) {
            $appInfo = Get-AppIdFromWorkshop -PublishedFileId $item.Id -Silent
            $item.AppId = $appInfo.AppId
            $item.GameName = $appInfo.GameName
        }

        if ($items.Count -gt 0) {
            Write-Status "Found $($items.Count) Workshop item(s)" -Type Success
        } else {
            Write-Status "No Workshop items found" -Type Warning
        }
    }
    catch {
        Write-Status "Could not fetch Workshop items: $_" -Type Error
    }

    return $items
}

function Show-WorkshopItemSelector {
    param([array]$Items)

    $lines = @()
    for ($i = 0; $i -lt $Items.Count; $i++) {
        $item = $Items[$i]
        $num = $i + 1
        $title = $item.Title
        if ($title.Length -gt 35) { $title = $title.Substring(0, 32) + "..." }
        $game = if ($item.GameName) { $item.GameName } else { "Unknown Game" }
        if ($game.Length -gt 20) { $game = $game.Substring(0, 17) + "..." }
        $lines += "[$num] $title ($game)"
    }

    Write-Host ""
    Write-Box -Title "Your Workshop Items" -Lines $lines

    $selection = Read-StyledInput "Enter number to select (or 'M' for manual)"

    if ($selection.ToUpper() -eq 'M') { return $null }

    if ($selection -match '^\d+$') {
        $idx = [int]$selection - 1
        if ($idx -ge 0 -and $idx -lt $Items.Count) {
            return $Items[$idx]
        }
    }

    Write-Status "Invalid selection" -Type Warning
    return $null
}

function Get-AppIdFromWorkshop {
    param([string]$PublishedFileId, [switch]$Silent)

    if (!$Silent) { Write-Status "Fetching App ID from Steam Community..." -Type Progress }

    try {
        $url = "https://steamcommunity.com/sharedfiles/filedetails/?id=$PublishedFileId"
        $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 15

        $appId = $null
        $gameName = $null

        if ($response.Content -match 'data-appid="(\d+)"') { $appId = $matches[1] }
        elseif ($response.Content -match '/app/(\d+)') { $appId = $matches[1] }

        if ($response.Content -match 'breadcrumbs.*?/app/\d+[^>]*>([^<]+)</a>') {
            $gameName = $matches[1].Trim()
        }

        if ($appId -and !$Silent) { Write-Status "Found App ID: $appId ($gameName)" -Type Success }
        return @{ AppId = $appId; GameName = $gameName }
    }
    catch {
        if (!$Silent) { Write-Status "Could not auto-detect App ID" -Type Warning }
        return @{ AppId = $null; GameName = $null }
    }
}

function Test-ImageFile {
    param([string]$Path)

    if (!(Test-Path $Path)) {
        return @{ Valid = $false; Error = "File not found" }
    }

    $file = Get-Item $Path
    $validExtensions = @(".jpg", ".jpeg", ".png", ".gif")

    if ($file.Extension.ToLower() -notin $validExtensions) {
        return @{ Valid = $false; Error = "Invalid file type. Use JPG, PNG, or GIF" }
    }

    $sizeMB = $file.Length / 1MB
    if ($sizeMB -gt 1) {
        return @{ Valid = $false; Error = "File too large ($([math]::Round($sizeMB, 2))MB). Max 1MB" }
    }

    return @{ Valid = $true; Size = $file.Length; FullPath = $file.FullName }
}

function Initialize-SteamworksDependencies {
    $depsPath = "$PSScriptRoot\steamworks"
    $steamworksNetUrl = "https://github.com/rlabrecque/Steamworks.NET/releases/download/20.2.0/Steamworks.NET-Standalone_20.2.0.zip"

    if (!(Test-Path $depsPath)) {
        New-Item -ItemType Directory -Path $depsPath -Force | Out-Null
    }

    $steamworksNetDll = "$depsPath\Steamworks.NET.dll"
    $steamApiDll = "$depsPath\steam_api64.dll"

    # Download and extract Steamworks.NET (includes steam_api64.dll)
    if (!(Test-Path $steamworksNetDll) -or !(Test-Path $steamApiDll)) {
        Write-Status "Downloading Steamworks.NET..." -Type Progress
        try {
            $zipPath = "$env:TEMP\steamworks_net.zip"
            $extractPath = "$env:TEMP\steamworks_net_extract"

            # Download
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            Invoke-WebRequest -Uri $steamworksNetUrl -OutFile $zipPath -UseBasicParsing

            # Extract
            if (Test-Path $extractPath) { Remove-Item $extractPath -Recurse -Force }
            Expand-Archive -Path $zipPath -DestinationPath $extractPath -Force

            # Find the win-x64 folder which has matching DLLs
            $x64Folder = Get-ChildItem $extractPath -Recurse -Directory |
                         Where-Object { $_.Name -match '^win-x64$|^Windows-x64$|^x64$' } |
                         Select-Object -First 1

            if ($x64Folder) {
                # Get both DLLs from the same x64 folder
                $netDll = Get-ChildItem $x64Folder.FullName -Filter "Steamworks.NET.dll" | Select-Object -First 1
                $apiDll = Get-ChildItem $x64Folder.FullName -Filter "steam_api64.dll" | Select-Object -First 1

                if ($netDll -and $apiDll) {
                    Copy-Item $netDll.FullName $steamworksNetDll -Force
                    Copy-Item $apiDll.FullName $steamApiDll -Force
                    # Also copy as steam_api.dll for compatibility
                    Copy-Item $apiDll.FullName "$depsPath\steam_api.dll" -Force
                    Write-Status "Steamworks.NET (x64) ready" -Type Success
                } else {
                    throw "Could not find required DLLs in x64 folder"
                }
            } else {
                # Fallback: try to find files anywhere
                $netDll = Get-ChildItem $extractPath -Recurse -Filter "Steamworks.NET.dll" | Select-Object -First 1
                $apiDll = Get-ChildItem $extractPath -Recurse -Filter "steam_api64.dll" | Select-Object -First 1

                if (!$apiDll) {
                    $apiDll = Get-ChildItem $extractPath -Recurse -Filter "steam_api.dll" | Select-Object -First 1
                }

                if ($netDll) {
                    Copy-Item $netDll.FullName $steamworksNetDll -Force
                } else {
                    throw "Could not find Steamworks.NET.dll"
                }

                if ($apiDll) {
                    Copy-Item $apiDll.FullName $steamApiDll -Force
                    Copy-Item $apiDll.FullName "$depsPath\steam_api.dll" -Force
                } else {
                    throw "Could not find steam_api DLL"
                }

                Write-Status "Steamworks.NET ready" -Type Success
            }

            # Cleanup
            Remove-Item $zipPath -Force -ErrorAction SilentlyContinue
            Remove-Item $extractPath -Recurse -Force -ErrorAction SilentlyContinue
        }
        catch {
            Write-Status "Failed to download dependencies: $_" -Type Error
            return $false
        }
    } else {
        Write-Status "Dependencies already installed" -Type Success
    }

    return $true
}

function Update-WorkshopPreview {
    param(
        [string]$AppId,
        [string]$PublishedFileId,
        [string]$ImagePath
    )

    $depsPath = "$PSScriptRoot\steamworks"
    $steamworksNetDll = "$depsPath\Steamworks.NET.dll"
    $steamApiDll = "$depsPath\steam_api64.dll"
    $helperExe = "$depsPath\SteamPreviewUpdater.exe"

    # Copy required files to working directory
    Copy-Item $steamApiDll "$depsPath\steam_api64.dll" -Force -ErrorAction SilentlyContinue
    $AppId | Out-File -FilePath "$depsPath\steam_appid.txt" -Encoding ASCII -NoNewline -Force

    Write-Host ""
    Write-Box -Title "Uploading Preview Image" -Lines @(
        "Connecting to Steam client...",
        "Make sure Steam is running!"
    )
    Write-Host ""

    # Build the helper exe if it doesn't exist
    if (!(Test-Path $helperExe)) {
        Write-Status "Building helper utility..." -Type Progress

        $csharpCode = @'
using System;
using System.IO;
using System.Threading;
using Steamworks;

class Program
{
    static bool completed = false;
    static bool success = false;
    static string message = "";
    static CallResult<SubmitItemUpdateResult_t> callback;

    static int Main(string[] args)
    {
        if (args.Length < 3)
        {
            Console.WriteLine("ERROR:Usage: SteamPreviewUpdater.exe <appid> <workshopid> <imagepath>");
            return 1;
        }

        uint appId = uint.Parse(args[0]);
        ulong workshopId = ulong.Parse(args[1]);
        string imagePath = args[2];

        try
        {
            Environment.SetEnvironmentVariable("SteamAppId", appId.ToString());

            if (!SteamAPI.Init())
            {
                Console.WriteLine("ERROR:Could not connect to Steam. Make sure Steam is running!");
                return 1;
            }

            var handle = SteamUGC.StartItemUpdate((AppId_t)appId, new PublishedFileId_t(workshopId));

            if (handle == UGCUpdateHandle_t.Invalid)
            {
                SteamAPI.Shutdown();
                Console.WriteLine("ERROR:Failed to start update. Check your Workshop ID.");
                return 1;
            }

            string fullPath = Path.GetFullPath(imagePath);
            if (!SteamUGC.SetItemPreview(handle, fullPath))
            {
                SteamAPI.Shutdown();
                Console.WriteLine("ERROR:Failed to set preview image.");
                return 1;
            }

            callback = CallResult<SubmitItemUpdateResult_t>.Create(OnComplete);
            var call = SteamUGC.SubmitItemUpdate(handle, "Updated preview image");
            callback.Set(call);

            int timeout = 300;
            while (!completed && timeout > 0)
            {
                SteamAPI.RunCallbacks();
                Thread.Sleep(100);
                timeout--;
            }

            SteamAPI.Shutdown();

            if (!completed)
            {
                Console.WriteLine("ERROR:Timeout waiting for Steam response.");
                return 1;
            }

            if (success)
            {
                Console.WriteLine("SUCCESS:Preview image updated successfully!");
                return 0;
            }

            Console.WriteLine("ERROR:" + message);
            return 1;
        }
        catch (Exception ex)
        {
            try { SteamAPI.Shutdown(); } catch { }
            Console.WriteLine("ERROR:" + ex.Message);
            return 1;
        }
    }

    static void OnComplete(SubmitItemUpdateResult_t result, bool ioFailure)
    {
        completed = true;
        if (ioFailure) { success = false; message = "IO Failure"; return; }

        if (result.m_eResult == EResult.k_EResultOK)
        {
            success = true;
        }
        else
        {
            success = false;
            switch (result.m_eResult)
            {
                case EResult.k_EResultInsufficientPrivilege: message = "No permission to edit this item."; break;
                case EResult.k_EResultTimeout: message = "Operation timed out."; break;
                case EResult.k_EResultNotLoggedOn: message = "Not logged in to Steam."; break;
                case EResult.k_EResultAccessDenied: message = "Access denied."; break;
                case EResult.k_EResultLimitExceeded: message = "File too large (max 1MB)."; break;
                case EResult.k_EResultFileNotFound: message = "Image file not found."; break;
                default: message = "Steam error: " + result.m_eResult.ToString(); break;
            }
        }
    }
}
'@

        $sourceFile = "$depsPath\SteamPreviewUpdater.cs"
        $csharpCode | Out-File -FilePath $sourceFile -Encoding UTF8 -Force

        # Try to compile using csc.exe from .NET Framework
        $cscPaths = @(
            "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe",
            "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe"
        )

        $csc = $cscPaths | Where-Object { Test-Path $_ } | Select-Object -First 1

        if ($csc) {
            # Compile as x64 to match steam_api64.dll
            $compileArgs = "/target:exe /platform:x64 /out:`"$helperExe`" /reference:`"$steamworksNetDll`" `"$sourceFile`""
            $process = Start-Process -FilePath $csc -ArgumentList $compileArgs -Wait -PassThru -NoNewWindow -RedirectStandardError "$depsPath\compile_err.txt" -RedirectStandardOutput "$depsPath\compile_out.txt"

            if ($process.ExitCode -ne 0 -or !(Test-Path $helperExe)) {
                $errOutput = Get-Content "$depsPath\compile_err.txt" -Raw -ErrorAction SilentlyContinue
                throw "Compilation failed: $errOutput"
            }

            Remove-Item "$depsPath\compile_err.txt" -Force -ErrorAction SilentlyContinue
            Remove-Item "$depsPath\compile_out.txt" -Force -ErrorAction SilentlyContinue
            Remove-Item $sourceFile -Force -ErrorAction SilentlyContinue
            Write-Status "Helper utility ready" -Type Success
        } else {
            throw "Could not find .NET Framework compiler (csc.exe)"
        }
    }

    # Ensure steam_api DLLs are in the same folder as the exe
    # Copy as both names to handle different Steamworks.NET builds
    if (Test-Path "$depsPath\steam_api64.dll") {
        Copy-Item "$depsPath\steam_api64.dll" "$depsPath\steam_api.dll" -Force -ErrorAction SilentlyContinue
    } elseif (Test-Path "$depsPath\steam_api.dll") {
        Copy-Item "$depsPath\steam_api.dll" "$depsPath\steam_api64.dll" -Force -ErrorAction SilentlyContinue
    } else {
        Write-Status "steam_api DLL missing!" -Type Error
        return
    }

    # Run the helper
    try {
        $prevDir = Get-Location
        Set-Location $depsPath

        $process = Start-Process -FilePath $helperExe -ArgumentList "`"$AppId`" `"$PublishedFileId`" `"$ImagePath`"" -Wait -PassThru -NoNewWindow -RedirectStandardOutput "$depsPath\output.txt" -RedirectStandardError "$depsPath\error.txt"

        $output = Get-Content "$depsPath\output.txt" -Raw -ErrorAction SilentlyContinue
        $errorOut = Get-Content "$depsPath\error.txt" -Raw -ErrorAction SilentlyContinue

        Set-Location $prevDir

        # Clean up temp files
        Remove-Item "$depsPath\output.txt" -Force -ErrorAction SilentlyContinue
        Remove-Item "$depsPath\error.txt" -Force -ErrorAction SilentlyContinue

        if ($output) {
            $output = $output.Trim()
            if ($output.StartsWith("SUCCESS:")) {
                Write-Status $output.Substring(8) -Type Success
            } elseif ($output.StartsWith("ERROR:")) {
                Write-Status $output.Substring(6) -Type Error
            } else {
                Write-Status $output -Type Info
            }
        } elseif ($errorOut) {
            Write-Status $errorOut.Trim() -Type Error
        } else {
            Write-Status "Unknown error occurred" -Type Error
        }
    }
    catch {
        Write-Status "Failed: $_" -Type Error
        Write-Status "Make sure Steam is running and you're logged in!" -Type Info
    }
    finally {
        Remove-Item "$depsPath\steam_appid.txt" -Force -ErrorAction SilentlyContinue
    }
}

# ══════════════════════════════════════════════════════════════════════════════
# MAIN EXECUTION
# ══════════════════════════════════════════════════════════════════════════════

Clear-Host
Write-Banner

# ─────────────────────────────────────────────────────────────────────────────
# Collect Image Path
# ─────────────────────────────────────────────────────────────────────────────

if (!$ImagePath) {
    Write-Box -Title "Select Preview Image" -Lines @(
        "[1] Browse for image (opens file picker)",
        "[2] Enter path manually"
    )

    $choice = Read-StyledInput "Choose option (1/2)"

    if ($choice -eq "2") {
        $ImagePath = Read-StyledInput "Enter path to preview image"
    } else {
        Write-Host ""
        Write-Status "Opening file picker..." -Type Progress
        $ImagePath = Open-ImageFilePicker

        if (!$ImagePath) {
            Write-Host ""
            Write-Status "No file selected" -Type Error
            exit 1
        }
        Write-Status "Selected: $ImagePath" -Type Success
    }
}

$imageCheck = Test-ImageFile -Path $ImagePath
if (!$imageCheck.Valid) {
    Write-Host ""
    Write-Status $imageCheck.Error -Type Error
    exit 1
}
$ImagePath = $imageCheck.FullPath

# ─────────────────────────────────────────────────────────────────────────────
# Collect Workshop Item
# ─────────────────────────────────────────────────────────────────────────────

$selectedItem = $null

if (!$PublishedFileId) {
    Write-Host ""
    Write-Box -Title "Select Workshop Item" -Lines @(
        "[1] Browse my Workshop items",
        "[2] Enter Workshop ID manually"
    )

    $workshopChoice = Read-StyledInput "Choose option (1/2)"

    if ($workshopChoice -eq "1") {
        Write-Host ""

        # Try to auto-detect Steam user
        $steamUser = Get-CurrentSteamUser
        $profileUrl = $null

        if ($steamUser) {
            Write-Status "Detected Steam user: $($steamUser.PersonaName)" -Type Success
            $useDetected = Read-StyledInput "Use this account? (Y/n)"

            if ($useDetected -eq '' -or $useDetected.ToLower() -eq 'y') {
                $profileUrl = $steamUser.ProfileUrl
            }
        }

        if (!$profileUrl) {
            Write-Host "  ★ " -ForegroundColor $Script:Colors.Accent -NoNewline
            Write-Host "Enter your Steam profile URL" -ForegroundColor $Script:Colors.Text
            Write-Host "    Example: " -ForegroundColor $Script:Colors.Muted -NoNewline
            Write-Host "https://steamcommunity.com/id/YourName" -ForegroundColor $Script:Colors.Secondary

            $profileUrl = Read-StyledInput "Steam Profile URL"
        }

        if ($profileUrl) {
            $workshopItems = Get-UserWorkshopItems -SteamProfileUrl $profileUrl

            if ($workshopItems.Count -gt 0) {
                $selectedItem = Show-WorkshopItemSelector -Items $workshopItems

                if ($selectedItem) {
                    $PublishedFileId = $selectedItem.Id
                    $AppId = $selectedItem.AppId
                    Write-Host ""
                    Write-Status "Selected: $($selectedItem.Title)" -Type Success
                    if ($selectedItem.GameName) {
                        Write-Status "Game: $($selectedItem.GameName) (App ID: $AppId)" -Type Info
                    }
                }
            }
        }
    }

    if (!$PublishedFileId) {
        Write-Host ""
        Write-Host "  ★ " -ForegroundColor $Script:Colors.Muted -NoNewline
        Write-Host "Find the ID in the workshop URL: " -ForegroundColor $Script:Colors.Muted -NoNewline
        Write-Host "?id=" -ForegroundColor $Script:Colors.Secondary -NoNewline
        Write-Host "[ID]" -ForegroundColor $Script:Colors.Accent

        $PublishedFileId = Read-StyledInput "Enter Workshop Item ID"
    }
}

if ($PublishedFileId -notmatch '^\d+$') {
    Write-Host ""
    Write-Status "Invalid Workshop ID. Must be numeric." -Type Error
    exit 1
}

# ─────────────────────────────────────────────────────────────────────────────
# Get App ID
# ─────────────────────────────────────────────────────────────────────────────

if (!$AppId) {
    $appInfo = Get-AppIdFromWorkshop -PublishedFileId $PublishedFileId
    $AppId = $appInfo.AppId

    if (!$AppId) {
        $AppId = Read-StyledInput "Enter App ID (game's Steam App ID)"
    }
}

if ($AppId -notmatch '^\d+$') {
    Write-Host ""
    Write-Status "Invalid App ID. Must be numeric." -Type Error
    exit 1
}

# ─────────────────────────────────────────────────────────────────────────────
# Display Summary
# ─────────────────────────────────────────────────────────────────────────────

Write-Host ""
Write-Box -Title "Configuration Summary" -Lines @(
    "Image File:  $(Split-Path $ImagePath -Leaf)",
    "Image Size:  $([math]::Round($imageCheck.Size / 1KB, 1)) KB",
    "Workshop ID: $PublishedFileId",
    "App ID:      $AppId"
)

# ─────────────────────────────────────────────────────────────────────────────
# Initialize Dependencies & Upload
# ─────────────────────────────────────────────────────────────────────────────

Write-Host ""
if (!(Initialize-SteamworksDependencies)) {
    Write-Status "Failed to initialize dependencies" -Type Error
    exit 1
}

Update-WorkshopPreview -AppId $AppId -PublishedFileId $PublishedFileId -ImagePath $ImagePath

# ─────────────────────────────────────────────────────────────────────────────
# Final Output
# ─────────────────────────────────────────────────────────────────────────────

Write-Host ""
Write-Host "  ★ " -ForegroundColor $Script:Colors.Accent -NoNewline
Write-Host "Workshop URL: " -ForegroundColor $Script:Colors.Muted -NoNewline
Write-Host "https://steamcommunity.com/sharedfiles/filedetails/?id=$PublishedFileId" -ForegroundColor $Script:Colors.Primary
Write-Host ""
