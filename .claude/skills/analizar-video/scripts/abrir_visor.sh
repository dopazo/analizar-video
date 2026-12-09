#!/bin/sh
# Abre en el visor el video de esta carpeta <video>_analisis (macOS y Linux).
# La skill lo deja solo en cada carpeta. A mano: copialo ahi (en macOS con el
# nombre abrir_visor.command), dale permiso con chmod +x y, si la skill esta
# instalada en otro lugar, cambia solo la linea SKILL.
SKILL="$HOME/.claude/skills/analizar-video"
# Abierto desde el explorador de archivos, el PATH puede venir incompleto.
PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
uv run "$SKILL/scripts/visor.py" "$(dirname "$0")" "$@" || {
  printf 'Presiona Enter para cerrar... '
  read -r _
}
