# Resumir un video

Referencia para cuando la tarea es **resumir** o **armar un acta**. El resultado
se guarda en `<video>_analisis/<video>_resumen_yymmdd_hhmmss.md`, y se le avisa
al usuario dónde quedó.

## Principio

Las estructuras de abajo son **guías, no plantillas rígidas**. Adapta el foco y
el nivel de detalle a lo que el usuario diga del video y a lo que indique el
`contexto_video.md`. Si el usuario avisa que es un paso a paso, el resumen debe
parecerse a un manual; si es una discusión de alcance, a un acta de decisiones.
Si el tipo no queda claro, decídelo por el transcript, sin detener el recorrido,
y di en el mensaje final qué enfoque usaste.

## Transversal a todos los tipos

- **Cita con timestamp** todo lo que sea comprometedor (un requerimiento, una
  decisión, un plazo), para poder volver al audio y verificar.
- **Siempre en formato `[HH:MM:SS]`**, dos dígitos por campo y con las horas
  aunque sean `00` (`[00:04:42]`, nunca `[4:42]` ni `(00:04:42)`). Rangos:
  `[00:04:42]-[00:05:10]`. Varias marcas para un mismo punto van separadas por
  coma, cada una con sus propios corchetes. El formato es parseable a propósito
  —la idea es poder clickear la marca y saltar al segundo en un reproductor—,
  así que no lo abrevies ni lo adornes.
- **No atribuyas a personas** salvo que exista un `_hablantes_corregido.txt`
  con nombres confirmados por el usuario; ahí sí: "en [00:12:30] Ana plantea
  que…". Sin eso: "en [00:12:30] se plantea que…", nunca "Juan dijo que…".
  Ver `SKILL.md`.
- **Marca lo inferido.** Si un responsable o un plazo no está dicho de forma
  explícita, escríbelo como supuesto, no como hecho.
- **Glosario emergente**: si aparecen siglas o términos que no estaban en el
  `contexto_video.md`, lístalos al final para ir enriqueciendo el glosario del
  proyecto.
- **Corrige antes de resumir** (paso 3 de la ruta canónica): el resumen se
  escribe sobre la versión con los términos y nombres ya confirmados.
- **Mira algunos frames antes de escribir**, sin preguntar: es parte de resumir,
  no un extra opcional. Un sondeo ralo de 3 a 6 capturas
  repartidas por el video basta para saber si hubo pantalla compartida, una demo
  o un documento en revisión —cosas que el transcript no registra y que cambian
  de qué trata realmente el video—. Trata lo que veas como contexto del resumen.
  Ver "Sondeo visual antes de resumir o explicar" en `SKILL.md`.

## Levantamiento de requerimientos con cliente

El documento se usa después como respaldo, así que prioriza trazabilidad sobre
prosa.

- **Requerimientos detectados** — uno por punto, cada uno con cita textual y
  timestamp
- **Decisiones cerradas** vs. **temas abiertos / pendientes** — separados, no
  mezclados
- **Acciones** — qué, quién y para cuándo, hasta donde se alcance a inferir
  (marcando lo inferido)
- **Supuestos y riesgos** — lo que el cliente dio por sentado sin decirlo, y los
  riesgos técnicos o de alcance que se ven desde la conversación

## Reunión interna de equipo

Más corto y accionable; nadie va a auditar este documento.

- **Acuerdos alcanzados**
- **Bloqueos y dependencias** — quién o qué está esperando a qué
- **Acciones** — quién hace qué

## Video explicativo / walkthrough de proceso

El objetivo es que alguien pueda reproducir el proceso sin ver el video.

- **Pasos en orden**, cada uno con su timestamp
- **Pantallas involucradas** en cada paso. Extrae frames de las pantallas clave
  con `extract_frame.py` e inclúyelos referenciando la ruta cuando aporten a la
  comprensión (un formulario, una configuración, un menú poco obvio)
- **Nivel de detalle tipo manual reproducible**: nombres exactos de botones,
  campos y rutas de menú, no paráfrasis
- Anota lo que quede ambiguo en el video, para que alguien lo aclare después

## Índice de temas (distinto de un resumen)

**Se genera junto con el resumen**, sin preguntar y sin importar cuánto dure la
grabación, y también bajo demanda. Es una tabla de capítulos —tema y timestamp
de inicio— para navegar el video y ubicar dónde extraer un frame.
Se guarda aparte, en `<video>_analisis/<video>_indice_yymmdd_hhmmss.md`.

Formato: una línea por capítulo, con el inicio como `[HH:MM:SS]` y el tema en
pocas palabras. El visor convierte **cada línea con timestamp** en un capítulo
de la barra, con el resto de la línea como título, así que no agregues otros
timestamps (subtemas, citas) dentro del índice: para eso está el resumen.

```markdown
# Índice de temas

| Inicio | Tema |
|---|---|
| [00:00:00] | Agenda y objetivo de la reunión |
| [00:01:35] | Cómo se despacha hoy |
| [00:05:30] | Tablero de operaciones |
```

Corta donde cambia el tema de verdad, no a intervalos fijos: cada capítulo es
un tramo de la barra y un punto al que el usuario va a querer saltar.
