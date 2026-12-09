---
name: analizar-video
description: Transcribe videos y audios locales (reuniones, levantamientos con cliente, walkthroughs de procesos) con timestamps usando faster-whisper, y responde preguntas, arma resúmenes o actas sobre su contenido. En reuniones identifica quién habla (diarización con Nemotron) y les pone nombre. Extrae frames puntuales del video cuando la pregunta toca algo visual (pantalla compartida, código, diagramas). Usar cuando el usuario entregue un archivo de video o audio local, o pida transcribir, resumir, buscar algo dicho en una grabación, o ver qué se mostraba en pantalla.
---

# analizar-video

Transcribe una sola vez en local y responde todas las preguntas siguientes
contra el texto. Los frames son apoyo: se extraen cuando el transcript no
alcanza, y como sondeo ralo antes de resumir o explicar un video. Los artefactos quedan **junto al video**, no en una caché oculta.

## Ruta canónica

Quien entrega una grabación para transcribir o resumir casi siempre quiere el
recorrido completo. **Anúncialo al inicio y ejecútalo de corrido**, sin
preguntar si quiere el paso siguiente. Detente solo cuando necesites algo que
únicamente el usuario sabe o puede autorizar.

| # | Paso | Cómo |
|---|---|---|
| 0 | **Verificar entorno** (`check_env.py`) | Primera corrida, o si algo falla. Si ya está listo, no molestar |
| 1 | **Mensaje inicial** | Dice lo que vas a hacer y junta las preguntas (ver abajo) |
| 2 | **Transcribir** (`transcribe.py`) | Siempre, salvo que ya exista transcripción reutilizable |
| 2b | **Diarizar** (`diarizar.py`) | Si conversan varias personas. Requiere haber transcrito con `--words` |
| 3 | **Corregir términos y nombrar hablantes** | Corre `revisar_terminos.py` y revisa la tabla. **Detente** a confirmar correcciones y nombres de `speaker_N`, todo en una sola pausa. Sin nada que confirmar, sigue |
| 4 | **Resumir** | Incluye el **sondeo visual** (ver abajo). Queda un `.md` en `<video>_analisis/` |
| 5 | **Índice de temas** | Junto con el resumen, también en grabaciones cortas |
| 6 | **Frames de apoyo** | Si la pregunta toca contenido visual, o si un walkthrough gana con capturas |
| 7 | **Visor** (`visor.py`) | **Al cerrar**, ofrécelo una vez como último paso. También si pide ver o revisar la grabación |

