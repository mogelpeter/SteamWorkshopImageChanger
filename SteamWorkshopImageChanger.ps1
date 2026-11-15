<#
.SYNOPSIS
    Steam Workshop Preview Image Changer
.DESCRIPTION
    A beautifully themed PowerShell script to change the preview image of Steam Workshop items.
    Uploads through the running Steam client via the Steamworks API (like in-game
    mod uploaders) - no separate login, password or Steam Guard needed.
.PARAMETER ImagePath
    Path to the new preview image (JPG, PNG, or GIF, max 1MB)
.PARAMETER PublishedFileId
    The Workshop item's published file ID or its full workshop URL
.PARAMETER AppId
    The game's App ID (optional - detected from the workshop item if not provided)
.PARAMETER ChangeNote
    Change note shown on the item's change log (empty string = none)
.PARAMETER SteamApiDll
    Custom path to steam_api64.dll (optional - taken from an installed game if not provided)
.EXAMPLE
    .\SteamWorkshopImageChanger.ps1 -ImagePath "preview.jpg" -PublishedFileId "1234567890"
.EXAMPLE
    .\SteamWorkshopImageChanger.ps1 "preview.jpg" "https://steamcommunity.com/sharedfiles/filedetails/?id=1234567890"
#>

param(
    [Parameter(Position=0)]
    [string]$ImagePath,

    [Parameter(Position=1)]
    [string]$PublishedFileId,

    [Parameter(Position=2)]
    [string]$AppId,

    [string]$ChangeNote = "Updated preview image",

    [string]$SteamApiDll
)

# ══════════════════════════════════════════════════════════════════════════════
# THEME CONFIGURATION
# ══════════════════════════════════════════════════════════════════════════════

$Theme = @{
    Primary    = "Cyan"
    Secondary  = "DarkCyan"
    Accent     = "Magenta"
    Success    = "Green"
    Warning    = "Yellow"
    Error      = "Red"
    Muted      = "DarkGray"
    Text       = "White"
}

$Box = @{
    TopLeft     = "╔"
    TopRight    = "╗"
    BottomLeft  = "╚"
    BottomRight = "╝"
    Horizontal  = "═"
    Vertical    = "║"
    LeftT       = "╠"
    RightT      = "╣"
    Cross       = "╬"
}

$Icons = @{
    Steam    = "☁"
    Check    = "✓"
    Cross    = "✗"
    Arrow    = "→"
    Dot      = "●"
    Circle   = "○"
    Star     = "★"
    Download = "↓"
    Upload   = "↑"
    Gear     = "⚙"
    Image    = "🖼"
    Key      = "🔑"
}

# ══════════════════════════════════════════════════════════════════════════════
# UI HELPER FUNCTIONS
# ══════════════════════════════════════════════════════════════════════════════

