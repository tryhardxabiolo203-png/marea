<p align="center"><img src="launcher/public/brand/marea.svg" width="96" alt="MAREA logo"></p>
<h1 align="center">MAREA</h1>
<p align="center">An Xbox Series compatibility layer for Windows, with a neon look.<br><b><a href="README.es.md">Español</a></b></p>

![MAREA launcher](docs/images/launcher.png)

MAREA is a **modified version of [VODKA](https://git.gtahub.st/skuza/vodka) 0.8.1 by skuza**. The emulation and performance are VODKA's. What MAREA changes:

- New name, icon and splash screen.
- Redesigned launcher: side rail, cards, and pink and cyan neon colors.
- Redesigned in-game settings menu (**F10**) and performance panel (**F9**).
- No self-update, because VODKA's releases would replace MAREA.
- `build.ps1`, which builds and packages everything with one command.

![In-game panels](docs/images/overlay.png)

*The in-game panels, shown with sample data.*

**There are no game files here, and no ready-made programs.** You need your own copy of the game, and you build MAREA yourself with the steps below. MAREA is independent of the game's developer and publisher.

## What you need

- Windows 10 or 11, 64-bit, and a CPU with AVX2.
- NVIDIA RTX, or AMD Radeon RX 6000 or newer (experimental), with 8 GB of VRAM or more.
- About 20 GB of free disk space for the tools and the build.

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

Settings, controls, mods and troubleshooting are covered in [VODKA's original README](docs/VODKA-README.md).

## License and credits

[GPL-3.0-or-later](LICENSE), like VODKA. If you share a build, share its source too. MAREA exists thanks to skuza and many other people: see [CREDITS.md](CREDITS.md).