**Mensaje inicial.** Antes de escribirlo, revisa qué hay: transcripción y otros
archivos en `<video>_analisis/`, y `contexto_video.md` (ver "Antes de
transcribir"). Anuncia solo lo que falte. Un solo mensaje, con lo que aplique:

> Voy a transcribir la grabación, corregir nombres y términos, y dejar un
> resumen con índice de temas. Si conversan varias personas, también identifico
> quién habla. Solo me detendré para confirmar contigo las correcciones.
>
> Antes de empezar: ¿de qué es el video? ¿Qué nombres propios, siglas o jerga
> van a aparecer? ¿Habla más de una persona? Si es así, ¿quiénes participan?

Agrega las descargas que necesiten permiso (modelo de Whisper, diarización) y el
tiempo estimado si el video es largo. No preguntes lo que ya sepas por el pedido
o por `contexto_video.md`; si no queda nada que preguntar ni autorizar, anuncia
lo que harás y empieza.

**Pedidos acotados.** Si el usuario pide algo puntual ("solo transcribe", "¿qué
se dijo sobre los plazos?"), haz eso y lo que haga falta para lograrlo, no el
recorrido completo. En los mensajes finales, no repitas una oferta que ya
declinó en la sesión.

## Antes de transcribir

1. **¿Ya hay transcripción?** Busca `<video>_analisis/*_transcripcion_*.txt`.
   Si existe, lee el header (`[modelo | idioma | fecha]`) del más reciente y
   reutilízalo. De una misma corrida, prefiere en este orden:
   `_hablantes_corregido.txt` > `_hablantes.txt` > `_corregido.txt` > el `.txt`
   crudo. Solo re-transcribe si el usuario lo pide o quiere otro nivel de
   modelo.
2. **¿Hay `contexto_video.md` o `glosario.md` junto al video?** Si sí, léelo
   completo y **condénsalo tú a ~200 tokens** (nombres propios, siglas, términos
   de dominio; nada de prosa descriptiva) para pasarlo como `--initial-prompt`.
   El límite de Whisper son ~224 tokens.

   **Si no existe, pregúntale al usuario antes de transcribir**, en el mensaje
   inicial. No hace falta que tenga el archivo: siempre sabe algo del video
   (tema, personas, empresas, productos, siglas, herramientas), y con eso
   alcanza para armar el `--initial-prompt`.

   No inventes el `--initial-prompt` a ciegas desde el nombre del archivo: un
   glosario incompleto deja pasar errores sistemáticos que después hay que
   corregir a mano. En el mensaje final, ofrece guardar lo respondido como
   `contexto_video.md` junto al video, con `references/formato_contexto.md` como
   base — el archivo es el subproducto, no el requisito.
3. **Transcribe siempre con `--words`**, sea o no una reunión. El `.txt` por
   líneas se sigue generando (con los tiempos de línea ajustados a las
   palabras) y además queda `_palabras.jsonl`, con los tiempos por palabra: el
   visor lo usa para resaltar la palabra que suena y la diarización (paso 2b)
   lo necesita. Sin él, tener cualquiera de las dos después obliga a
   re-transcribir.
4. **Avisa el tiempo estimado** en videos largos y **lanza la corrida en
   background**: en CPU una hora de audio puede tomar 10-20 minutos. Al
   terminar, sigue con el paso siguiente sin esperar al usuario.

## Comandos

Rutas relativas a esta skill. `uv run` resuelve las dependencias solo (bloque
PEP 723 en cada script); si el usuario prefiere su propio entorno,
`python scripts/transcribe.py ...` funciona igual con las dependencias de
`scripts/pyproject.toml` instaladas.

```bash
# Diagnóstico: GPU, VRAM libre, CUDA, ffmpeg, dependencias, modelo sugerido,
# y si la diarización ya está descargada
uv run scripts/check_env.py --json

# Transcribir (--model/--device: usar lo que sugiere check_env.py)
uv run scripts/transcribe.py reunion.mp4 --model large-v3-turbo --words \
  --initial-prompt "Proyecto Acme. Participantes: Ana, Luis. Términos: dbt, BigQuery, ETL, SKU."

# Otros idiomas, silencios largos, carpeta completa
uv run scripts/transcribe.py demo.mp4 --words --language en --use-vad
uv run scripts/transcribe.py ./sesiones/ --words    # batch secuencial, tolera errores

# Frames: empezar por el punto exacto
uv run scripts/extract_frame.py reunion.mp4 --at 00:12:34
uv run scripts/extract_frame.py reunion.mp4 --at 00:12:34 --range 3 --fps 2   # si no alcanzó
```

**Visor** (paso 7, el cierre): video y transcripción sincronizados en una
ventana propia, con resaltado palabra a palabra (si se transcribió con `--words`),
colores por hablante y búsqueda. Si existen, el resumen y el índice más
recientes aparecen como pestañas junto a la transcripción, y cada `[HH:MM:SS]`
que contengan lleva a ese momento del video; las imágenes que referencien dentro
de `<video>_analisis/` (los frames) se muestran. Si hay índice, sus capítulos
además parten la barra de tiempo en tramos y, al pasar el mouse, se ve el título
del capítulo y una miniatura del video, como en YouTube. La tecla `C` (o el
botón CC) muestra la transcripción como subtítulos, también en pantalla
completa. El panel de texto tiene su propia pantalla completa, para leer el
resumen con renglones largos mientras el video sigue sonando y se maneja desde
una barra flotante. `Ctrl+F` (`⌘F` en Mac) busca en la transcripción, en vez
del buscador del navegador. Las teclas `1` a `4` cambian de pestaña
(Transcripción, Resumen, Índice, Notas, en el orden en que aparezcan), `F` pone
el video en pantalla completa y `↑`/`↓` desplazan el texto.

**Notas del usuario.** Con la tecla `N` el usuario anota algo en el momento
actual del video (el video se pausa mientras escribe). Las notas se guardan en
`<video>_analisis/<video>_notas.md`, una línea `- [HH:MM:SS] texto · _fecha_`
por nota, ordenadas por el momento del video, y aparecen en la pestaña Notas.
Son del usuario: **léelas al retomar el trabajo sobre un video** (responden a
"¿qué me quedó pendiente?" o "¿qué marqué?") y úsalas como contexto al resumir,
pero no las reescribas ni las borres sin que lo pida.

Por eso conviene ofrecer el visor al final, cuando ya está todo escrito:

> ¿Quieres abrirlo en el visor? Video y transcripción sincronizados, con el
> resumen y el índice en pestañas.

**Si no hay índice, proponlo antes de abrir el visor.** Pasa con
transcripciones anteriores o cuando el usuario pidió algo acotado. Busca
`<video>_analisis/<video>_indice_*.md`. Si no hay, el visor abre sin capítulos:
la barra es una sola franja y no hay pestaña Índice. El usuario no sabe qué
trae la grabación más allá de lo que ya leyó, y justo el índice es lo que le da
el mapa para recorrerla, así que **propónlo antes de abrir**, tanto al ofrecer
el visor al cierre como cuando el usuario pide abrirlo. Una sola pregunta, con
las dos salidas:

> Antes de abrirlo: todavía no hay índice de temas. Si lo armo, la barra del
> video queda partida en capítulos (al pasar el mouse se ve el tema y una
> miniatura) y en la pestaña Índice cada tema lleva a su momento. ¿Lo armo y
> abro el visor, o lo abro así?

Si acepta, escribe el índice (formato en `resumir_video.md`) y recién entonces
lanza el visor. Si prefiere abrirlo así, ábrelo sin insistir y no vuelvas a
proponerlo en la sesión. Si el visor ya está abierto cuando armas el índice,
basta con que el usuario pulse el botón de recargar.

Lánzalo **en background** y entrégale al usuario la URL que imprime. Se abre
en una **ventana propia** (el modo app de Edge, Chrome o Brave: sin pestañas ni
barra de direcciones); si el usuario prefiere una pestaña de su navegador, usa
`--navegador`. Sin un navegador Chromium instalado, cae solo a una pestaña.
**Se cierra solo**: el servidor vive mientras haya una ventana del visor abierta y
termina unos segundos después de que el usuario cierra la última (una recarga
no lo cierra); si nadie abre la URL en 10 minutos, también termina. No hace
falta matarlo ni pedirle al usuario que lo haga. Si el usuario quiere volver a
verlo después, se lanza de nuevo. Si escribes un resumen o índice nuevo con el
visor abierto, basta con que el usuario pulse el botón de recargar de la
cabecera: trae los datos nuevos sin perder el punto del video.

```bash
uv run scripts/visor.py reunion.mp4              # ventana propia
uv run scripts/visor.py reunion.mp4 --navegador  # pestaña del navegador
uv run scripts/visor.py reunion.mp4 --no-open    # solo imprime la URL
```

**Abrirlo sin el agente.** `transcribe.py` y `visor.py` dejan en
`<video>_analisis/` un lanzador (`abrir_visor.cmd` en Windows,
`abrir_visor.command` en macOS, `abrir_visor.sh` en Linux) que abre ese video.
Menciónalo en el mensaje final. Si falta o la skill cambió de lugar, vuelve a
abrir el visor sobre el video y se reescribe. Las plantillas están en
`scripts/`.

Solo usa la librería estándar y la UI ya compilada en `visor/`. Si el formato no
se reproduce en el navegador (`.mkv`, `.avi`...), lo remuxea una vez a
`<video>_analisis/<video>_visor.mp4`.

**Revisar términos después de transcribir** (paso 3):

```bash
uv run scripts/revisar_terminos.py video_transcripcion_*.txt \
  --contexto contexto_video.md
```

Imprime dos tablas. La primera —nombres propios y siglas— es la que importa: son
algunas decenas de filas y ahí caen los errores que más pesan. La segunda
—palabras poco frecuentes— es ruidosa, para una segunda pasada.

**Resolver una frase dudosa** sin re-transcribir todo: corta ese tramo y lo
vuelve a pasar por el modelo, con un `--initial-prompt` apuntado al término en
duda. Imprime a stdout y no guarda archivo.

```bash
uv run scripts/transcribe.py charla.mov --from 00:19:00 --to 00:19:25 \
  --model large-v3-turbo --initial-prompt "progressive disclosure, skills, Anthropic"
```

Cortar 20 segundos de un archivo de 30 GB toma menos de un segundo, porque
ffmpeg hace seek por keyframe. Úsalo antes de adivinar qué dice una frase.

Opciones completas: `--help` en cada script.

**Si hay GPU pero `check_env.py` dice que faltan cuBLAS/cuDNN**, la corrida cae
sola a CPU (más lenta, no falla). Para usar la GPU de verdad, agrégalas al
comando:

```bash
uv run --with nvidia-cublas-cu12 --with "nvidia-cudnn-cu12>=9,<10" \
  scripts/transcribe.py reunion.mp4 --model large-v3-turbo --words
```

Si el modelo entra en bucle repitiendo la misma frase (audio con música o
tramos largos sin voz), reintenta con `--no-condition`.

## Diarización: quién habla (paso 2b)

`nvidia/Nemotron-3-Diarization` (~100M parámetros, hasta **8 hablantes**)
detecta quién habla y cuándo; no transcribe. Se cruza con la transcripción de
Whisper palabra a palabra, así que la transcripción tiene que haberse hecho con
`--words` (genera `<transcripcion>_palabras.jsonl`).

```bash
uv run scripts/transcribe.py reunion.mp4 --model large-v3-turbo --words ...
uv run scripts/diarizar.py reunion.mp4 \
  --palabras "reunion_analisis/reunion_transcripcion_yymmdd_hhmmss_palabras.jsonl"
```

Genera `<video>_diarizacion.json` (los tramos, se reutiliza) y
`<transcripcion>_hablantes.txt`, con líneas `[HH:MM:SS.mmm] speaker_N: texto`.
`speaker_N` es anónimo y se numera por orden de aparición. Al final imprime
cuánto habló cada uno y sus líneas más largas con timestamp: con eso se les pone
nombre en el paso 3.

**Primera corrida: pide permiso antes**, en el mensaje inicial. Descarga ~3 GB (torch con CUDA,
transformers y el modelo) a la caché de uv y de Hugging Face. `check_env.py`
dice si ya está todo (`diarizacion.listo`) y cuánto falta bajar. Torch viene
con CUDA 13.0, que pide un driver NVIDIA 580 o más nuevo: con uno anterior
(`diarizacion.driver_ok` en false) diariza en CPU, más lento.

Referencia (35 min de reunión, RTX 4060 Laptop): 6 s y ~650 MiB de VRAM en el
modo por defecto (`offline`, ventana de 30,4 s). Si no hay memoria, cae solo a
`low_latency`. Más de 8 personas hablando: el modelo no lo soporta, avisa
antes.

### Nombrar hablantes (dentro del paso 3)

Los nombres reales se resuelven junto con la corrección de términos y quedan
solo en `_hablantes_corregido.txt`; `_hablantes.txt` no se toca.

1. **Usa la lista de participantes** de `contexto_video.md` o de la respuesta al
   mensaje inicial. Si no la hay, propón nombres solo desde la evidencia.
2. **Junta evidencia por hablante**: a partir de las líneas que imprime
   `diarizar.py`, busca en la transcripción saludos o menciones ("gracias,
   Robert") y, en Meet/Zoom/Teams, **extrae un frame** en una línea larga de
   cada `speaker_N` para leer el nombre que la plataforma destaca. Ojo: el
   destacado llega con ~1 s de retraso y en turnos cortos puede seguir en quien
   habló antes. Saca el frame a mitad del turno, no al inicio, y no deduzcas
   un nombre de que *nadie* esté destacado.
3. **Muestra la tabla de mapeo** (`speaker_N` → nombre, evidencia con
   timestamp o ruta del frame) y **espera confirmación**. Lo que no se pueda
   respaldar queda como `speaker_N`.
4. Con la confirmación, genera `_hablantes_corregido.txt` con nombres y
   términos corregidos.

## Transcript vs. frame

Responde **siempre primero contra el transcript**. Recurre a `extract_frame.py`
cuando la pregunta apunte a algo que el audio no captura: pantalla, código,
gráfico, diagrama, planilla, UI, "se veía", "mostraban", "qué decía ahí".

- Ubica el timestamp en el transcript y pide **un frame exacto**. Amplía a
  `--range`/`--fps` solo si ese frame no alcanzó.
- Densidad según contenido: pocos frames para código o un diagrama estático,
  más para una demo en movimiento o una secuencia de navegación.
- Los frames salen escalados a 1920 px de ancho como máximo. Si el script avisa
  que el archivo pesa demasiado, baja a `--max-width 1280`.
- **Si el video es un plano de sala** (proyector o TV dentro del encuadre, no una
  captura de pantalla), el texto va a salir ilegible y bajar la resolución no
  ayuda: hay que **recortar**. Patrón: extrae el frame completo, mira dónde está
  la pantalla, y vuelve a extraer con `--crop x:y:ancho:alto`. El script imprime
  la resolución de origen para que puedas calcular las coordenadas.

```bash
uv run scripts/extract_frame.py charla.mov --at 00:22:30
# -> "Resolucion de origen: 1920x1080", pantalla visible en el tercio derecho
uv run scripts/extract_frame.py charla.mov --at 00:22:30 --crop 875:175:800:450
```
- Al responder, **describe en prosa lo que ves y cita siempre la ruta del
  archivo** para que el usuario pueda abrirlo y verificar.
- Si el archivo es solo audio, el script avisa que no hay pista de video: dilo
  claramente en vez de insistir.

### Sondeo visual antes de resumir o explicar

Lo anterior aplica a preguntas puntuales. Cuando la tarea es **analizar** el
video —resumir, armar un acta, explicar un proceso—, conviene mirar unos pocos
frames *antes* de escribir, aunque nadie haya preguntado nada visual. El
transcript no dice si alguien estuvo veinte minutos compartiendo pantalla, y un
resumen escrito a ciegas de eso describe la conversación y se pierde la mitad
del contenido.

- **Cuándo**: una sola vez, después de transcribir y antes de redactar. Es parte
  del trabajo de resumir, no un paso que se ofrece: hazlo sin preguntar, igual
  que leer el transcript.
- **Cuánto**: un muestreo ralo, del orden de 3 a 6 frames repartidos a lo largo
  del video, apuntando a los tramos que el transcript marca como importantes
  (una demo, un "miren esto", un cambio de tema). No es un barrido.
- **Para qué**: decidir si hay una capa visual que el resumen deba considerar.
  Si los frames muestran solo caras o cámaras apagadas, dilo y sigue con el
  resumen en modo texto, sin extraer más.
- **Si la hay**: trata lo visto como contexto del resumen —qué herramienta se
  estaba usando, qué documento se revisaba— y extrae frames adicionales en los
  puntos concretos que valga la pena mostrar, con las reglas de arriba.
- Sáltalo sin comentarios si el input es solo audio.

No hay regla fija sobre cómo leer el transcript (completo vs. buscar y leer el
tramo): decide según la pregunta, el largo del archivo y el contexto disponible.

## Reglas duras

- **No atribuyas declaraciones a personas** salvo que exista un
  `_hablantes_corregido.txt` con nombres que el usuario confirmó (paso 3). Un
  `speaker_N` sin confirmar no es un nombre: cítalo como `speaker_N`. Sin
  diarización no se sabe quién habla: cita con timestamp, "en [00:12:30] se
  plantea que…". Un acta sin nombres es mejor que un acta con nombres
  equivocados.

  **Excepción — Meet, Zoom, Teams:** suelen destacar en pantalla a quien está
  hablando (nombre al pie, recuadro resaltado). Ahí sí puedes atribuir, extrayendo
  el frame de ese momento y **citando su ruta** como respaldo. Útil cuando las citas 
  cargan un compromiso o una decisión.
- **Formato fijo de timestamp: `[HH:MM:SS]`**, dos dígitos por campo, con las
  horas siempre presentes aunque sean `00` (`[00:04:42]`, nunca `[4:42]` ni
  `(00:04:42)`). Los rangos se escriben como dos marcas unidas por guion:
  `[00:04:42]-[00:05:10]`. Es un formato parseable: se apunta a que un
  reproductor pueda convertir cada marca en un salto al segundo exacto, así que
  no lo varíes por estética.
- **El `.txt` crudo nunca se modifica.** Las correcciones van a
  `<video>_transcripcion_yymmdd_hhmmss_corregido.txt` (o `_hablantes_corregido`),
  y solo las que el usuario confirmó.
- **Nada destructivo sin confirmación**: no instalar dependencias, no borrar
  frames, no sobreescribir corridas previas.
- **No descargues modelos sin permiso.** Los pesos van de 75 MB a 3 GB, se
  acumulan en la caché de Hugging Face y nadie los limpia. Si `transcribe.py`
  avisa que el modelo no está descargado, **pregúntale al usuario** antes de
  volver a correr con `--download`; `check_env.py` muestra qué hay bajado y
  cuánto ocupa. Prefiere un modelo ya descargado cuando sirva.

## Artefactos

Todo lo que se genera para un video queda en **`<video>_analisis/`**, junto al
video:

```
reunion.mp4
reunion_analisis/
├── reunion_transcripcion_yymmdd_hhmmss.txt
├── reunion_transcripcion_yymmdd_hhmmss_corregido.txt
├── reunion_transcripcion_yymmdd_hhmmss_palabras.jsonl     # con --words
├── reunion_transcripcion_yymmdd_hhmmss_hablantes.txt      # diarizar.py
├── reunion_transcripcion_yymmdd_hhmmss_hablantes_corregido.txt
├── reunion_diarizacion.json                 # caché de diarizar.py
├── reunion_resumen_yymmdd_hhmmss.md
├── reunion_indice_yymmdd_hhmmss.md
├── reunion_audio.m4a                        # caché, se reutiliza
├── reunion_visor.mp4                        # solo si el formato no se reproducía en el navegador
├── reunion_miniaturas.jpg / .vtt           # vista previa de la barra del visor (caché)
├── reunion_notas.md                         # notas del usuario desde el visor (tecla N)
├── abrir_visor.cmd                          # doble clic: abre el visor (.command / .sh)
└── frames/
    └── frame_HH-MM-SS.mmm.png
```

El timestamp en el nombre evita que una corrida pise a la anterior. Los scripts
crean la carpeta solos; los resúmenes que escribas tú van ahí también.

Formato del transcript: header `[modelo | idioma | yy-mm-dd hh:mm:ss]` y después
un segmento por línea, `[HH:MM:SS.mmm] texto`. En `_hablantes*.txt`:
`[HH:MM:SS.mmm] speaker_N: texto` (o el nombre, en el corregido).

## Referencias

- `resumir_video.md` — estructuras de resumen por tipo de video y formato del
  índice. **Léelo antes de resumir, armar un acta o un índice** (pasos 4 y 5).
- `references/formato_contexto.md` — plantilla del archivo de contexto/glosario.