function Write-Banner {
    $banner = @"

   _____ _                        _____ _
  / ____| |                      / ____| |
 | (___ | |_ ___  __ _ _ __ ___ | |    | |__   __ _ _ __   __ _  ___
  \___ \| __/ _ \/ _`` | '_ `` _ \| |    | '_ \ / _`` | '_ \ / _`` |/ _ \
  ____) | ||  __/ (_| | | | | | | |____| | | | (_| | | | | (_| |  __/
 |_____/ \__\___|\__,_|_| |_| |_|\_____|_| |_|\__,_|_| |_|\__, |\___|
                                                          __/ |
  $($Icons.Image) Preview Image Updater                  |___/  v1.0

"@
    Write-Host $banner -ForegroundColor $Theme.Primary
}

function Write-BoxLine {
    param(
        [string]$Text,
        [string]$Color = $Theme.Text,
        [int]$Width = 70,
        [switch]$Center
    )

    $padding = $Width - 4 - $Text.Length
    if ($Center) {
        $leftPad = [math]::Floor($padding / 2)
        $rightPad = [math]::Ceiling($padding / 2)
        $line = "$($Box.Vertical) $(' ' * $leftPad)$Text$(' ' * $rightPad) $($Box.Vertical)"
    } else {
        $line = "$($Box.Vertical) $Text$(' ' * $padding) $($Box.Vertical)"
    }

    Write-Host $Box.Vertical -ForegroundColor $Theme.Secondary -NoNewline
    Write-Host " " -NoNewline
    if ($Center) {
        Write-Host (' ' * [math]::Floor($padding / 2)) -NoNewline
    }
    Write-Host $Text -ForegroundColor $Color -NoNewline
    if ($Center) {
        Write-Host (' ' * [math]::Ceiling($padding / 2)) -NoNewline
    } else {
        Write-Host (' ' * $padding) -NoNewline
    }
    Write-Host " " -NoNewline
    Write-Host $Box.Vertical -ForegroundColor $Theme.Secondary
}

function Write-BoxTop {
    param([int]$Width = 70)
    Write-Host "$($Box.TopLeft)$($Box.Horizontal * ($Width - 2))$($Box.TopRight)" -ForegroundColor $Theme.Secondary
}

function Write-BoxBottom {
    param([int]$Width = 70)
    Write-Host "$($Box.BottomLeft)$($Box.Horizontal * ($Width - 2))$($Box.BottomRight)" -ForegroundColor $Theme.Secondary
}

function Write-BoxDivider {
    param([int]$Width = 70)
    Write-Host "$($Box.LeftT)$($Box.Horizontal * ($Width - 2))$($Box.RightT)" -ForegroundColor $Theme.Secondary
}

function Write-Status {
    param(
        [string]$Message,
        [ValidateSet("Info", "Success", "Warning", "Error", "Progress")]
        [string]$Type = "Info"
    )

    $icon = switch ($Type) {
        "Info"     { $Icons.Dot; $color = $Theme.Primary }
        "Success"  { $Icons.Check; $color = $Theme.Success }
        "Warning"  { $Icons.Circle; $color = $Theme.Warning }
        "Error"    { $Icons.Cross; $color = $Theme.Error }
        "Progress" { $Icons.Gear; $color = $Theme.Accent }
    }

    Write-Host "  $icon " -ForegroundColor $color -NoNewline
    Write-Host $Message -ForegroundColor $Theme.Text
}

function Write-Field {
    param(
        [string]$Label,
        [string]$Value
    )
    Write-Host "  $($Icons.Arrow) " -ForegroundColor $Theme.Muted -NoNewline
    Write-Host "${Label}: " -ForegroundColor $Theme.Secondary -NoNewline
    Write-Host $Value -ForegroundColor $Theme.Text
}

function Read-StyledInput {
    param(
        [string]$Prompt,
        [switch]$Secure,
        [string]$Default
    )

    Write-Host ""
    Write-Host "  $($Icons.Arrow) " -ForegroundColor $Theme.Accent -NoNewline
    Write-Host "$Prompt" -ForegroundColor $Theme.Text -NoNewline
    if ($Default) {
        Write-Host " [$Default]" -ForegroundColor $Theme.Muted -NoNewline
    }
    Write-Host ": " -ForegroundColor $Theme.Muted -NoNewline

    if ($Secure) {
        $secureString = Read-Host -AsSecureString
        $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureString)
        return [Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr)
    } else {
        $value = Read-Host
        if (!$value -and $Default) {
            return $Default
        }
        return $value
    }
}

function Show-Progress {
    param(
        [string]$Activity,
        [int]$PercentComplete
    )

    $width = 40
    $filled = [math]::Floor($width * $PercentComplete / 100)
    $empty = $width - $filled

    $bar = "█" * $filled + "░" * $empty

    Write-Host "`r  $($Icons.Gear) " -ForegroundColor $Theme.Accent -NoNewline
    Write-Host "$Activity " -ForegroundColor $Theme.Text -NoNewline
    Write-Host "[$bar] " -ForegroundColor $Theme.Primary -NoNewline
    Write-Host "$PercentComplete%" -ForegroundColor $Theme.Secondary -NoNewline
}

# ══════════════════════════════════════════════════════════════════════════════
# CORE FUNCTIONS
# ══════════════════════════════════════════════════════════════════════════════

