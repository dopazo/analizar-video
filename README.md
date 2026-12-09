# analizar-video

Skill para que tu agente de código (Claude Code, Codex, etc.)
**trabaje con grabaciones locales**: transcribirlas con timestamps, preguntarles
cosas, sacar actas, y mirar lo que se mostró en pantalla, todo sin subir el
archivo a ningún lado.

Pensada para reuniones internas, levantamientos de requerimientos con clientes y
walkthroughs de procesos.

Son cinco scripts de Python sin estado y un archivo de instrucciones. Los
scripts los puede invocar cualquier agente —o tú a mano—; el archivo de
instrucciones le enseña al agente cuándo y cómo usarlos.

![El visor: el video con la transcripción sincronizada, quién habla y los capítulos del índice en la barra](docs/visor.png)

<sub>Reunión ficticia armada para la captura con [`docs/demo/`](docs/demo/).</sub>

## Instalar

Clona este repo y copia `.claude/skills/analizar-video/` donde quieras, pásale
la URL del repo a tu agente y pídele que la instale, o usa estos comandos.
Primero elige el destino con **una** de las dos líneas y luego corre la
descarga (sirve también para actualizar).

**Windows (PowerShell)**

```powershell
$destino = "$HOME\.claude\skills"   # usuario: todos tus proyectos
$destino = "$PWD\.claude\skills"    # proyecto: corre esto dentro de la carpeta del proyecto
```

```powershell
$ProgressPreference = "SilentlyContinue"
$zip = "$env:TEMP\analizar-video.zip"; $tmp = "$env:TEMP\analizar-video"
Invoke-WebRequest https://github.com/dopazo/analizar-video/archive/refs/heads/main.zip -OutFile $zip
Expand-Archive $zip $tmp -Force
New-Item -ItemType Directory -Force $destino | Out-Null
Remove-Item "$destino\analizar-video" -Recurse -Force -ErrorAction SilentlyContinue
Copy-Item "$tmp\analizar-video-main\.claude\skills\analizar-video" $destino -Recurse
Remove-Item $zip, $tmp -Recurse -Force
Write-Host "Instalada en $destino\analizar-video"
```

**macOS y Linux**

```bash
destino="$HOME/.claude/skills"   # usuario: todos tus proyectos
destino="$PWD/.claude/skills"    # proyecto: corre esto dentro de la carpeta del proyecto
```

```bash
mkdir -p "$destino" && rm -rf "$destino/analizar-video"
curl -sL https://github.com/dopazo/analizar-video/archive/refs/heads/main.tar.gz \
  | tar -xz -C "$destino" --strip-components=3 analizar-video-main/.claude/skills/analizar-video
echo "Instalada en $destino/analizar-video"
```

