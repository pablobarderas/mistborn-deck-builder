# Esconderse · reacción aislada

## Fuente y alcance

El [cotejo E3.2](cotejo-mercado.md#lote-3--mercado3png) identifica `mercado_03_f02_izquierda`: acción naranja, dos copias, coste 4, primaria de cobre para 3 de salud y reacción fuera de turno que descarta la carta para evitar la derrota de un aliado en juego, conservando gastado el combate del atacante. Savant como cobre o bronce concede 2 de combate. El original local `C:/Users/pbard/Pictures/Digitalizaciones/cartas_mercado/mercado.3.png` tiene SHA-256 `747a01d7ebbf69e8272c052c81a40beaa5ef67fff853c1c4e1e8c69b49a105cb`, diferente de la copia E3.2; esa huella ya consta como fuente histórica local del perfil Perseguir. No se incorpora el original a Git.

SRC-001 pp. 9–10 y 15–16, SRC-002 «Combat» y «Player abilities & allies», REG-024/025/037/038/051 y [DEC-054](../../decisiones.md#dec-054--esconderse-ante-derrota-directa) sustentan el ensayo. La ventana «derrota validada → reacción → traslado» es una inferencia operativa para respetar el momento indicado. La derrota directa no consume combate; Esconderse puede impedirla conforme a DEC-054.

## Contrato de ensayo

- Perfil competitivo cerrado de 2–4 plazas. Hay una Esconderse física en la mano de un único reactor conocido por la autoridad, vivo y distinto del activo. El objetivo es una instancia de aliado en juego cuya derrota ya es legal y está pendiente de confirmación. Solo se abre una ventana para esa instancia; el límite de un reactor evita inventar prioridad entre varias cartas o titulares.
- La autoridad reserva el coste de combate de un ataque ordinario antes de la ventana. Si el reactor usa Esconderse, la mueve de su mano al descarte propio y conserva al aliado en juego; el combate pagado no se devuelve. Con combate suficiente, otro ataque puede volver a elegirlo. Si pasa, traslada al aliado al descarte de su propietario. En una derrota directa no hay pago de combate. Cada uso salva a un solo aliado; una secuencia cerrada de Vorágine continúa con los demás aliados de oponentes en juego y elimina las cartas presentes del Mercado incluso si se salva uno. El fixture fija un orden determinista de esos objetivos y deja vacío el mazo de Mercado; no acredita el orden ni la reposición de una partida completa.
- La respuesta se valida por actor, ventana, instancia de Esconderse, aliado y revisión. Una respuesta inválida deja intactos estado, RNG y recibos. Reenvío y restauración conservan la decisión sin duplicar movimientos ni gastos. Las vistas ajenas a la ventana no publican la identidad de la carta en mano ni el reactor antes de su uso.
- La primaria de cobre, Savant, otros reactores, reglas generales de Asesinar/Lanzamonedas/Vorágine, cooperativo, solitario e integración con el candidato E3 quedan fuera del perfil. Las rutas de derrota directa del ensayo son disparadores cerrados, no implementaciones completas de esas cartas.

## Aceptación y pruebas

[ESC-01–03](tasks.md#esconderse--reacción-aislada-ante-derrota-de-aliado). Casos mínimos: uso y omisión en ataque ordinario con combate gastado y segundo ataque; dos Defensores y objetivo legal; derrota directa individual sin gasto; Vorágine sobre varios aliados con continuación del efecto; propietario del aliado propio o rival; actor/carta/objetivo/ventana/revisión inválidos; restauración en ventana y tras cierre; reenvío; vistas de 2–4 plazas. El perfil debe rechazar las combinaciones fuera de alcance sin mutación. Las suites de estado, motor, secuencias y catálogo son regresiones según los archivos afectados. El ensayo no acredita partida E3, admisión ni distribución.
