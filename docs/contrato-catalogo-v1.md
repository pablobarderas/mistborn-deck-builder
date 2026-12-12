# Contrato del catálogo, versión 1

Implementado en [catalog_validator.gd](../scripts/catalog/catalog_validator.gd). Versión de desarrollo; nuevas familias podrán ampliarlo mediante especificación y pruebas. No afirma cobertura de todas las cartas aún no recibidas.

Este documento describe v1, que sigue siendo la versión del catálogo de arranque. El [contrato v2 de misiones](specs/008-preparacion-y-turnos/catalogo-misiones.md) se usa en una carga explícita independiente.

La [ampliación v3](specs/008-preparacion-y-turnos/catalogo-puntos-mision.md) admite estructuralmente la reserva de puntos de misión en habilidades de acción; no cambia la gramática v1 de este documento ni ejecuta cartas.

## Sobre del documento

Raíz objeto con campos obligatorios: version_esquema (entero 1), id_catalogo (ID estable), idioma (es), fuentes (array no vacío) y cartas (array no vacío). No se ignoran claves desconocidas. El array plano anterior se rechaza con diagnóstico; la migración de los dos ejemplos es explícita.

Cada fuente declara id, tipo (muestra/reglamento/errata/carta_fisica/editorial), descripcion, ruta y url. Ruta y URL pueden ser null en muestras; las fuentes reales necesitan archivo o URL https. Una carta física requiere foto/escaneo local existente. Las rutas locales permanecen dentro de res://. Una URL se registra sin descargarla ni acreditar su contenido.

## Definiciones de carta

| Campo | Contrato |
| --- | --- |
| id | Único, estable; minúsculas ASCII, cifras y guion bajo; empieza por letra. |
| nombre | Texto de presentación no vacío. |
| tipo | muestra, sin_clasificar, funding, entrenamiento, accion, aliado, personaje, mision, edicto, adversario, rival, dominacion, pista_entrenamiento. Son identificadores internos; no validan terminología editorial española. |
| cantidad | Copias físicas por diseño; entero positivo o null mientras no se conozca. Una carta verificada exige cantidad confirmada. |
| coste_compra | Entero no negativo o null. Null en borrador puede significar pendiente (anotar duda); en tipos no comprables significa no aplicable. Acciones/aliados verificados exigen coste. |
| texto_original | Transcripción humana/OCR conservada, contrastada con imagen antes de verificar. No es código. |
| resumen | Objeto con recurso y ataque, enteros no negativos o null si desconocidos; solo presentación, nunca fuente del motor. |
| metales | Lista sin duplicados de IDs ordinarios: peltre, estano, bronce, cobre, zinc, laton, hierro, acero. En v5 se admite además la lista exclusiva `["atium"]` en la familia de Acciones descrita abajo. No inferir pareja ni activación por el nombre. |
| ruta_imagen | Null o ruta res://assets/images/ con extensión png/jpg/jpeg/webp/svg. Ausencia avisa y usa sustituto. |
| fuentes | Referencias no vacías con id de fuente declarada y localizador (página, cara, posición, archivo dentro del lote o sección). |
| revision | estado, idioma_verificado (booleano), dudas (array de textos). |
| vinculos | IDs de otras definiciones; deben existir y no apuntar a sí misma. Una verificada solo puede depender de otras verificadas. |
| rasgos | Objeto; opcionales salud, escudos, posiciones_limpieza y recorridos. No añadir campos por intuición. |
| habilidades | Secuencia de bloques de habilidad; vacía si el componente se expresa mediante recorridos. |

IDs, cantidades, coste, texto y valores heredados de moneda_de_cobre/kelsier se conservan. Las antiguas rutas inexistentes se sustituyen por null y recurso/ataque se trasladan a resumen. Tipo y revisión son muestra: no se convierte Kelsier en una ficha oficial por compartir nombre.

## Revisión y disponibilidad

- muestra: contenido ficticio/de desarrollo; nunca catálogo verificado.
- borrador: transcripción/estructura en trabajo; puede tener dudas y op pendiente. No se interpreta como carta válida de partida.
- verificada: revisión declarada con fuente real, idioma revisado, cero dudas, tipo clasificado, cantidad confirmada, sin momentos/condiciones/efectos pendientes. Se comprueban también sus requisitos de tipo.

El validador comprueba las declaraciones, no certifica que una foto corresponda al texto ni que la transcripción sea fiel. Esa revisión debe registrarse al incorporar cada lote. Ninguna carta actual está verificada.