function Open-ImageFilePicker {
    Add-Type -AssemblyName System.Windows.Forms

    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    $dialog.Title = "Select Preview Image"
    $dialog.Filter = "Image Files (*.jpg;*.jpeg;*.png;*.gif)|*.jpg;*.jpeg;*.png;*.gif|JPEG Files (*.jpg;*.jpeg)|*.jpg;*.jpeg|PNG Files (*.png)|*.png|GIF Files (*.gif)|*.gif|All Files (*.*)|*.*"
    $dialog.FilterIndex = 1
    $dialog.InitialDirectory = [Environment]::GetFolderPath('MyPictures')
    $dialog.Multiselect = $false

    $result = $dialog.ShowDialog()

    if ($result -eq [System.Windows.Forms.DialogResult]::OK) {
        return $dialog.FileName
    }

    return $null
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
        return @{ Valid = $false; Error = "File too large ($([math]::Round($sizeMB, 2))MB). Max 1MB recommended" }
    }

    return @{
        Valid = $true
        Size = $file.Length
        Extension = $file.Extension
        FullPath = $file.FullName
    }
}

# ══════════════════════════════════════════════════════════════════════════════
# STEAM CLIENT / LIBRARY HELPERS
# ══════════════════════════════════════════════════════════════════════════════

function Get-SteamRoot {
    $reg = Get-ItemProperty "HKCU:\Software\Valve\Steam" -ErrorAction SilentlyContinue
    if ($reg -and $reg.SteamPath -and (Test-Path $reg.SteamPath)) {
        return (Resolve-Path $reg.SteamPath).Path
    }
    foreach ($p in @("${env:ProgramFiles(x86)}\Steam", "$env:ProgramFiles\Steam")) {
        if (Test-Path $p) { return $p }
    }
    return $null
}

