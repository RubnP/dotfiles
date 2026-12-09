# dotfiles

Arch Linux + [Hyprland](https://hypr.land) (config en Lua) + [Noctalia](https://github.com/noctalia-dev/noctalia) como shell,
kitty, zsh y Starship. Los colores salen del fondo de pantalla: Noctalia genera la paleta y la aplica a
Hyprland, kitty, GTK, Qt y btop.

Dos perfiles de máquina que comparten casi todo:

| Perfil    | Máquina            | Diferencias                                                                     |
|-----------|--------------------|---------------------------------------------------------------------------------|
| `desktop` | Sobremesa          | 2 monitores: BenQ (izquierda, principal, ws 1-5) y LG UltraGear 180 Hz (derecha, ws 6-10). Dock solo en la BenQ |
| `laptop`  | ThinkPad E14       | Pantalla interna + externos automáticos, touchpad (scroll natural, tap), gestos, bloqueo/suspensión por inactividad |

## Instalación en un Arch recién instalado

```bash
sudo pacman -S --needed git
git clone https://github.com/RubnP/dotfiles ~/repos/dotfiles
~/repos/dotfiles/install.sh
```

Reinicia y elige la sesión Hyprland en SDDM. El perfil se detecta solo (batería = `laptop`); para forzarlo:
`./install.sh --host laptop`.

El instalador:

1. Instala los paquetes de `packages/` (oficiales + AUR con yay/paru; instala `yay-bin` si no hay helper) y el driver
   Vulkan/VA-API de la GPU que detecte.
2. Enlaza la config del repo en `~` (lo que ya existiera se mueve a `~/.local/state/dotfiles/backup/<fecha>/`).
3. Activa NetworkManager, bluetooth, power-profiles-daemon y SDDM, pone zsh como shell y hace que el botón de
   encendido abra el menú de sesión.

Opciones: `--dry-run` (enseña lo que haría), `--links-only` (solo enlaces, sin paquetes ni sudo),
`--reset-gui` (descarta los cambios hechos desde la GUI de Noctalia para que mande el repo).

## Día a día

Como la config está enlazada, editar el repo cambia el sistema al momento (Hyprland y Noctalia recargan solos).

```bash
dotfiles status         # enlaces y cambios pendientes en git
dotfiles apply          # rehace enlaces y recarga Hyprland/Noctalia
dotfiles update         # git pull + apply
dotfiles host laptop    # cambia de perfil
dotfiles noctalia-diff  # ajustes cambiados desde la GUI de Noctalia que aún no están en el repo
```

Lo que cambies desde la ventana de ajustes de Noctalia se guarda en `~/.local/state/noctalia/settings.toml`
(fuera del repo). Si quieres conservarlo, cópialo a `config/noctalia/*.toml`.

### Calendario

La barra muestra el próximo evento ("Reunión · en 20 min") con el plugin de la comunidad
[Meeting Bar](https://github.com/noctalia-dev/community-plugins/tree/main/meeting-bar), y Noctalia avisa antes de
cada evento. En cada máquina nueva, una vez:

```bash
noctalia msg plugins enable yuta/meeting-bar
```

Después conecta cada cuenta de Google en Ajustes (`Super + Alt + Espacio`) → Calendario → Cuentas → Añadir cuenta →
Google → Guardar y conectar. Las cuentas y sus tokens se quedan en la máquina (settings de Noctalia + gnome-keyring),
no en el repo. Clic izquierdo en el widget: calendario (clic en un evento lo abre en Google Calendar). Clic derecho:
entrar en la reunión.

Lo específico de cada máquina que no debe ir al repo va en `~/.zshrc.local` y `~/.zprofile.local`.
Los fondos van en `~/Pictures/Wallpapers` (no se guardan en el repo). Los fondos extra anchos (proporción
2.4:1 o más, p. ej. 3840x1080) se extienden solos por todas las pantallas cuando hay más de una; los normales se
recortan en cada pantalla. Lo decide `bin/wallpaper-fit`, que Noctalia ejecuta en cada cambio de fondo.

## Estructura

```
config/hypr/hyprland.lua        punto de entrada: detecta el perfil y carga el resto
config/hypr/conf/*.lua          común: programas, entorno, aspecto, input, atajos, reglas, autostart
config/hypr/hosts/<perfil>.lua  monitores, workspaces, touchpad
config/noctalia/base.toml       barra, dock, tema, plantillas de color
config/noctalia/hosts/*.toml    ajustes por perfil
config/kitty/kitty.conf
config/starship.toml            prompt powerline con colores ANSI (sigue la paleta del fondo)
config/qt6ct/qt6ct.conf.in      se genera con tu $HOME
home/.zshrc, home/.zprofile
packages/*.txt                  pacman.txt, aur.txt, desktop.txt, laptop.txt
bin/dotfiles                    helper
install.sh
```

## Atajos

`Super` es la tecla principal. `hyprctl binds` lista todos.

| Atajo | Acción |
|---|---|
| `Super + Enter` | Terminal (kitty) |
| `Super + Espacio` | Lanzador de Noctalia |
| `Super + Alt + Espacio` | Ajustes de Noctalia |
| `Super + E` | Gestor de archivos (Dolphin) |
| `Super + Shift + V` | Historial del portapapeles |
| `Super + Shift + W` | Selector de fondo |
| `Super + W` / `Super + Q` | Cerrar ventana |
| `Super + V` | Alternar flotante |
| `Super + F` / `Super + Shift + F` | Pantalla completa / maximizar |
| `Super + P` | Pseudo-tiling |
| `Super + J` | Cambiar orientación del split |
| `Super + Z` | Cambiar distribución de teclado (us / es) |
| `Super + ←↑→↓` | Mover el foco |
| `Super + Shift + ←↑→↓` | Mover la ventana |
| `Super + 1…0` | Ir al workspace 1-10 |
| `Super + Shift + 1…0` | Mover ventana al workspace 1-10 |
| `Super + S` / `Super + Shift + S` | Scratchpad / mandar ventana al scratchpad |
| `Super + rueda` | Workspace siguiente/anterior |
| `Super + clic izq./der.` | Mover / redimensionar ventana |
| `Super + L` | Bloquear |
| `Super + Escape`, botón de encendido | Menú de sesión |
| `Super + M` | Salir de Hyprland |
| `Impr` / `Shift + Impr` / `Super + Shift + P` | Captura de zona / de pantalla / de zona |
| Teclas multimedia | Volumen, micro, brillo, reproducción |
| Touchpad, 3 dedos horizontal | Cambiar de workspace (portátil) |
