# Lanzamonedas · perfil competitivo aislado

## Fuente y alcance

El [cotejo E3.2](cotejo-mercado.md#lote-1--mercado1png) identifica `mercado_01_f02_derecha`: aliado de una copia, coste 5 y Defensa 3. Su primer umbral de acero concede 2 de combate; el segundo permite derrotar además a un aliado en juego de un oponente. La hoja local `C:/Users/pbard/Pictures/Digitalizaciones/cartas_mercado/mercado.1.png` tiene SHA-256 `4988d13646fd6da47bf6241cb97a76dec6298741a9a043fbd1d92bce2d1644cc`; difiere binariamente de la copia E3.2 y su procedencia entre equipos fue confirmada por el propietario. Permanece fuera de Git; admisión y distribución E3 siguen pendientes.

SRC-001 pp. 7–11/15–16, SRC-002 «Errata 1», «Combat» y «Player abilities & allies», REG-024/025/037/038 y [DEC-053/054](../../decisiones.md) rigen la activación, selección y posible reacción. Lanzamonedas es un aliado persistente: observa acero ya quemado por su titular, incluso antes de entrar en juego, sin asignar fichas a la carta. El orden de los dos escalones se fija para este ensayo por el «Y además» impreso; no se generaliza a todos los aliados.

## Contrato de ensayo

- Perfil cerrado competitivo 2–4 con Lanzamonedas en la mano o en juego, dos fichas de acero para su titular, aliados ficticios y Defensores de ensayo, y una posible Esconderse en la mano de un reactor. La autoridad identifica las instancias y zonas. No se integra la compra, el catálogo candidato E3 ni la partida local E2.
- Jugar Lanzamonedas mueve la instancia de mano a juego. La primaria requiere al menos un acero ya quemado en el turno del titular, concede 2 de combate y se activa una sola vez por turno. El secundario requiere dos aceros ya quemados y la primaria activada, y se activa una sola vez por turno. Ambos efectos pueden activarse después de que el aliado entre en juego. Ninguna activación quema una ficha nueva; el ensayo permite quemarlas por una acción explícita de autoridad. El fixture usa dos fichas ordinarias distintas; no modela otros orígenes válidos de acero, Riot ni uso de Atium.
- El secundario elige una instancia de aliado rival en juego. Con Defensores de ese rival, solo éstos son elegibles según DEC-053, de forma independiente para cada oponente; Target no restringe los aliados elegibles. La derrota directa no consume combate, no altera salud ni Target y por sí sola no produce victoria. Una Esconderse elegible puede impedirla desde una ventana privada según DEC-054. Un solo reactor de ensayo evita inferir prioridad entre varias reacciones; al pasar, el aliado pasa al descarte de su propietario.
- Las intenciones y ventanas tienen carga cerrada, revisión, recibos idempotentes, restauración reproducible y rechazo atómico. La vista de otra plaza no revela Esconderse en mano ni la identidad del reactor antes de su uso. El fixture rechaza combinaciones no soportadas sin mutación.

## Aceptación y comprobaciones

[LAN-01–03](tasks.md#lanzamonedas--perfil-aislado-con-defensores-y-esconderse). Verificar descriptor, fuente y cantidad; umbrales observados antes y después de entrar; una activación de cada habilidad por turno y orden; elección entre dos Defensores, protección por oponente, Target, uso/omisión de Esconderse y combate intacto; 2–4 plazas, rechazo, privacidad, restauración y reenvío. Ejecutar prueba dirigida, importación y regresiones afectadas; revisión independiente del diff. Encender, acero de carta/Atium, Riot, varios reactores y paso de turno real quedan fuera del fixture. No acredita E3, interfaz, red, modos cooperativos, admisión ni distribución.
