# NEPLAN 360 Student en Linux con Wine

Scripts para abrir la versión de estudiante de NEPLAN en Linux. No es un proyecto
oficial de NEPLAN y no incluye archivos de NEPLAN ni de Microsoft: los scripts los
descargan de sus servidores.

## Estado

Probado a mano el 22/12/2026 con NEPLAN 10.9.10.0, Wine 11.23, WebView2 159.0.4402.78
y una distribución basada en Arch, con KDE y Wayland.

| Qué | Estado |
|---|---|
| La ventana de NEPLAN abre | Comprobado |
| WebView2 arranca y descarga la página de acceso (HTTP 200) | Comprobado |
| Los campos de usuario y contraseña se ven | Comprobado |
| Registro e inicio de sesión | Comprobado |
| La ventana principal se dibuja bien | Comprobado |
| Editor de redes, flujo de carga y demás cálculos | **Pendiente** |
| `instalar.sh` completo, de principio a fin | **Pendiente** (los pasos se hicieron a mano) |

## Uso

Hace falta `wine`, `winetricks`, `cabextract`, `curl`, `python3` y unos 3 GB libres.
No usa sudo.

```bash
./instalar.sh
./neplan.sh
```

Se instala en `~/.wine-neplan`. Si esa carpeta ya existe, el instalador se detiene.
Para usar otra: `NEPLAN_PREFIX=/ruta ./instalar.sh` (y lo mismo con `neplan.sh`).

La ventana de NEPLAN no muestra un botón para crear cuenta. Se crea en la
[página oficial de registro](https://demo.neplan.ch/NEPLAN360_Student/account/Register).

## Qué falla y cómo se soluciona

**1. El instalador no abre.** NEPLAN se distribuye por ClickOnce y Wine no lo admite:

    Unable to find the entry point "ShOpenVerbApplication" in "dfshim.dll"

`bajar_neplan.py` lee el manifiesto oficial, descarga los archivos y comprueba el hash
de cada uno.

**2. Se cierra al arrancar.** Con `wine-mono`, el .NET libre de Wine:

    Failed to run module constructor ... TypeInitializationException

Se instala el .NET Framework 4.8 de Microsoft. Probablemente `wine-mono` choca con la
ofuscación del ejecutable, pero no está confirmado.

**3. Se queda en «Loading...».** El formulario de acceso es una página web incrustada:

    WebView2: Failed to find an installed WebView2 runtime

Se instala WebView2, con el prefijo en modo Windows 10.

**4. WebView2 se cae una y otra vez.** Wine no implementa DirectComposition:

    DCompositionCreateDevice failed: No implementado (0x80004001)

`ajustar_webview2.sh` lo hace dibujar por software (SwiftShader) y presenta
`msedgewebview2.exe` como Windows 8.1. En las pruebas, la variable
`WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS` no tuvo efecto; la directiva del registro sí.
Con `--use-angle=gl` y `--use-angle=d3d11` también hubo errores gráficos.

**5. Tras iniciar sesión, la ventana sale parte en negro y parte en blanco.** La interfaz
(WPF) dibuja con la tarjeta gráfica. `ajustar_webview2.sh` lo desactiva con
`DisableHWAcceleration`; hay que volver a abrir NEPLAN para que se aplique.

## Límites

- No se buscó el conjunto mínimo de ajustes: puede que alguno sobre.
- El ajuste incluye `--no-proxy-server`. Si tu red exige proxy, quítalo de
  `ajustar_webview2.sh` y vuelve a ejecutarlo.
- NEPLAN no se actualiza solo. Para actualizarlo, ciérralo y ejecuta
  `python3 bajar_neplan.py ~/.wine-neplan/drive_c/NEPLAN`.
- El dibujo por software puede ir lento.

## Licencia

[GPL-3.0](LICENSE), solo para estos scripts. NEPLAN, .NET y WebView2 tienen sus propias
licencias.