function Get-SteamLibraries {
    param([string]$SteamRoot)

    $libs = @($SteamRoot)
    $vdf = Join-Path $SteamRoot "steamapps\libraryfolders.vdf"
    if (Test-Path $vdf) {
        foreach ($m in [regex]::Matches((Get-Content $vdf -Raw), '"path"\s+"([^"]+)"')) {
            $libs += $m.Groups[1].Value -replace '\\\\', '\'
        }
    }
    $seen = @{}
    return $libs | Where-Object { Test-Path (Join-Path $_ "steamapps") } | ForEach-Object {
        $key = $_.TrimEnd('\', '/').Replace('/', '\').ToLower()
        if (!$seen.ContainsKey($key)) { $seen[$key] = $true; $_ }
    }
}

function Get-InstalledGames {
    param([string[]]$Libraries)

    $games = foreach ($lib in $Libraries) {
        foreach ($acf in Get-ChildItem (Join-Path $lib "steamapps") -Filter "appmanifest_*.acf" -ErrorAction SilentlyContinue) {
            $content = Get-Content $acf.FullName -Raw
            if ($content -match '"appid"\s+"(\d+)"') { $id = $matches[1] } else { continue }
            if ($id -eq "228980") { continue }  # Steamworks Common Redistributables
            [PSCustomObject]@{
                AppId      = $id
                Name       = if ($content -match '"name"\s+"([^"]+)"') { $matches[1] } else { "App $id" }
                InstallDir = if ($content -match '"installdir"\s+"([^"]+)"') { Join-Path $lib "steamapps\common\$($matches[1])" } else { $null }
            }
        }
    }
    return @($games | Sort-Object Name)
}

function Get-ActiveSteamUser {
    # Returns the SteamID64 of the user currently logged into the Steam client, or $null
    $ap = Get-ItemProperty "HKCU:\Software\Valve\Steam\ActiveProcess" -ErrorAction SilentlyContinue
    if (!$ap -or !$ap.ActiveUser) { return $null }
    return [string](76561197960265728 + [uint64]$ap.ActiveUser)
}

# ══════════════════════════════════════════════════════════════════════════════
# WORKSHOP / APP ID DETECTION
# ══════════════════════════════════════════════════════════════════════════════

function Get-WorkshopItemDetails {
    param([string]$PublishedFileId)

    # Public Web API - no API key and no login required
    try {
        $body = @{ itemcount = 1; "publishedfileids[0]" = $PublishedFileId }
        $resp = Invoke-RestMethod -Method Post -Uri "https://api.steampowered.com/ISteamRemoteStorage/GetPublishedFileDetails/v1/" -Body $body -TimeoutSec 15
        $item = $resp.response.publishedfiledetails | Select-Object -First 1
        if ($item -and $item.result -eq 1) {
            return [PSCustomObject]@{
                Title   = $item.title
                AppId   = [string]$item.consumer_app_id
                Creator = [string]$item.creator
            }
        }
    }
    catch { }

    # Fallback for items the API won't describe: scrape the community page
    try {
        $html = (Invoke-WebRequest -Uri "https://steamcommunity.com/sharedfiles/filedetails/?id=$PublishedFileId" -UseBasicParsing -TimeoutSec 15).Content
        if ($html -match 'data-appid="(\d+)"' -or $html -match 'steamcommunity\.com/app/(\d+)') {
            return [PSCustomObject]@{ Title = $null; AppId = $matches[1]; Creator = $null }
        }
    }
    catch { }

    return $null
}

function Get-AppName {
    param([string]$AppId, $InstalledGames)

    $local = $InstalledGames | Where-Object AppId -eq $AppId | Select-Object -First 1
    if ($local) { return $local.Name }

    try {
        $resp = Invoke-RestMethod -Uri "https://store.steampowered.com/api/appdetails?appids=$AppId&filters=basic" -TimeoutSec 10
        $entry = $resp.$AppId
        if ($entry.success) { return $entry.data.name }
    }
    catch { }
    return $null
}

function Select-AppFromList {
    param($InstalledGames)

    if (!$InstalledGames -or $InstalledGames.Count -eq 0) {
        return Read-StyledInput "Enter App ID (game's Steam App ID)"
    }

    Write-Host ""
    Write-BoxTop
    Write-BoxLine "Installed Games" -Color $Theme.Accent -Center
    Write-BoxDivider
    for ($i = 0; $i -lt $InstalledGames.Count; $i++) {
        $g = $InstalledGames[$i]
        $label = "[{0,2}] {1}" -f ($i + 1), $g.Name
        if ($label.Length -gt 52) { $label = $label.Substring(0, 51) + "…" }
        Write-BoxLine ("{0,-53}{1,10}" -f $label, $g.AppId)
    }
    Write-BoxBottom

    $sel = Read-StyledInput "Choose number, or type an App ID directly"
    if ($sel -match '^\d+$' -and [int]$sel -ge 1 -and [int]$sel -le $InstalledGames.Count) {
        return $InstalledGames[[int]$sel - 1].AppId
    }
    return $sel
}

# ══════════════════════════════════════════════════════════════════════════════
# STEAMWORKS (uses the running Steam client - no login needed)
# ══════════════════════════════════════════════════════════════════════════════

$SteamApiDllName = if ([IntPtr]::Size -eq 8) { "steam_api64.dll" } else { "steam_api.dll" }

function Test-SteamApiDll {
    # Flat API with versioned accessors (Steamworks SDK 1.48+) is required
    param([string]$Path)
    try {
        $text = [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($Path))
        return $text.Contains("SteamAPI_SteamUGC_v") -and $text.Contains("SteamAPI_SteamUtils_v")
    }
    catch { return $false }
}

function Get-SteamApiDll {
    param([string[]]$Libraries, $Game)

    $cacheDir = Join-Path $PSScriptRoot "steamworks"
    $cached = Join-Path $cacheDir $SteamApiDllName

    if ($SteamApiDll) {
        if ((Test-Path $SteamApiDll) -and (Test-SteamApiDll $SteamApiDll)) { return (Resolve-Path $SteamApiDll).Path }
        Write-Status "Given -SteamApiDll is missing or too old, searching..." -Type Warning
    }
    if ((Test-Path $cached) -and (Test-SteamApiDll $cached)) { return $cached }

    Write-Status "Looking for $SteamApiDllName in your Steam games (one-time)..." -Type Progress

    # Prefer the target game's own copy, then any other installed game
    $searchRoots = @()
    if ($Game -and $Game.InstallDir) { $searchRoots += $Game.InstallDir }
    $searchRoots += $Libraries | ForEach-Object { Join-Path $_ "steamapps\common" }

    $best = $null
    foreach ($root in ($searchRoots | Where-Object { Test-Path $_ })) {
        $candidates = Get-ChildItem $root -Recurse -Filter $SteamApiDllName -ErrorAction SilentlyContinue |
            Where-Object { Test-SteamApiDll $_.FullName } |
            Sort-Object { [version]($_.VersionInfo.FileVersion -replace '[^\d.]', '') } -Descending -ErrorAction SilentlyContinue
        if ($candidates) { $best = $candidates | Select-Object -First 1; break }
    }

    if (!$best) { return $null }

    New-Item -ItemType Directory -Path $cacheDir -Force | Out-Null
    Copy-Item $best.FullName $cached -Force
    Write-Status "Using $SteamApiDllName from: $($best.Directory.FullName)" -Type Success
    return $cached
}

$SteamBridgeSource = @"
using System;
using System.Runtime.InteropServices;
using System.Text;

public static class SteamUgcBridge
{
    [DllImport("kernel32", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern IntPtr LoadLibrary(string path);
    [DllImport("kernel32", CharSet = CharSet.Ansi, ExactSpelling = true)]
    static extern IntPtr GetProcAddress(IntPtr module, string name);

    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int InitFlatFn(IntPtr errMsg);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] [return: MarshalAs(UnmanagedType.U1)] delegate bool InitFn();
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate void VoidFn();
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate IntPtr AccessorFn();
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate ulong StartItemUpdateFn(IntPtr self, uint appId, ulong fileId);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] [return: MarshalAs(UnmanagedType.U1)] delegate bool SetItemPreviewFn(IntPtr self, ulong handle, byte[] path);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate ulong SubmitItemUpdateFn(IntPtr self, ulong handle, byte[] changeNote);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int GetItemUpdateProgressFn(IntPtr self, ulong handle, out ulong processed, out ulong total);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] [return: MarshalAs(UnmanagedType.U1)] delegate bool IsAPICallCompletedFn(IntPtr self, ulong call, [MarshalAs(UnmanagedType.U1)] out bool failed);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] [return: MarshalAs(UnmanagedType.U1)] delegate bool GetAPICallResultFn(IntPtr self, ulong call, IntPtr buffer, int size, int callbackExpected, [MarshalAs(UnmanagedType.U1)] out bool failed);

    const int SubmitItemUpdateResultId = 3404; // k_iSteamUGCCallbacks + 4
    const int SubmitItemUpdateResultSize = 16; // EResult(4) bool(1) pad(3) PublishedFileId_t(8)

    static IntPtr module, ugc, utils;
    static VoidFn runCallbacks, shutdown;
    static GetItemUpdateProgressFn getProgress;
    static IsAPICallCompletedFn isCompleted;
    static GetAPICallResultFn getResult;
    static ulong updateHandle, apiCall;
    static bool initialized;

    static T Fn<T>(string name) where T : class
    {
        IntPtr p = GetProcAddress(module, name);
        if (p == IntPtr.Zero) throw new EntryPointNotFoundException(name);
        return Marshal.GetDelegateForFunctionPointer(p, typeof(T)) as T;
    }

    static IntPtr Accessor(string prefix, int from, int to)
    {
        for (int v = to; v >= from; v--)
        {
            IntPtr p = GetProcAddress(module, prefix + v.ToString("000"));
            if (p != IntPtr.Zero)
                return ((AccessorFn)Marshal.GetDelegateForFunctionPointer(p, typeof(AccessorFn)))();
        }
        return IntPtr.Zero;
    }

    static byte[] Utf8(string s)
    {
        return s == null ? null : Encoding.UTF8.GetBytes(s + "\0");
    }

    public static string Init(string dllPath, uint appId)
    {
        Environment.SetEnvironmentVariable("SteamAppId", appId.ToString());
        Environment.SetEnvironmentVariable("SteamGameId", appId.ToString());

        module = LoadLibrary(dllPath);
        if (module == IntPtr.Zero) return "Could not load " + dllPath + " (Win32 error " + Marshal.GetLastWin32Error() + ")";

        try
        {
            if (GetProcAddress(module, "SteamAPI_InitFlat") != IntPtr.Zero)
            {
                IntPtr err = Marshal.AllocHGlobal(1024);
                try
                {
                    Marshal.WriteByte(err, 0);
                    int res = Fn<InitFlatFn>("SteamAPI_InitFlat")(err);
                    if (res != 0) return "SteamAPI_Init failed (" + res + "): " + Marshal.PtrToStringAnsi(err);
                }
                finally { Marshal.FreeHGlobal(err); }
            }
            else if (!Fn<InitFn>("SteamAPI_Init")())
            {
                return "SteamAPI_Init failed";
            }
            initialized = true;

            runCallbacks = Fn<VoidFn>("SteamAPI_RunCallbacks");
            shutdown     = Fn<VoidFn>("SteamAPI_Shutdown");
            getProgress  = Fn<GetItemUpdateProgressFn>("SteamAPI_ISteamUGC_GetItemUpdateProgress");
            isCompleted  = Fn<IsAPICallCompletedFn>("SteamAPI_ISteamUtils_IsAPICallCompleted");
            getResult    = Fn<GetAPICallResultFn>("SteamAPI_ISteamUtils_GetAPICallResult");

            ugc   = Accessor("SteamAPI_SteamUGC_v", 10, 40);
            utils = Accessor("SteamAPI_SteamUtils_v", 8, 30);
            if (ugc == IntPtr.Zero || utils == IntPtr.Zero) return "ISteamUGC / ISteamUtils interface not available";
        }
        catch (EntryPointNotFoundException e)
        {
            return "steam_api is missing export: " + e.Message;
        }
        return null;
    }

    public static string BeginPreviewUpdate(uint appId, ulong fileId, string previewPath, string changeNote)
    {
        updateHandle = Fn<StartItemUpdateFn>("SteamAPI_ISteamUGC_StartItemUpdate")(ugc, appId, fileId);
        if (updateHandle == ulong.MaxValue) return "StartItemUpdate failed (wrong App ID?)";

        if (!Fn<SetItemPreviewFn>("SteamAPI_ISteamUGC_SetItemPreview")(ugc, updateHandle, Utf8(previewPath)))
            return "SetItemPreview rejected the image";

        apiCall = Fn<SubmitItemUpdateFn>("SteamAPI_ISteamUGC_SubmitItemUpdate")(ugc, updateHandle, Utf8(changeNote));
        if (apiCall == 0) return "SubmitItemUpdate failed";
        return null;
    }

    // Returns true once the submit call has finished; outputs the current upload status meanwhile
    public static bool Poll(out int status, out ulong processed, out ulong total)
    {
        runCallbacks();
        status = getProgress(ugc, updateHandle, out processed, out total);
        bool failed;
        return isCompleted(utils, apiCall, out failed);
    }

    // Returns the EResult of the submit (1 = OK), or -1 if the result could not be read
    public static int GetResult(out bool needsLegalAgreement)
    {
        needsLegalAgreement = false;
        IntPtr buf = Marshal.AllocHGlobal(SubmitItemUpdateResultSize);
        try
        {
            bool failed;
            if (!getResult(utils, apiCall, buf, SubmitItemUpdateResultSize, SubmitItemUpdateResultId, out failed) || failed)
                return -1;
            needsLegalAgreement = Marshal.ReadByte(buf, 4) != 0;
            return Marshal.ReadInt32(buf, 0);
        }
        finally { Marshal.FreeHGlobal(buf); }
    }

    public static void Shutdown()
    {
        if (initialized) { shutdown(); initialized = false; }
    }
}
"@

