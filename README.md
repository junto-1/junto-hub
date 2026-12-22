# Junto Hub

Catálogo web + instalador de las apps de **junto-1** para Windows. Se sirve como GitHub Pages en `https://junto-1.github.io/junto-hub/`.

## Contenido

| Archivo | Qué es |
|---|---|
| `index.html` + `styles.css` + `app.js` | Catálogo web: tarjeta por app con descarga directa, enlace al repo y snippet de instalación. |
| `catalog.json` | **Fuente única de verdad**: lista de apps, URLs de descarga, rutas del exe y el enlace de Patreon. Lo leen tanto la web como `install.ps1`. |
| `install.ps1` | Instalador de PowerShell (5.1 / 7+). |

## Instalador rápido

```powershell
irm https://raw.githubusercontent.com/junto-1/junto-hub/main/install.ps1 | iex
```

Menú interactivo: escribe `1`, `1,3`, `all` o `q`.

### Flags

```powershell
.\install.ps1 -List                        # lista las apps del catálogo
.\install.ps1 -App medalla                 # instala una
.\install.ps1 -App medalla,memory-cleaner  # instala varias
.\install.ps1 -All                         # instala todo
.\install.ps1 -Uninstall medalla           # desinstala (borra carpeta + acceso directo)
.\install.ps1 -List -CatalogPath .\catalog.json   # prueba local sin tocar GitHub
```

Qué hace al instalar: descarga el `.zip` del `download_url` del catálogo, lo extrae en `%LOCALAPPDATA%\JuntoHub\<id>\`, crea un acceso directo en el menú Inicio (`...\Programs\JuntoHub\`) apuntando al exe declarado en `exe`, e imprime la ruta instalada.

## Añadir una app nueva

1. Sube el binario como asset de GitHub Release en su repo (`junto-1/<Repo>`) con el nombre de asset que quieras.
2. Edita `catalog.json` y añade un objeto a `apps`:

   ```json
   {
     "id": "mi-app",
     "name": "Mi App",
     "tagline": "Frase corta",
     "description": "Qué hace, en una o dos frases.",
     "version": "0.1.0",
     "repo": "junto-1/MiApp",
     "asset": "MiApp-v0.1.0-win64.zip",
     "download_url": "https://github.com/junto-1/MiApp/releases/latest/download/MiApp-v0.1.0-win64.zip",
     "exe": "MiApp.exe",
     "tags": ["tag1", "tag2"],
     "platform": "Windows 10/11 x64",
     "license_model": "Binario gratis · Source en Patreon"
   }
   ```

   - `exe` es la ruta **dentro del zip extraído** hasta el ejecutable (si el zip trae carpeta propia, inclúyela, p. ej. `"Medalla/medalla-gui.exe"`).
   - `download_url` debe coincidir con el nombre del asset publicado.

3. Haz commit y push — la web y el instalador lo recogen solos en la próxima carga.

## Notas

- Los binarios son gratis; el código fuente completo está en [Patreon](https://www.patreon.com/c/Junto777) (enlace centralizado en `catalog.json` → `patreon_url`).
- El instalador no requiere admin: instala en `%LOCALAPPDATA%`.