Database.cartas devuelve una copia profunda para la presentación. get_definition(id) devuelve otra copia. get_verified_definitions() devuelve solo las declaradas verificadas y estructuralmente válidas; no significa que sus efectos estén implementados o probados. El futuro motor no debe consumir directamente muestras/borradores.

La definición describe un diseño y su cantidad física, no una carta concreta de la partida. En P07 una instancia tendrá identidad propia, definition_id, propietario/zona/estado; nunca se añadirá estado mutable de partida al JSON.

## Habilidades, condiciones y efectos

Cada habilidad contiene id único dentro de carta, momento, condicion, limite_por_turno y efectos. Límite: entero positivo o null (no declarado). No inferir una regla de frecuencia desde null. Momentos: pendiente, al_jugar, al_comprar, metal_quemado, al_entrenar, al_progresar, reaccion, continuo, resolver_rival.

Condiciones admitidas:

- {"op":"siempre"}.
- {"op":"metales_quemados","metales":["cobre","bronce"]}: todos los metales enumerados; no valida por sí misma el evento o la frecuencia.
- {"op":"metal_observado","metal":"acero","cantidad":2}: umbral de aceros quemados por el titular durante el turno; solo condición directa de la conjunción secundaria de un Aliado v5 con momento `metal_quemado`.
- {"op":"todas","condiciones":[...]} y {"op":"alguna","condiciones":[...]}.
- {"op":"derrota_aliado_pendiente"}: solo raíz de habilidad de Acción v5 con momento reacción; exige el efecto vinculado descrito abajo.
- {"op":"primaria_aplicada","habilidad_id":"principal_acero"}: referencia una habilidad anterior de la misma carta. En Acción v5 al jugar requiere conjunción directa con un nuevo `metal_asignado`; en Aliado v5 al observar metal requiere conjunción directa con `metal_observado`.
- {"op":"pendiente","nota":"Motivo que falta contrastar"}.

Los efectos son arrays en orden de resolución. No se analiza texto_original ni se deserializan objetos/scripts. Gramática inicial:

| op | Campos adicionales obligatorios |
| --- | --- |
| sin_efecto | Ninguno; casilla que expresa explícitamente ausencia de efecto. |
| pendiente | nota no vacía; bloquea verificación. |
| ganar | cantidad positiva, objetivo, recurso (recursos/ataque/atium/boxings); `mision` solo en contextos versionados explícitos. |
| robar / curar / danar | cantidad positiva, objetivo. |
| avanzar | cantidad positiva, objetivo, pista (entrenamiento/mision/dominacion). |
| mover_carta | cantidad positiva, objetivo, origen y destino (mano/mazo/descarte/juego/mercado/eliminadas). |
| refrescar_metal | cantidad positiva, objetivo, metal ordinario. |
| defensor_permanente | Sin parámetros. Único efecto raíz de una habilidad de Aliado v5 con Defensa positiva, momento `continuo`, condición `{"op":"siempre"}` y límite `null`. Una declaración por carta. |
| evitar_derrota | objetivo `aliado`, como único efecto de una Acción v5 con condición raíz `derrota_aliado_pendiente` y momento reacción. |
| empujar | cantidad 1, opcional `true`, origen `mercado`, destino `eliminadas`, reponer `true`; Acción v5 al jugar. |
| derrotar_aliado | cantidad 1, objetivo `oponente`, origen `juego`, destino `descarte`, respetar_defensor y admite_reaccion `true`, gasta_combate `false`; Acción v5 al jugar o Aliado v5 al observar metal, ambos con primaria aplicada. |
| decidir_cima_propia | objetivo `propio`, origen `mazo`, posición `cima`, opciones `conservar`/`eliminar`, destino al eliminar `eliminadas`, visibilidad `privada`, reciclar `false`; solo segunda operación raíz de la pareja v5 de Informador descrita abajo. |
| elegir | min no negativo, max positivo, opciones (array de secuencias de efectos); min ≤ max ≤ número de opciones. |

Objetivos: propio, jugador, oponente, oponentes, rival, adversario, aliado. Son clases de selector para el motor futuro, no autorización de una acción concreta; legalidad, selección exacta, costes, multiplicadores y resolución se implementarán en P07–P09.