function Get-EResultText {
    param([int]$Code)
    switch ($Code) {
        2  { "Generic failure" }
        8  { "Invalid parameter (App ID does not match the item?)" }
        9  { "File not found / item does not exist for this App ID" }
        10 { "Steam is busy, try again" }
        15 { "Access denied - you are not the author of this item" }
        16 { "Timeout" }
        17 { "Banned" }
        25 { "Limit exceeded (image too large?)" }
        default { "EResult $Code" }
    }
}

function Update-WorkshopPreview {
    param(
        [string]$DllPath,
        [string]$AppId,
        [string]$PublishedFileId,
        [string]$PreviewPath,
        [string]$Note
    )

    Write-Host ""
    Write-BoxTop
    Write-BoxLine "Uploading Preview Image" -Color $Theme.Accent -Center
    Write-BoxBottom
    Write-Host ""

    if (!("SteamUgcBridge" -as [type])) {
        Add-Type -TypeDefinition $SteamBridgeSource -Language CSharp
    }

    Write-Status "Connecting to the running Steam client..." -Type Progress
    $err = [SteamUgcBridge]::Init($DllPath, [uint32]$AppId)
    if ($err) {
        Write-Status $err -Type Error
        Write-Status "Is Steam running and logged in, and do you own App $AppId?" -Type Info
        [SteamUgcBridge]::Shutdown()
        return $false
    }
    Write-Status "Connected" -Type Success

    try {
        $noteArg = if ($Note) { $Note } else { $null }
        $err = [SteamUgcBridge]::BeginPreviewUpdate([uint32]$AppId, [uint64]$PublishedFileId, $PreviewPath, $noteArg)
        if ($err) {
            Write-Status $err -Type Error
            return $false
        }

        $statusNames = @{ 0 = "Waiting"; 1 = "Preparing config"; 2 = "Preparing content"; 3 = "Uploading content"; 4 = "Uploading preview"; 5 = "Committing" }
        $status = 0; $processed = [uint64]0; $total = [uint64]0
        $deadline = (Get-Date).AddMinutes(5)

        while (![SteamUgcBridge]::Poll([ref]$status, [ref]$processed, [ref]$total)) {
            if ((Get-Date) -gt $deadline) {
                Write-Host ""
                Write-Status "Timed out waiting for Steam" -Type Error
                return $false
            }
            $pct = if ($total -gt 0) { [int](100 * $processed / $total) } elseif ($status -ge 5) { 100 } else { 0 }
            $label = if ($statusNames.ContainsKey($status)) { $statusNames[$status] } else { "Working" }
            Show-Progress -Activity ("{0,-18}" -f $label) -PercentComplete $pct
            Start-Sleep -Milliseconds 100
        }
        Show-Progress -Activity ("{0,-18}" -f "Done") -PercentComplete 100
        Write-Host ""
        Write-Host ""

        $needsLegal = $false
        $result = [SteamUgcBridge]::GetResult([ref]$needsLegal)

        if ($result -eq 1) {
            Write-Status "Preview image updated successfully!" -Type Success
            if ($needsLegal) {
                Write-Status "You still need to accept the Steam Workshop legal agreement for the item to be visible" -Type Warning
            }
            return $true
        }

        $msg = if ($result -lt 0) { "Could not read the upload result" } else { Get-EResultText $result }
        Write-Status "Upload failed: $msg" -Type Error
        return $false
    }
    finally {
        [SteamUgcBridge]::Shutdown()
    }
}

