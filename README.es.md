<p align="center"><img src="launcher/public/brand/marea.svg" width="96" alt="Logotipo de MAREA"></p>
<h1 align="center">MAREA</h1>
<p align="center">Una capa de compatibilidad de Xbox Series para Windows, con estilo neón.<br><b><a href="README.md">English</a></b></p>

![Launcher de MAREA](docs/images/launcher.png)

MAREA es una versión modificada de un proyecto de código abierto ya existente, que aporta la emulación. Los autores originales están en [CREDITS.md](CREDITS.md). Esto es lo que cambia MAREA:

- Nombre, icono y pantalla de inicio nuevos.
- Launcher rediseñado: barra lateral, tarjetas y colores neón rosa y cian.
- Menú de ajustes (**F10**) y panel de rendimiento (**F9**) rediseñados dentro del juego.
- Sin actualizaciones automáticas: se actualiza desde este repositorio.
- `build.ps1`, que lo compila y prepara todo con un solo comando.

![Paneles dentro del juego](docs/images/overlay.png)

*Los paneles del juego, con datos de ejemplo.*

**Aquí no hay archivos del juego.** Necesitas tu propia copia. MAREA no tiene relación con los creadores del juego.

## Descargar

Descarga `MAREA-Setup.exe` desde [Lanzamientos](https://github.com/tryhardxabiolo203-png/marea/releases/latest) y ábrelo. Después elige la carpeta de tu juego en MAREA y, si quieres, importa una partida. No necesitas el código ni los pasos de compilación de abajo.

El instalador no está firmado, así que Windows puede mostrar un aviso. Si prefieres no fiarte de él, compila MAREA tú mismo.

## Qué necesitas

- Windows 10 u 11 de 64 bits y un procesador con AVX2.
- NVIDIA RTX, o AMD Radeon RX 6000 o posterior (experimental), con 8 GB de VRAM o más.
- Para compilarlo: unos 20 GB libres en el disco para las herramientas y la compilación.

## Cómo compilarlo

### 1. Instala las herramientas

Abre PowerShell y ejecuta estos comandos de uno en uno. Sáltate los que ya tengas. Windows puede pedirte permiso.

```powershell
winget install -e --id Git.Git
winget install -e --id Rustlang.Rustup
winget install -e --id OpenJS.NodeJS.LTS
winget install -e --id pnpm.pnpm
winget install -e --id Microsoft.WindowsSDK.10.0.26100
winget install -e --id Microsoft.VisualStudio.2022.BuildTools --override "--passive --wait --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
```

**Cierra PowerShell y ábrelo de nuevo** para que encuentre las herramientas.

### 2. Descarga el código

```powershell
git clone https://github.com/tryhardxabiolo203-png/marea.git
cd marea
```

### 3. Compila

```powershell
powershell -ExecutionPolicy Bypass -File .\build.ps1
```

La primera vez tarda entre 10 y 20 minutos, según tu procesador. Si falta alguna herramienta, el script te dice cuál y cómo instalarla. Para una compilación de prueba más rápida, añade `-Fast`.

### 4. Juega

```powershell
.\dist\MAREA\marea-launcher.exe
```

Elige la carpeta de tu juego en el launcher. Él descarga los componentes gráficos para tu tarjeta desde las webs de sus fabricantes. Puedes mover la carpeta `dist\MAREA` a donde quieras, pero con todos sus archivos juntos.

### Actualizar

Cierra MAREA y ejecuta esto en la carpeta del código. Tus partidas y ajustes se conservan.

```powershell
git pull
powershell -ExecutionPolicy Bypass -File .\build.ps1
```

## Problemas

| Mensaje | Qué hacer |
| --- | --- |
| `la ejecución de scripts está deshabilitada` | Usa el comando completo del paso 3, con `-ExecutionPolicy Bypass`. |
| `Missing tools` | Ejecuta los comandos que indica y abre PowerShell de nuevo. |
| `link.exe not found` | Instala las Visual Studio Build Tools del paso 1. |
| Se queda sin memoria al compilar | Cierra otros programas o compila con `-Fast`. |

Los ajustes, controles, mods y la solución de problemas están en el [manual completo](docs/VODKA-README.md), en inglés.

## Licencia y créditos

[GPL-3.0-or-later](LICENSE). Si compartes una compilación, comparte también su código. MAREA existe gracias al trabajo de mucha gente: mira [CREDITS.md](CREDITS.md).