En v5, una Acción puede declarar `momento: "reaccion"`, condición exacta `{"op":"derrota_aliado_pendiente"}` y un único efecto `{"op":"evitar_derrota","objetivo":"aliado"}`. La condición identifica una **instancia** de aliado en juego cuya derrota ya es legal pero aún no se ha confirmado; comprende ataque ordinario y derrota directa. `objetivo:"aliado"` vincula esa instancia, no abre otra selección. Para Esconderse, el titular debe estar vivo, fuera de su turno y tener la carta en mano; usar la reacción descarta inmediatamente esa instancia sin quemar metal, curar ni conceder Savant. El combate ya pagado se conserva; una derrota directa no crea pago. El validador solo comprueba la forma y el contexto Acción/reacción, no ejecuta la ventana, no resuelve prioridad entre reactores ni acredita los disparadores de derrota directa. Cualquier otro momento, tipo, condición o efecto combinado se rechaza para esta pareja de operaciones.

Para el borrador de Asesinar, v5 modela además `{"op":"primaria_aplicada","habilidad_id":"principal_acero"}` como condición de la habilidad adicional: la referencia debe señalar una habilidad anterior de la misma Acción y se combina mediante `todas` con el segundo `metal_asignado` de acero. La marca expresa orden de resolución, sin afirmar que haber quemado acero globalmente active la carta. `{"op":"empujar","cantidad":1,"opcional":true,"origen":"mercado","destino":"eliminadas","reponer":true}` expresa la elección de eliminar una instancia visible del Mercado y reponer inmediatamente, incluida la reutilización de Eliminadas si se agota el mazo; omitirla conserva el combate ganado. `{"op":"derrotar_aliado","cantidad":1,"objetivo":"oponente","origen":"juego","destino":"descarte","respetar_defensor":true,"admite_reaccion":true,"gasta_combate":false}` expresa la derrota directa de un aliado rival protegido según DEC-053 y reactivo según DEC-054. `empujar` solo se admite como efecto raíz de una Acción v5 al jugar; `derrotar_aliado` se admite además en el Aliado v5 indicado abajo. El validador comprueba estructura y contexto, mientras la autoridad valida instancias, pagos, ventanas, reposición y RNG. El descriptor permanece en borrador y este modelo no admite Asesinar al producto.

Para el borrador de Infiltrarse, v5 reutiliza esa conjunción directa en la habilidad `adicional_bronce`: `{"op":"todas","condiciones":[{"op":"metal_asignado","metales":["bronce"]},{"op":"primaria_aplicada","habilidad_id":"principal_bronce"}]}`. La referencia expresa una primaria anterior de la misma Acción; el segundo `metal_asignado` representa otra asignación para la adicional, no dos bronces observados globalmente. Se conservan en orden las ganancias propias de 2 de combate y 2 monedas en la primaria, y 1 de combate y 2 de misión en la adicional. El validador comprueba forma, referencia y contexto; la autoridad del perfil debe comprobar misma instancia/turno, fuente distinta y cupos. La identidad cerrada del perfil aislado exige bronce en ambos escalones y los efectos cotejados, sin convertir esa exigencia por ID en una restricción general para otras cartas. El descriptor permanece en borrador; este modelo no ejecuta la integración ni admite la carta al producto.

Para el borrador de Lanzamonedas, la secundaria de un Aliado v5 con momento `metal_quemado` combina directamente `{"op":"metal_observado","metal":"acero","cantidad":2}` con `{"op":"primaria_aplicada","habilidad_id":"primaria_acero"}`. La referencia señala una primaria anterior de la misma carta que observa acero y tiene límite de una activación por turno; la secundaria también tiene ese límite. La operación raíz única `derrotar_aliado` conserva los campos protegidos y reactivos de la tabla. El umbral observa las quemas del titular, incluso anteriores a la entrada en juego: no asigna un metal al Aliado ni autoriza otra quema. El validador no ejecuta la condición ni la reacción; la autoridad futura deberá comprobar instancia, turno, zona, selección y ventana. El descriptor permanece en borrador, fuera de la integración y admisión E3.