# ══════════════════════════════════════════════════════════════════════════════
# MAIN EXECUTION
# ══════════════════════════════════════════════════════════════════════════════

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Clear-Host
Write-Banner

# Steam must be running - we piggyback on its login, just like in-game mod uploaders
$steamRoot = Get-SteamRoot
$activeUser = Get-ActiveSteamUser
if (!$steamRoot -or !(Get-Process steam -ErrorAction SilentlyContinue) -or !$activeUser) {
    Write-Status "Steam is not running or not logged in. Start Steam and try again." -Type Error
    Write-Host ""
    exit 1
}
$libraries = Get-SteamLibraries -SteamRoot $steamRoot
$installedGames = Get-InstalledGames -Libraries $libraries

# Check for drag-and-drop (image file passed as first argument)
if ($ImagePath -and (Test-Path $ImagePath) -and !$PublishedFileId) {
    Write-BoxTop
    Write-BoxLine "Drag & Drop Mode Detected" -Color $Theme.Accent -Center
    Write-BoxBottom
    Write-Host ""
}

# Collect Image Path
if (!$ImagePath) {
    Write-Host ""
    Write-BoxTop
    Write-BoxLine "Select Preview Image" -Color $Theme.Accent -Center
    Write-BoxDivider
    Write-BoxLine ""
    Write-BoxLine "  [1] Browse for image (opens file picker)" -Color $Theme.Text
    Write-BoxLine "  [2] Enter path manually" -Color $Theme.Text
    Write-BoxLine ""
    Write-BoxBottom

    $choice = Read-StyledInput "Choose option (1/2)"

    if ($choice -eq "2") {
        $ImagePath = (Read-StyledInput "Enter path to preview image").Trim('"')
    } else {
        Write-Host ""
        Write-Status "Opening file picker..." -Type Progress
        $ImagePath = Open-ImageFilePicker

        if (!$ImagePath) {
            Write-Host ""
            Write-Status "No file selected" -Type Error
            Write-Host ""
            exit 1
        }

        Write-Status "Selected: $ImagePath" -Type Success
    }
}

