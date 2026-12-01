# Asesinar · perfil competitivo aislado

## Fuente y alcance

El [cotejo E3.2](cotejo-mercado.md#lote-2--mercado2png) identifica `mercado_02_f03_izquierda`: acción azul, una copia, coste 3. Su primaria de acero concede 3 de combate y Empujar 1, que elimina una carta del Mercado; otro acero permite derrotar a un aliado de un oponente. Puede usarse como acero o hierro. La hoja local `C:/Users/pbard/Pictures/Digitalizaciones/cartas_mercado/mercado.2.png` tiene SHA-256 `cf6f1482eb2a5fb02e943b14ee23ce27762280b28eef80cb2804afd95286f0c0`; el original no entra en Git. La procedencia de esta copia está vinculada por el propietario; fidelidad, ejecución y distribución del candidato E3 permanecen pendientes.

SRC-001 pp. 9–10/15–16, SRC-002 «Action cards», «Combat» y «Player abilities & allies», REG-024/025/037/038/050 y [DEC-053/054](../../decisiones.md) rigen la selección y la posible reacción. La FAQ permite omitir la eliminación de Empujar, conservando el combate. El ensayo no fija prioridad entre varios reactores.

## Contrato de ensayo

- Perfil cerrado competitivo de 2–4 plazas, con una instancia de Asesinar jugable, fichas de acero suficientes y un Mercado ficticio finito. La autoridad identifica por instancia y zona la carta y los objetivos. El ensayo solo ejecuta su primaria y su acero adicional en orden, y el uso de Asesinar como metal si cabe en el fixture; la compra, reposición general y el catálogo de producto quedan fuera.
- La primaria consume un acero, aporta 3 de combate y ofrece Empujar 1: elegir una carta del Mercado para eliminarla y reponer inmediatamente, o bien omitir Empujar conforme a la FAQ. Si el mazo de Mercado está vacío, la autoridad baraja Eliminadas para reponer; la carta recién eliminada forma parte de esa pila. La elección, el reciclado y la escasez no crean cartas ni gastan recursos parcialmente ante error. El acero adicional solo se ofrece tras la primaria aplicada, consume una segunda ficha y elige una instancia de aliado en juego de un oponente.
- Según DEC-053, mientras el propietario del objetivo tenga Defensores en juego, solo sus Defensores son elegibles; ambos pueden elegirse si hay dos. La protección se calcula por oponente. La derrota directa no consume puntos de combate. Conforme a DEC-054, una Esconderse elegible puede impedir la derrota de ese aliado mediante su ventana privada. Un único reactor de ensayo evita inferir prioridad entre varias reacciones; al pasar, la derrota mueve al aliado al descarte de su propietario.
- Intenciones, ventanas y vistas usan autoridad, revisión, recibos idempotentes, restauración reproducible y rechazo atómico. La vista de otra plaza no revela Esconderse en mano ni la identidad del reactor antes del uso. Las combinaciones fuera del fixture se rechazan sin mutación.

## Aceptación y comprobaciones

[ASE-01–03](tasks.md#asesinar--perfil-aislado-con-defensores-y-esconderse). Verificar descriptor por ID, fuente y cantidad; primaria y adicional con dos fichas, orden y omisión de Empujar; eliminación, reposición y reciclado con mazo vacío; elegir uno de dos Defensores, protección de otro aliado y elegibilidad independiente de otro oponente; uso y omisión de Esconderse; ausencia de gasto de combate por derrota directa; restauración antes y durante ventana, reenvío, revisiones y opciones inválidas; privacidad y 2–4 plazas. Ejecutar prueba dirigida, importación y regresiones afectadas, revisar el diff de forma independiente. No acredita E3, interfaz, red, modos cooperativos, admisión ni distribución.
