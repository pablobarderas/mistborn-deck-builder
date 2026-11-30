# Informador · perfil aislado por ID

## Fuente y alcance

El [cotejo E3.2](cotejo-mercado.md#lote-6--mercado6png) identifica `mercado_06_f04_izquierda`: Informador, un aliado de coste 3 y defensa 2, una copia. La hoja local actual está en `C:/Users/pbard/Pictures/Digitalizaciones/cartas_mercado/mercado.6.png`, SHA-256 `2fbcd077c4a783288da6eadac6948a21b41990902f984f5ce2ca6c10893f4e96`. El propietario [vinculó su procedencia](verification.md#confirmación-de-procedencia-entre-pcs) con la copia cotejada en E3.2, cuyos bytes tienen otra huella. El original no entra a Git.

Esta entrega es un ensayo cerrado por ID con descriptor `borrador`, separado del arranque E2 y del candidato completo E3. La validación estructural del descriptor no ejecuta texto ni acredita la admisión de producto o la distribución. Las tres puertas del [registro de admisión](registro-admision.md) permanecen abiertas.

El perfil técnico acepta solo competitivo de dos plazas durante el primer turno y no ejecuta limpieza, Riot ni declaración de Atium. Exige que el estado ya acredite latón quemado; un contador aislado de Atium no basta para inferir su uso como latón. El contrato completo de aliados y los otros modos siguen pendientes.

## Comportamiento y aceptación

Con Informador propio en juego y latón ya quemado durante el turno, su controlador puede activar una vez por turno su habilidad. El aliado observa una quema previa; no consume una ficha adicional. Si la instancia entró en juego después de la quema, conserva la oportunidad. Un Atium usado como latón satisface la condición, pero otro uso de Atium no. La activación concede un punto de misión y permite mirar privadamente la carta superior del mazo propio para eliminarla o dejarla en la cima. La elección de no activar no concede nada. Con mazo vacío se concede el punto de misión y la consulta termina sin reciclado ni elección.

SRC-001 p. 11 y SRC-002, «Errata 1» y «Player abilities & allies», fundamentan el disparador y el límite ordinario de una activación por turno. El uso adicional por Riot de SRC-002 «Errata 3» queda fuera de este perfil aislado. [REG-069](../../referencias/matriz-reglas.md) fija que la misión entra en la reserva antes de mirar; [REG-070](../../referencias/matriz-reglas.md) permite omitir la eliminación. El cierre con mazo vacío se infiere de SRC-001 p. 6, que recicla al necesitar robar, y conserva el contrato anterior de [consulta](consulta-cima-privada.md) y [decisión](decision-cima-privada.md); no es una FAQ específica de Informador.

La autoridad comprueba propietario, zona, turno, quema de latón, oportunidad y límite de saldos. La elección vincula el orden del mazo y la identidad superior para rechazar una respuesta obsoleta. Solo el controlador ve la carta mientras exista la ventana. El contrario no obtiene su identidad mediante vista, recibo ni errores. Conservar no mueve; eliminar mueve esa instancia a `eliminadas`. Un fallo al abrir revierte misión y marca; un fallo al responder revierte solo esa respuesta y conserva la apertura ya confirmada. La restauración conserva la ventana y el reenvío devuelve el mismo resultado sin aplicar dos veces la habilidad.

| Caso | Resultado exigido |
| --- | --- |
| Aliado propio en juego y latón ya quemado, con mazo no vacío. | Un punto de misión y ventana privada para conservar o eliminar la cima. |
| Aliado entrado después de quemar latón; Atium declarado como latón. | Misma oportunidad única si el estado acredita la quema. |
| Mazo vacío. | Un punto de misión y cierre sin reciclar descarte ni consumir RNG. |
| Sin latón quemado, otra declaración de Atium, instancia ajena, otra zona, otro turno o segundo uso. | Rechazo sin efectos parciales. |
| Respuesta adversaria, oferta adulterada, mazo alterado o fallo posterior. | Rechazo o reversión atómica, sin filtrar la cima. |

La [verificación](verification.md) deberá recoger pruebas dirigidas, regresiones y revisión independiente antes del cierre de [INF-01–03](tasks.md#perfil-aislado-de-informador).