$imageCheck = Test-ImageFile -Path $ImagePath
if (!$imageCheck.Valid) {
    Write-Host ""
    Write-Status $imageCheck.Error -Type Error
    Write-Host ""
    exit 1
}

$ImagePath = $imageCheck.FullPath

# Collect Published File ID (plain ID or full workshop URL)
if (!$PublishedFileId) {
    Write-Host ""
    Write-Host "  $($Icons.Star) " -ForegroundColor $Theme.Muted -NoNewline
    Write-Host "Tip: Paste the workshop URL or just the ID: " -ForegroundColor $Theme.Muted -NoNewline
    Write-Host "steamcommunity.com/sharedfiles/filedetails/?id=" -ForegroundColor $Theme.Secondary -NoNewline
    Write-Host "[ID]" -ForegroundColor $Theme.Accent

    $PublishedFileId = Read-StyledInput "Enter Workshop Item ID or URL"
}

if ($PublishedFileId -match '[?&]id=(\d+)') { $PublishedFileId = $matches[1] }
$PublishedFileId = $PublishedFileId.Trim()

if ($PublishedFileId -notmatch '^\d+$') {
    Write-Host ""
    Write-Status "Invalid Published File ID. Must be numeric." -Type Error
    Write-Host ""
    exit 1
}