Para el borrador de Informador, v5 admite exactamente dos efectos raíz y en orden en una habilidad de Aliado con momento `metal_quemado`, condición `{"op":"metales_quemados","metales":["laton"]}` y límite 1. El primero es `{"op":"ganar","recurso":"mision","cantidad":1,"objetivo":"propio"}` y el segundo `{"op":"decidir_cima_propia","objetivo":"propio","origen":"mazo","posicion":"cima","opciones":["conservar","eliminar"],"destino_eliminar":"eliminadas","visibilidad":"privada","reciclar":false}`. La pareja conserva misión previa a la consulta, cima del mazo propio y eliminación opcional sin reciclar el descarte por mirar; los campos son representación técnica y no texto impreso. No se admite `ganar` misión de un Aliado aislado, la operación de cima sin la pareja, otra condición/momento/tipo, anidación ni campos extra. El validador comprueba solo forma y contexto; no revela cartas, abre ventanas, compra con nivel II ni ejecuta efectos. La autoridad deberá verificar quemas, instancia, privacidad, orden, restauración y saldo. El descriptor permanece en borrador, sin admisión E3.

Ejemplo exclusivamente estructural, sin atribuirlo a ninguna carta:

```json
{
  "id": "principal",
  "momento": "al_jugar",
  "condicion": {"op": "siempre"},
  "limite_por_turno": null,
  "efectos": [{"op": "ganar", "recurso": "recursos", "cantidad": 1, "objetivo": "propio"}]
}
```

Flaring, Savant, habilidades especiales, multiplicadores de Dominación y cartas no recibidas no se inventan con estas primitivas. Si una combinación no expresa fielmente la fuente, declarar pendiente, registrar la duda y ampliar el contrato con pruebas cuando haya evidencia.

La declaración `defensor_permanente` representa protección mientras el Aliado permanece en juego. Se distingue de la Defensa numérica en `rasgos.escudos`. Cada instancia conserva su valor individual. Puede coexistir con otras habilidades en la carta, nunca con otros efectos dentro de esa misma habilidad. El contrato no ejecuta la protección ni decide cómo tratar una compra de nivel II si solo hay una capacidad continua.

### Acciones de Atium con misión y combate

Ruina, Conservar y Equilibrio usan en v5 `metales: ["atium"]` como símbolo impreso. Su única habilidad se resuelve `al_jugar`, con condición raíz `{"op":"metal_asignado","metales":["atium"]}`, sin límite numérico y con dos efectos propios de `ganar` en orden, primero `mision` y luego `ataque`. Las cantidades son enteros positivos. No se infieren del nombre ni del coste. Es un alcance de la gramática para estas primarias, no una regla general de todas las Acciones de Atium. Confrontación necesita otra representación.

El símbolo indica que la carta puede aportar Atium. El requisito indica lo que se asigna a esta primaria. Usar la carta como comodín para alimentar otra o descartarla para refrescar cualquier metal son usos alternativos que deberá resolver la autoridad según REG-020. No disparan estas ganancias. No se añade Atium a las parejas ordinarias, ni al vínculo de Savant ni a la observación de Aliados. La observación de personajes v5 conserva su contrato.

## Rasgos y recorridos

salud y escudos son enteros no negativos si se declaran. Adversario verificado requiere escudos; rival verificado requiere salud. posiciones_limpieza enumera posiciones únicas 1–6 del mercado.

recorridos es una lista de objetos id/casillas. Cada casilla tiene id único en su recorrido y efectos ordenados. Misiones/pistas verificadas requieren recorrido; Dominación verificada requiere dos recorridos (caras). No se deducen sus casillas: se transcriben desde la pieza física. Las recompensas especiales pueden permanecer pendientes en borradores.

## Fallos, avisos y límites técnicos

Un error de estructura, versión, tipo, referencia o revisión contradictoria rechaza todo el catálogo. Se vacían definiciones, selección verificada, conteos y avisos antiguos; una recarga válida recupera el estado. El diagnóstico incluye archivo y ubicación/campo, normalmente también ID de carta. Un arte nulo/ausente es aviso, no error estructural; la vista conserva sustituto.

Una fuente local ausente es error porque rompe trazabilidad. La vista carga únicamente una Texture2D válida o mantiene sustituto. No se acredita decodificación de todas las imágenes ni calidad de OCR por la presencia de un archivo.

Límites de implementación, no reglas del juego: archivo JSON 4 MiB; 512 diseños; 256 fuentes; 32 habilidades por carta; 64 efectos por secuencia; 16 opciones/condiciones agrupadas; profundidad 8; números hasta 1 000 000. Los textos y listas también tienen límites explícitos en el validador. Ampliarlos exige necesidad y pruebas, no una regla casera.

Comprobar con -Action test-catalog; evidencia en [SPEC-006](specs/006-contrato-catalogo/verification.md). Las fotos completas, terminología española, cantidades y efectos reales siguen pendientes de incorporación.
