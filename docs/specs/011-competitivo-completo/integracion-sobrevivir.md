# Sobrevivir en el corte integrado — contrato propuesto

## Fuente y frontera

El siguiente perfil local partirá del [corte integrado de combate](verification.md#implementación-del-primer-corte-integrado-de-combate), conservando intactos su identidad y su conjunto cerrado; tendrá identidad propia. Añadirá las dos copias de Sobrevivir (`mercado_01_f01_izquierda`) identificadas en [E3.2](cotejo-mercado.md#lote-1--mercado1png) y descritas en el [perfil aislado](sobrevivir-perfil-aislado.md). Las dos copias sustituyen dos Acciones ficticias del manifiesto de 82; los demás fixtures de prueba siguen explícitos. El JSON de autoría conserva `revision.estado=borrador`; solo una copia en memoria, contrastada con su descriptor y huella local, puede usarse en el ensayo. Ningún texto original ni PNG se incorpora al paquete.

SRC-001 pp. 7/10/16, SRC-002 «Metal tokens & atium» y «Action cards», REG-014/015/016/017/019/021–023/025/031/035, DEC-031 y el contrato aislado rigen las rutas. No se infiere una regla nueva sobre reacciones ni se admite el catálogo E3 por añadir una carta.

## Resultado exigido

| Ruta | Resultado del perfil integrado |
| --- | --- |
| Identidad y compra | `GameSetup` crea exactamente dos instancias en el suministro provisional, repartidas entre `mazo_mercado` y `mercado` según la semilla. La compra ordinaria paga 4, manda una instancia al descarte propio y repone el mercado. Sigue el ciclo descarte → mazo → mano. El perfil rechaza una copia ausente/adicional, un descriptor distinto o una fuente no coincidente antes de preparar. |
| Primaria | Desde la mano propia, Sobrevivir puede asignar una fuente válida de peltre distinta de la propia carta y curar hasta 3 sin superar 40; después queda en juego hasta limpieza. El pago y la curación se confirman juntos. Omitirla juega la carta sin pago ni curación y no habilita el adicional. |
| Adicional | Si la primaria de esa misma instancia se aplicó, una segunda acción durante el turno puede asignar otra fuente válida de peltre y curar hasta 4 más. Se admite tras otras acciones del turno; una fuente usada, ajena o agotada se rechaza. El cupo normal solo restringe la quema ordinaria de ficha, incluido Atium; una carta como metal o fulguración válida puede pagar aunque ese cupo esté lleno. Cada instancia tiene marcas independientes. Al limpiar, la carta Acción va al descarte y no conserva la oportunidad de adicional. |
| Como metal | Usar Sobrevivir desde la mano como peltre o estaño en la ruta genérica de E2 no cura ni habilita el adicional; queda consumida como combustible y no puede jugarse otra vez en ese turno. Descartarla para refrescar una ficha tampoco cura ni cuenta como quema observada. REG-025 sigue excluyendo Soldado/Brazo como combustible. |
| Nivel II | Según REG-031/DEC-031, comprar Sobrevivir con nivel II desbloqueado aplica la primaria de curar hasta 3 **sin** quemar peltre y después la elimina. No concede el adicional: la instancia no entra en juego. Se conserva el límite de una activación común de nivel II por turno. |
| Convivencia | Curar al titular de los Defensores no mueve Soldado/Brazo ni altera su protección o Target. Las quemas de peltre pagadas para Sobrevivir se observan también por esos aliados, pero sus activaciones siguen siendo decisiones separadas y una vez por turno. Combate, limpieza, relevo y final usan la misma autoridad y las mismas instancias. |

## Autoridad, pruebas y límites

La implementación usará un perfil versionado distinto del corte previo; `catalog_id`, manifiesto y descriptor formarán su identidad. Validará actor, fase, dueño, zona, fuente, pago previo y marcas antes de confirmar. La reconstrucción protegida y el replay de restauración deben ejecutar exactamente las mismas rutas que la acción pública. Una acción inválida conserva estado, RNG, revisión, recibos y vistas. Una respuesta reenviada tras restaurar no cura otra vez.

La prueba dirigida recorrerá una partida local por 2/3/4 plazas que adquiera Sobrevivir, lo robe, aplique sus dos curaciones en salud 30 → 33 → 37, active al menos un Defensor que observe esos pagos, limpie y alcance una victoria de ensayo. Casos separados cubrirán salud 38/40, omisión, uso como metal y refresco, nivel II, dos copias con marcas independientes, fuentes ficha/fulguración/carta/Atium cuando sean válidas, cupo agotado con pago válido por carta o fulguración, desbordamiento, Target, proyecciones y restauración en las dos fronteras de pago y tras limpieza. Las fichas y fuentes se contrastarán con las reglas vigentes; no se permitirá que una Acción ficticia sin la ruta real llegue a un efecto no cubierto. Repetir E2, corte de Defensores, estado, motor y catálogo antes de revisión independiente.

Este contrato no acredita código nuevo. No cubre las otras 62 definiciones del mercado, Esconderse/Nube, varios reactores, interfaz, red, rival ni las puertas A1–A6 del [lote E3](lote-integracion.md#pruebas-de-admisión-propuestas). Si una ruta nueva exige una interpretación ausente en SRC-001/002 o el cotejo, se registra como duda y no se ejecuta por inferencia.
