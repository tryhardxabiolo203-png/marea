<p align="center"><img src="launcher/public/brand/marea.svg" width="96" alt="MAREA logo"></p>
<h1 align="center">MAREA</h1>
<p align="center">An Xbox Series compatibility layer for Windows, with a neon look.<br><b><a href="README.es.md">Español</a></b></p>

![MAREA launcher](docs/images/launcher.png)

MAREA is a modified version of an existing open-source project, which provides the emulation. The original authors are in [CREDITS.md](CREDITS.md). What MAREA changes:

- New name, icon and splash screen.
- Redesigned launcher: side rail, cards, and pink and cyan neon colors.
- Redesigned in-game settings menu (**F10**) and performance panel (**F9**).
- No self-update: you update it from this repository.
- `build.ps1`, which builds and packages everything with one command.

![In-game panels](docs/images/overlay.png)

*The in-game panels, shown with sample data.*

**There are no game files here.** You need your own copy of the game. MAREA is independent of the game's developer and publisher.

## Download

Get `MAREA-Setup.exe` from [Releases](https://github.com/tryhardxabiolo203-png/marea/releases/latest) and open it. Then choose your game folder in MAREA and, if you want, import a save. You do not need the source code or the build steps below.

The installer is not signed, so Windows may show a warning. If you prefer not to trust it, build MAREA yourself.

## What you need

- Windows 10 or 11, 64-bit, and a CPU with AVX2.
- NVIDIA RTX, or AMD Radeon RX 6000 or newer (experimental), with 8 GB of VRAM or more.
- To build it: about 20 GB of free disk space for the tools and the build.

## Build it

### 1. Install the tools

Open PowerShell and run these one at a time. Skip any you already have. Windows may ask for permission.

```powershell
winget install -e --id Git.Git
winget install -e --id Rustlang.Rustup
winget install -e --id OpenJS.NodeJS.LTS
winget install -e --id pnpm.pnpm
winget install -e --id Microsoft.WindowsSDK.10.0.26100
winget install -e --id Microsoft.VisualStudio.2022.BuildTools --override "--passive --wait --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
```

**Close PowerShell and open it again** so it finds the new tools.

### 2. Download the source

```powershell
git clone https://github.com/tryhardxabiolo203-png/marea.git
cd marea
```

### 3. Build

```powershell
powershell -ExecutionPolicy Bypass -File .\build.ps1
```

It takes about 10 to 20 minutes the first time, depending on your CPU. If a tool is missing, the script says which one and how to install it. For a quicker test build, add `-Fast`.

### 4. Play

```powershell
.\dist\MAREA\marea-launcher.exe
```

Choose your game folder in the launcher. It downloads the graphics components for your GPU from their publishers. You can move the `dist\MAREA` folder anywhere, but keep its files together.

### Update

Close MAREA, then run this in the source folder. Your saves and settings stay.

```powershell
git pull
powershell -ExecutionPolicy Bypass -File .\build.ps1
```

## Problems

| Message | What to do |
| --- | --- |
| `running scripts is disabled` | Use the full command from step 3, with `-ExecutionPolicy Bypass`. |
| `Missing tools` | Run the commands it lists, then open a new PowerShell window. |
| `link.exe not found` | Install the Visual Studio Build Tools from step 1. |
| The build runs out of memory | Close other programs, or build with `-Fast`. |

Settings, controls, mods and troubleshooting are covered in the [full manual](docs/VODKA-README.md).

## License and credits

[GPL-3.0-or-later](LICENSE). If you share a build, share its source too. MAREA exists thanks to the work of many people: see [CREDITS.md](CREDITS.md).