Después instala lo que pide: [uv](https://docs.astral.sh/uv/) y `ffmpeg`, y
descarga el modelo de transcripción. El detalle por
sistema, y sin permisos de administrador, está en [Requisitos](#requisitos) y
[Modelo de transcripción](#modelo-de-transcripción). Para usarla sin agente, mira
"Uso directo de los scripts" en [Detalles técnicos](#detalles-técnicos).

## Qué puedes pedirle

```
> transcribe reunion_cliente.mp4 y hazme un acta
> ¿qué se dijo sobre los plazos de despacho?
> lista los requerimientos con su cita textual y timestamp
> ¿en qué minuto se habló del tablero de operaciones?
> muéstrame qué había en pantalla cuando explicaban el proceso de carga
> resume esta sesión como manual paso a paso
> transcribe toda la carpeta de sesiones del levantamiento
```

Al pedirle que transcriba o resuma, tu agente te dice de entrada lo que va a
hacer: transcribir, identificar quién habla si es una conversación, corregir
términos, resumir y armar el índice de temas. Solo se detiene cuando necesita
algo de ti (contexto, permiso para descargar, confirmar correcciones y nombres).
Si pides algo puntual, hace solo eso.

## Capacidades

**Transcripción con timestamps.** Un `.txt` plano, un segmento por línea, con
header de modelo/idioma/fecha. Legible por el agente sin parsear nada y por ti sin
herramientas.

```
[large-v3-turbo | es | 26-08-20 16:56:00]
[00:00:00.000] Bueno, partamos con la agenda de hoy.
[00:00:07.910] Primero quería mostrarles el avance del tablero.
```

**Respuestas con cita y timestamp.** Todo lo comprometedor —un requerimiento,
una decisión, un plazo— queda referenciado al minuto exacto, para poder volver
al audio y verificar.

**Actas y resúmenes que se adaptan al tipo de video.** Un levantamiento con
cliente sale con requerimientos, decisiones cerradas vs. abiertas, acciones,
supuestos y riesgos. Un walkthrough sale como manual reproducible con capturas
de las pantallas clave. Se guardan como `.md` en la carpeta del video, listos
para compartir.

**Frames del video cuando el audio no alcanza.** Si la pregunta menciona una
pantalla, código, un diagrama o "lo que se veía", el agente ubica el minuto en
la transcripción y extrae ese fotograma. Si el video es un plano de sala con un
proyector al fondo, `--crop` recorta la pantalla y la amplía hasta que el texto
se lea.

**Corrección de términos mal transcritos.** Whisper inventa nombres propios y
siglas: en una charla técnica de 34 minutos, "Claude" salió 18 veces como
"cloud", "Anthropic" como "Antropics" y "skills" como "esquíes".
`revisar_terminos.py` los pone en una tabla de unas decenas de filas en vez de
hacerte releer todo. El `.txt` original nunca se toca: la versión corregida se
escribe aparte.

**Quién dijo qué.** En reuniones, `diarizar.py` usa
[Nemotron-3-Diarization](https://huggingface.co/nvidia/Nemotron-3-Diarization)
para detectar quién habla y cuándo (hasta 8 personas), y lo cruza palabra a
palabra con la transcripción:

```
[00:35:01.210] speaker_3: perfecto muchas gracias Robert, me queda todo claro
[00:35:09.670] speaker_4: yo también, ¿te quedó claro, Jhon?
```

Los `speaker_N` son anónimos. El agente propone a quién corresponde cada uno
con evidencia (menciones en el texto, el recuadro que Teams/Meet/Zoom destaca en
el frame) y tú confirmas antes de que aparezca un nombre real.

**Visor: el video con su transcripción al lado.** `visor.py` abre en una
ventana propia (el modo app de Edge, Chrome o Brave; `--navegador` para una
pestaña) un reproductor con la transcripción sincronizada: resalta la palabra
que se está diciendo, colorea por hablante, muestra en una franja bajo el video
quién habla a lo largo de la reunión y dónde caen los resultados de una
búsqueda. Clic en cualquier palabra salta a ese momento. Si ya hay resumen o
índice de temas, aparecen en pestañas al lado de la transcripción y cada
timestamp que contienen es un enlace a ese momento del video. Los capítulos
del índice también parten la barra de tiempo, y al pasar el mouse se ve el
título del capítulo con una miniatura del video, como en YouTube. Con `C` la
transcripción aparece como subtítulos, también en pantalla completa. Con `N`
anotas algo en el momento actual del video: queda en `<video>_notas.md` y en una
pestaña Notas, y el agente las lee cuando vuelves a trabajar sobre ese video.
`Ctrl+F` busca en lo que se dijo, `1`–`4` cambian de pestaña y `↑`/`↓` desplazan
el texto; bajo el video están todos los atajos, agrupados. El panel
de texto tiene su propia pantalla completa para leer el resumen con renglones
largos, con una barra flotante para seguir controlando el video. Un botón de
recargar trae el resumen, índice o hablantes que se hayan escrito con el visor
abierto, sin perder el punto del video. El agente lo ofrece al final, cuando ya
está todo escrito; si todavía no hay índice, antes de abrirlo te propone armarlo,
para que la barra llegue partida en capítulos. El servidor se apaga solo al cerrar la ventana: no quedan
procesos corriendo por detrás. Todo local, sin instalar nada más: la interfaz
viaja compilada dentro de la skill.

**Abrir el visor sin el agente.** Cada carpeta `<video>_analisis/` recibe un
lanzador: `abrir_visor.cmd` en Windows, `abrir_visor.command` en macOS y
`abrir_visor.sh` en Linux. En Windows y macOS basta con doble clic; en Linux
depende del explorador de archivos (en GNOME, clic derecho y "Ejecutar como
programa"). Solo está probado en Windows. Se crea al transcribir o al abrir el
visor sobre el video. Para una transcripción antigua, copia el lanzador de otra
carpeta `_analisis/` (sirve sin cambios), o la plantilla desde `scripts/` de la
skill, ajustando la línea `SKILL` si no la instalaste en tu carpeta de usuario.
El video debe seguir junto a su carpeta.

![Pestaña Resumen del visor: el acta con sus timestamps como enlaces al video](docs/visor_resumen.png)

**Re-transcribir solo un tramo dudoso.** Cuando una frase queda incomprensible,
se vuelve a pasar ese pedazo por un modelo mejor con un glosario apuntado.
Cortar 20 segundos de un archivo de 30 GB toma menos de un segundo.

**Batch.** Una carpeta entera en una corrida, secuencial y tolerante a errores:
si un archivo falla, se registra y sigue con el resto.

**Audio suelto también.** `.mp3`, `.m4a`, `.wav` de grabaciones sin video pasan
por el mismo pipeline.

## Qué genera

Todo lo de un video queda agrupado en su propia carpeta, junto al archivo
original:

```
reunion.mp4
reunion_analisis/
├── reunion_transcripcion_yymmdd_hhmmss.txt
├── reunion_transcripcion_yymmdd_hhmmss_corregido.txt
├── reunion_transcripcion_yymmdd_hhmmss_palabras.jsonl     # tiempos por palabra
├── reunion_transcripcion_yymmdd_hhmmss_hablantes.txt      # con speaker_N
├── reunion_transcripcion_yymmdd_hhmmss_hablantes_corregido.txt  # con nombres
├── reunion_diarizacion.json                 # caché de la diarización
├── reunion_resumen_yymmdd_hhmmss.md
├── reunion_indice_yymmdd_hhmmss.md
├── reunion_audio.m4a                        # caché de audio, se reutiliza
├── abrir_visor.cmd                          # doble clic: abre el visor
└── frames/
    └── frame_HH-MM-SS.mmm.png
```

El timestamp en el nombre evita que una corrida nueva pise a la anterior, así
que puedes re-transcribir con otro modelo sin perder lo anterior. Nada de
carpetas de caché ocultas: encuentras, lees y compartes los resultados sin saber
cómo funciona la skill por dentro.

## Lo que más mejora la calidad

Un `contexto_video.md` junto al video con los nombres propios, siglas y términos
del proyecto. Sin él, "BigQuery" termina como "big carry".

No hace falta que lo escribas de antemano: si no existe, tu agente te pregunta
de qué es el video antes de transcribir y te ofrece guardar la respuesta
después.
Plantilla en [`references/formato_contexto.md`](.claude/skills/analizar-video/references/formato_contexto.md).

## Limitaciones

- **Quién habla: máximo 8 personas, y los nombres los confirmas tú.** La
  diarización no conoce a nadie: entrega `speaker_0`, `speaker_1`… y el nombre
  real se asigna solo con tu confirmación. Los turnos muy cortos (un "sí", un
  "gracias") son los menos confiables. Sin diarización, las actas citan con
  timestamp pero no atribuyen frases: un acta con nombres equivocados es peor
  que una sin nombres.
- **No descarga desde URLs** (Drive, Meet, YouTube): el archivo tiene que estar
  en disco.
- **Idioma forzado a español por defecto.** La autodetección de Whisper decide
  con los primeros 30 segundos y falla seguido en videos que arrancan con
  saludos o jerga en inglés. `--language en` para cambiarlo.
- **La calidad depende del audio.** Grabaciones de sala con eco o micrófono
  lejano dan transcripciones con tramos incomprensibles, por más glosario que
  haya.

## Entorno

### Verifica que esté todo

```bash
uv run ~/.claude/skills/analizar-video/scripts/check_env.py
```

(Si la instalaste en un proyecto, desde ese proyecto:
`uv run .claude/skills/analizar-video/scripts/check_env.py`.)

Te dice si falta `ffmpeg`, si hay GPU NVIDIA
utilizable, qué modelos tienes descargados y qué nivel conviene según la VRAM
libre.

### Requisitos

- **Python 3.9+** (3.11+ para `diarizar.py`). Si no lo tienes, `uv python
  install` lo deja en tu carpeta de usuario.
- **[uv](https://docs.astral.sh/uv/)** (recomendado): los scripts declaran sus
  dependencias inline (PEP 723), así que `uv run script.py` las resuelve solo,
  sin instalar nada global. Si prefieres tu propio entorno, instala las
  dependencias del `pyproject.toml` de la skill y usa `python script.py`.
- **ffmpeg** en el PATH (trae `ffprobe`): para frames, recortes de tramo y caché
  de audio, y en el visor para las miniaturas de la barra, la duración de los
  capítulos y convertir `.mkv`/`.avi` a algo que el navegador reproduzca. La
  transcripción funciona sin él, y el visor abre igual, pero sin esas partes.
- **GPU NVIDIA**: opcional. Sin GPU funciona todo igual, en CPU y más lento
  (`check_env.py` sugiere `small` con int8). Ver "GPU: cuBLAS y cuDNN" abajo.
- **Diarización**: opcional.
  - La primera corrida descarga ~3 GB: PyTorch con CUDA, `transformers` y el
    modelo de ~400 MB.
  - PyTorch viene con CUDA 13.0: para usar la GPU pide un driver NVIDIA 580 o
    más nuevo. Con uno anterior diariza igual, en CPU.
  - En una RTX 4060 Laptop diariza 35 minutos en 6 segundos con ~650 MiB de
    VRAM; en CPU no está probado.
- **Navegador** para el visor: cualquiera sirve. Para que abra en una ventana
  propia, sin pestañas, uno basado en Chromium (Edge, Chrome o Brave; en
  Windows, Edge ya viene instalado). Sin ninguno, abre una pestaña normal.

**Cómo instalarlos**, según el sistema:

| | Windows (PowerShell) | macOS | Linux (Debian/Ubuntu) |
|---|---|---|---|
| uv | `powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 \| iex"` | `curl -LsSf https://astral.sh/uv/install.sh \| sh` | `curl -LsSf https://astral.sh/uv/install.sh \| sh` |
| ffmpeg | `winget install --id Gyan.FFmpeg -e` | `brew install ffmpeg` | `sudo apt install ffmpeg` |

El instalador de uv no pide permisos de administrador. `winget` a veces sí:
si no los tienes, mira la alternativa más abajo.

**No hace falta:**
- **Node.js**: el visor viaja ya compilado dentro de la skill. Solo se usa para
  modificar su interfaz (`visor-ui/`).
- **Permisos de administrador**: uv, Python y ffmpeg se pueden instalar en tu
  carpeta de usuario. Para ffmpeg, el zip ya compilado descomprimido en una
  carpeta propia y agregada al PATH de usuario.
- **git**: nada de la skill lo usa.
- **Cuentas o servicios externos**: todo corre en local.

`check_env.py` revisa todo esto y dice qué falta.

### Modelo de transcripción

Lo último que falta es el modelo de Whisper. `transcribe.py` nunca lo descarga
por su cuenta (ver "Modelos de Whisper" abajo), así que hay que bajarlo una vez.
`large-v3-turbo` (~1,5 GB) es el equilibrio recomendado; en un equipo sin GPU,
`small` (~460 MB) es bastante más rápido. Igual en Windows, macOS y Linux:

```bash
uv run --with faster-whisper python -c "from faster_whisper import download_model; download_model('large-v3-turbo')"
```

Queda en la caché de Hugging Face (`~/.cache/huggingface/hub`) y lo reutilizan
todas las corridas. Otra forma: la primera transcripción con `--download`
autoriza bajarlo en el momento. Vuelve a correr `check_env.py` para confirmar
que aparece entre los modelos descargados.

## Detalles técnicos

<details>
<summary><b>GPU: cuBLAS y cuDNN</b></summary>

Tener el driver NVIDIA no alcanza. CTranslate2 (el motor de faster-whisper)
carga `cuBLAS` y `cuDNN` recién al transcribir, así que si faltan, el error
aparece a mitad de corrida (`cublas64_12.dll is not found`). `transcribe.py`
detecta ese fallo y **continúa en CPU con un aviso**, no se cae. Para usar la
GPU de verdad:

```bash
# con uv, por corrida
uv run --with nvidia-cublas-cu12 --with "nvidia-cudnn-cu12>=9,<10" \
  .claude/skills/analizar-video/scripts/transcribe.py reunion.mp4 --words

# o en tu propio entorno de Python
pip install nvidia-cublas-cu12 "nvidia-cudnn-cu12>=9,<10"
```

En Windows esas wheels dejan los DLL en `site-packages/nvidia/*/bin`, que el
loader no mira; `transcribe.py` registra ese directorio antes de importar
faster-whisper. Si `check_env.py` reporta CUDA 11 en el driver, hay que fijar
además `ctranslate2==3.24.0` (ver comentario en el `pyproject.toml` de la skill).

</details>

<details>
<summary><b>Modelos de Whisper: nada se descarga sin permiso</b></summary>

Los pesos van de 75 MB (`tiny`) a ~3 GB (`large-v3`), se guardan en la caché de
Hugging Face (`~/.cache/huggingface/hub`) y **no se limpian solos**. Por eso
`transcribe.py` no descarga nada por su cuenta: si el modelo que pediste no está
bajado, avisa cuánto pesa y qué modelos ya tienes, y hay que confirmar con
`--download`. `check_env.py` muestra el inventario y el total ocupado.

| Nivel | Modelo | Cuándo |
|---|---|---|
| Liviano | `small` | Sin GPU, o prioriza velocidad |
| Balanceado | `large-v3-turbo` | Buen equilibrio; viable en CPU y GPU |
| Máxima precisión | `large-v3` | GPU con ≥6 GB de VRAM libre |

</details>

<details>
<summary><b>Videos pesados y en 4K</b></summary>

El **peso del archivo casi no afecta a la transcripción**: faster-whisper solo
decodifica la pista de audio, así que lo que manda es la duración, no los GB.
Medido sobre un `.mov` ProRes de 31,9 GB en SSD NVMe, extraer el audio toma 11
segundos. Ese audio queda cacheado en `<video>_analisis/` (~16 MB por hora),
así que re-transcribir con otro modelo no vuelve a pagar la lectura del disco.

Para los **frames** sí importa la resolución. Ubicar el fotograma es igual de
rápido en un archivo de 30 GB que en uno de 500 MB (ffmpeg hace seek por
keyframe), pero un PNG 4K de una pantalla con texto pesa 3-8 MB y puede pasarse
del límite de lectura de imágenes. `extract_frame.py` escala a 1920 px de ancho
por defecto; `--max-width 0` da la original, `--max-width 1280` achica más, y
nunca agranda un video que ya sea más chico.

Si el video es un **plano de sala** (proyector o TV dentro del encuadre), bajar
la resolución empeora las cosas: hay que recortar.

```bash
uv run .claude/skills/analizar-video/scripts/extract_frame.py charla.mov \
  --at 00:22:30 --crop 875:175:800:450
```

</details>

<details>
<summary><b>Uso directo de los scripts</b></summary>

Todo funciona sin agente. Con el [Entorno](#entorno) listo (uv, ffmpeg y el
modelo), esto lleva un video hasta el visor. Desde la carpeta del video, con la
skill instalada en `~/.claude/skills/analizar-video`:

```bash
# 1. Transcribir. --words guarda los tiempos por palabra: el visor los usa
#    para resaltar la palabra que suena, y diarizar.py para saber quién habla.
uv run ~/.claude/skills/analizar-video/scripts/transcribe.py reunion.mp4 --model large-v3-turbo --words

# 2. (Opcional) Quién habla. Deja un _hablantes.txt con speaker_0, speaker_1…
uv run ~/.claude/skills/analizar-video/scripts/diarizar.py reunion.mp4 --palabras reunion_analisis/reunion_transcripcion_<fecha>_palabras.jsonl

# 3. Abrir el visor
uv run ~/.claude/skills/analizar-video/scripts/visor.py reunion.mp4
```

En PowerShell, cambia `~` por `$HOME`, y en el paso 2 escribe el nombre real
del `_palabras.jsonl` (PowerShell no expande el `*`).

Para ponerles nombre a los hablantes, copia el `_hablantes.txt` como
`_hablantes_corregido.txt` y reemplaza cada `speaker_N` por el nombre: el visor
prefiere esa versión.

**Resumen e índice sin agente.** Los redacta el agente, pero el visor solo lee
archivos `.md` en `reunion_analisis/`, así que puedes escribirlos tú o pegar el
de otra herramienta. Basta con el nombre:

- `reunion_resumen_<yymmdd_hhmmss>.md` aparece en la pestaña Resumen.
- `reunion_indice_<yymmdd_hhmmss>.md` aparece en la pestaña Índice, y cada línea
  con un timestamp además parte la barra de tiempo en un capítulo
  (`- [00:05:30] Tablero de operaciones`).

En ambos, cada `[HH:MM:SS]` se vuelve un enlace a ese momento del video. Si hay
varios, el visor muestra el de fecha más reciente. Con el visor abierto, el
botón de recargar los trae sin perder el punto del video.

Opciones del visor: `--navegador` abre una pestaña en vez de una ventana
propia, `--no-open` solo imprime la URL, `--port` cambia el puerto (4810 por
defecto) y `--mantener` evita que se apague al cerrar la ventana.

Resto de los scripts:

```bash
SKILL=.claude/skills/analizar-video

uv run $SKILL/scripts/check_env.py --json
uv run $SKILL/scripts/transcribe.py reunion.mp4 --model large-v3-turbo --words
uv run $SKILL/scripts/transcribe.py ./sesiones/ --words    # batch secuencial
uv run $SKILL/scripts/extract_frame.py reunion.mp4 --at 00:12:34

# Quién habla (usa el _palabras.jsonl que deja --words)
uv run $SKILL/scripts/diarizar.py reunion.mp4   --palabras reunion_analisis/reunion_transcripcion_*_palabras.jsonl

# Candidatos a término mal transcrito
uv run $SKILL/scripts/revisar_terminos.py reunion_transcripcion_*.txt

# Re-transcribir un tramo dudoso (a stdout, no guarda archivo)
uv run $SKILL/scripts/transcribe.py reunion.mp4 --from 00:19:00 --to 00:19:25
```

`--help` en cada script para las opciones completas.

</details>

## Estructura

```
analizar-video/                        # el repo
├── README.md
└── .claude/skills/analizar-video/     # la skill instalable
    ├── SKILL.md                       # entry point
    ├── resumir_video.md               # estructuras de resumen por tipo de video
    ├── scripts/
    │   ├── transcribe.py
    │   ├── extract_frame.py
    │   ├── check_env.py
    │   ├── revisar_terminos.py
    │   ├── diarizar.py                # quién habla (Nemotron)
    │   ├── visor.py                   # servidor local del visor, solo stdlib
    │   ├── abrir_visor.cmd / .sh      # plantillas del lanzador de doble clic
    │   ├── _comun.py                  # piezas compartidas, solo stdlib
    │   └── pyproject.toml
    ├── visor/                         # UI del visor ya compilada (no editar a mano)
    └── references/
        └── formato_contexto.md
visor-ui/                              # fuente de la UI (React + Vite), fuera de la skill
docs/                                  # capturas del README y la demo que las genera
```

## Créditos

Transcripción vía [faster-whisper](https://github.com/SYSTRAN/faster-whisper)
(SYSTRAN, MIT) sobre CTranslate2.
Diarización vía [Nemotron-3-Diarization](https://huggingface.co/nvidia/Nemotron-3-Diarization)
(NVIDIA, OpenMDW-1.1) sobre 🤗 Transformers.
