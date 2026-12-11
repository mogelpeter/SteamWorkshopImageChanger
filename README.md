# Steam Workshop Image Changer

[![License: MIT](https://img.shields.io/badge/license-MIT-718096?style=flat-square)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-Windows-4a5568?style=flat-square)](#)
[![Status](https://img.shields.io/badge/status-stable-b7791f?style=flat-square)](#)
[![Written in](https://img.shields.io/badge/written%20in-PowerShell-b7791f?style=flat-square)](#)
[![Discord](https://img.shields.io/badge/Discord-join%20the%20server-5865F2?style=flat-square&logo=discord&logoColor=white)](https://discord.gg/Vb48qwrg9B)
[![Discord user](https://img.shields.io/badge/Discord-%40mogelpeter-5865F2?style=flat-square&logo=discord&logoColor=white)](https://discord.gg/Vb48qwrg9B)

A PowerShell script to change the preview/thumbnail image of your Steam Workshop items.

**No separate login required!** Connects directly to your running Steam client.

## Features

- Beautiful themed command-line interface
- **No login required** - Uses your running Steam client session
- **Auto-detects Steam profile** - Reads from your local Steam installation
- **Browse your Workshop items** - Select from a list instead of entering IDs manually
- **Auto-detects App ID** - Automatically finds the game for your workshop item
- **File picker dialog** - Browse for images using Windows Explorer
- Auto-downloads required dependencies on first run

## Requirements

- Windows 10 or later
- PowerShell 5.1 or later
- .NET Framework 4.x (pre-installed on Windows)
- **Steam must be running and logged in**

## Installation

1. Clone or download this repository
2. Run the script from PowerShell

```powershell
.\SteamWorkshopImageChanger.ps1
```

## Usage

### Interactive Mode (Recommended)

Simply run the script without arguments:

```powershell
.\SteamWorkshopImageChanger.ps1
```

The script will guide you through:
1. Selecting an image (file picker or manual path)
2. Auto-detecting your Steam account
3. Browsing your Workshop items or entering an ID manually
4. Automatic upload via your Steam client

### Command-Line Arguments

```powershell
.\SteamWorkshopImageChanger.ps1 -ImagePath "preview.jpg" -PublishedFileId "1234567890"
```

| Parameter | Description |
|-----------|-------------|
| `-ImagePath` | Path to the new preview image |
| `-PublishedFileId` | Workshop item ID (from URL) |
| `-AppId` | Game's Steam App ID (optional, auto-detected) |
| `-ChangeNote` | Change note for the item's change log (default: `Updated preview image`, empty = none) |
| `-SteamApiDll` | Custom path to `steam_api64.dll` (optional, otherwise taken from an installed game) |

`-PublishedFileId` also accepts the full workshop URL.

## Image Requirements

- **Formats**: JPG, JPEG, PNG, GIF
- **Size**: Max 1MB
- **Resolution**: 640x360 recommended by Steam

## How It Works

This script uses **Steamworks.NET** to communicate directly with your running Steam client:

1. Connects to your Steam client via the Steamworks SDK
2. Calls `SteamUGC.StartItemUpdate()` to begin the update
3. Calls `SteamUGC.SetItemPreview()` to set the new image
4. Calls `SteamUGC.SubmitItemUpdate()` to upload

No separate authentication needed - it uses your existing Steam session.

## First Run

On first run, the script will automatically download:
- **Steamworks.NET** - C# wrapper for the Steamworks SDK
- **steam_api64.dll** - Native Steam API library

These files are cached in the `steamworks/` folder and excluded from git.

## Troubleshooting

### "Could not connect to Steam"
- Make sure Steam is running
- Make sure you're logged in to Steam
- Try restarting Steam

### "Access denied" / "No permission"
- You must be the owner of the Workshop item
- Or have been granted edit permissions

### Image not updating
- Changes may take a few minutes to appear
- Clear your browser cache
- Check that the image is under 1MB

## Credits

Inspired by [TechnologicNick/SteamChangePreview](https://github.com/TechnologicNick/SteamChangePreview)

Uses [Steamworks.NET](https://github.com/rlabrecque/Steamworks.NET) for Steam API access.

## License

MIT License