# Look up the item -> App ID, title, author
Write-Host ""
Write-Status "Looking up workshop item..." -Type Progress
$item = Get-WorkshopItemDetails -PublishedFileId $PublishedFileId

if ($item) {
    if ($item.Title) { Write-Status "Item: $($item.Title)" -Type Success }
    if ($item.Creator -and $item.Creator -ne $activeUser) {
        Write-Status "The logged-in Steam account is not the author of this item - the upload will likely be denied" -Type Warning
    }
} else {
    Write-Status "Could not look up the item (private/hidden or offline)" -Type Warning
}

# Collect App ID: explicit parameter > detected from item > pick from installed games
if (!$AppId) {
    if ($item -and $item.AppId -and $item.AppId -ne "0") {
        $detectedName = Get-AppName -AppId $item.AppId -InstalledGames $installedGames
        $display = if ($detectedName) { "$detectedName ($($item.AppId))" } else { $item.AppId }
        Write-Status "Detected game: $display" -Type Success

        $answer = Read-StyledInput "Press Enter to use it, [L] to pick from installed games, or type an App ID"
        if (!$answer) {
            $AppId = $item.AppId
        } elseif ($answer -match '^[lL]$') {
            $AppId = Select-AppFromList -InstalledGames $installedGames
        } else {
            $AppId = $answer
        }
    } else {
        $AppId = Select-AppFromList -InstalledGames $installedGames
    }
}

$AppId = "$AppId".Trim()
if ($AppId -notmatch '^\d+$') {
    Write-Host ""
    Write-Status "Invalid App ID. Must be numeric." -Type Error
    Write-Host ""
    exit 1
}

$game = $installedGames | Where-Object AppId -eq $AppId | Select-Object -First 1
$appName = if ($game) { $game.Name } else { Get-AppName -AppId $AppId -InstalledGames $installedGames }

# Display Summary
Write-Host ""
Write-BoxTop
Write-BoxLine "Configuration Summary" -Color $Theme.Accent -Center
Write-BoxBottom
Write-Field -Label "Image File" -Value (Split-Path $ImagePath -Leaf)
Write-Field -Label "Image Size" -Value "$([math]::Round($imageCheck.Size / 1KB, 1)) KB"
Write-Field -Label "Workshop ID" -Value $PublishedFileId
if ($item -and $item.Title) { Write-Field -Label "Item" -Value $item.Title }
Write-Field -Label "App ID" -Value $(if ($appName) { "$AppId ($appName)" } else { $AppId })
Write-Field -Label "Steam User" -Value $activeUser

# Locate Steamworks API
Write-Host ""
$dll = Get-SteamApiDll -Libraries $libraries -Game $game
if (!$dll) {
    Write-Status "No usable $SteamApiDllName found in your Steam games." -Type Error
    Write-Status "Pass one with -SteamApiDll <path> (from any recent Steam game)." -Type Info
    Write-Host ""
    exit 1
}

$ok = Update-WorkshopPreview -DllPath $dll -AppId $AppId -PublishedFileId $PublishedFileId -PreviewPath $ImagePath -Note $ChangeNote

Write-Host ""
Write-Host "  $($Icons.Star) " -ForegroundColor $Theme.Accent -NoNewline
Write-Host "Workshop URL: " -ForegroundColor $Theme.Muted -NoNewline
Write-Host "https://steamcommunity.com/sharedfiles/filedetails/?id=$PublishedFileId" -ForegroundColor $Theme.Primary
Write-Host ""

if (!$ok) { exit 1 }
