# INKBAY — Libro blanco

**Versión 2.0 — diciembre de 2026**

**Documento canónico:** inglés (`en`). Los otros once idiomas fijados son traducciones completas de este texto. Cuando una traducción y este documento difieren, prevalece este documento.

**Alcance:** el producto, la moneda, el sistema de depósitos en garantía y revisión, el sistema de idiomas y las reglas operativas de INKBAY.

**Qué cambió desde la v1.0:** esta edición coincide con el cliente entregado. Los cambios principales son la barrera de censo de moderadores por idioma y la cola de informes pendientes, el concejo ciego con turnos de 24 horas, el cuarto motivo de informe `Otro (escrito a mano)`, el flujo de informes de traducción, la sesión de evaluación de contratación (base de 200 INK, 2 INK por revisión, 10 días), la ventana de apelación de 72 horas y los certificados de moderador de un solo idioma.

---

## 0. Resumen ejecutivo

INKBAY es una plataforma de lectura y creación de ficción extensa, construida en torno a exactamente dos formatos de contenido: `NOVEL` (ficción de texto) y `COMIC` (ficción ilustrada). No existe ninguna capa de audio de ningún tipo. Ni narración, ni texto a voz, ni ruta de subida de audio, ni reproductor de audio, ni botón de escuchar. El contrato de contenido es solo texto y arte secuencial.

INKBAY se paga en Pi y lleva sus libros en INK a un tipo fijo de **100 INK = 1 Pi**. INK no es un token de plataforma y nunca se regala. Se crea solo cuando se deposita Pi (1 Pi pasa a ser 100 INK) y se destruye solo cuando se retira INK (100 INK pasan a ser 1 Pi, menos una comisión de red de 0.01 Pi). No hay airdrops, ni bonos de bienvenida, ni minería, ni rendimiento de staking, ni emisión de recompensas. Cada reembolso, premio, liberación de depósito en garantía y reparto de moderación se paga con INK que ya existe en el libro mayor.

La regla de ingresos es pública y fija: **el 90% de cada desbloqueo de capítulo de pago va al lado creador, el 9% a las operaciones de la plataforma y el 1% al programa de invitación.** La comisión bruta de la plataforma es del 10%, y el 1% de comisión por invitación se extrae de esa comisión en lugar de añadirse encima. Cuando el capítulo pertenece a una traducción, el autor y el traductor dividen el 90% del creador según el reparto que el autor publicó en la oferta de contratación: la parte del traductor va del 10% al 80% en pasos de 1 punto y el autor recibe el resto. El 10% de la plataforma nunca cambia.

La confianza se respalda con dinero, no con promesas. Publicar una historia bloquea **1.000 INK en garantía durante 90 días**. Solicitar traducir una obra bloquea un depósito de **200 INK** que además simula su pool de evaluación. Presentar un informe de lector contra una obra original bloquea **20 INK**. Emitir un voto de moderador bloquea **5 INK**. Emitir un voto de revisor en una evaluación de contratación bloquea **2 INK**. Presentar una apelación bloquea **100 INK**. Una violación confirmada hace perder la garantía de la historia y reparte el pool resultante **20% a los lectores que informaron correctamente y 80% a los revisores que acertaron**; cada lector que pagó por la obra afectada recibe un reembolso íntegro. Los ingresos por desbloqueo permanecen bloqueados **90 días**, que es exactamente la ventana en la que se puede encontrar una violación y recuperar el dinero.

La capacidad de moderación es una barrera, no una suposición. El Centro de Informes de un idioma se abre solo cuando existen **al menos 20 certificados de moderador de un solo idioma ACTIVE** para ese idioma. Hasta entonces, los informes válidos esperan en una **cola de pendientes**: no se cobra ningún depósito, la obra sigue siendo totalmente visible y no hay espera máxima; la cola se activa en el momento en que se alcanza el censo. Los casos abiertos los decide un **concejo ciego** cuyos asientos se sortean por nivel de rango, y cada asiento vota dentro de un **turno de 24 horas**.

Las tres capas de idioma se mantienen estrictamente separadas. La **capa 1** es el idioma de la interfaz, que se cambia al instante en el Perfil entre doce idiomas fijados. La **capa 2** es la certificación: certificados de lengua materna, certificados de traductor por par de idiomas ordenado, certificados de revisor y certificados de moderador de un solo idioma. La **capa 3** es el idioma de la obra: el idioma original declarado por el autor y el idioma destino de cada traducción. Cambiar una capa nunca cambia las otras.

La calidad la producen personas que han demostrado su dominio del idioma y que tienen dinero en riesgo. Los traductores aprueban un certificado direccional y después participan en una sesión de evaluación pagada, anónima y de diez días. Los revisores aprueban un certificado de lengua materna antes de poder presentarse al examen de revisor. Los moderadores aprueban un examen de doce preguntas, poseen un certificado en exactamente un idioma y se clasifican por la precisión y puntualidad de sus turnos anteriores. Los autores no pueden moderar, evaluar ni apostar en su propia obra, y los traductores contratados de una obra tampoco pueden moderarla ni apostar en ella.

INKBAY se lanza primero como un cliente Godot completo que demuestra todo el conjunto de reglas sobre saldos simulados, y después como un servicio alojado con una pasarela de liquidación real de Pi, un libro mayor de partida doble y una moderación auditada. El libro blanco describe ambos: las reglas son idénticas y solo cambia la custodia del Pi.

---

## 1. Principios de diseño

Ocho reglas condicionan cada decisión de producto. Se enumeran aquí porque cada sección posterior es consecuencia de ellas.

1. **Dos formatos, sin audio.** Solo existen `NOVEL` y `COMIC`. Cualquier carga que contenga claves de audio es rechazada por el validador de contenido. El audio no es una función desactivada; está fuera del producto.
2. **Un tipo de cambio, una dirección de emisión.** 100 INK son siempre 1 Pi. INK se acuña solo contra un depósito de Pi confirmado y se quema solo al retirar. No hay una segunda vía de emisión.
3. **Sin recompensas inventadas.** Promociones, certificados, exámenes, referidos, staking y moderación nunca crean INK. Redistribuyen INK que ya existe o no pagan nada.
4. **El dinero es un libro mayor, no una columna.** Cada cambio de saldo es una transacción de partida doble equilibrada con una clave de idempotencia. Ninguna ruta de código ejecuta `balance = balance + x`.
5. **La confianza cuesta un depósito.** Todo lo que puede perjudicar a otro participante —publicar, traducir, informar, votar, apelar— exige un depósito reembolsable o con pérdida. Las revisiones que no cuestan nada no verifican nada.
6. **Las personas deciden, el dinero filtra, la capacidad marca la barrera.** La automatización prepara casos, anonimiza identidades y hace cumplir los plazos; un caso nunca se abre sin suficientes moderadores certificados para decidirlo; las personas con competencia lingüística certificada e intereses en juego deciden los resultados.
7. **Los idiomas son estados separados.** El idioma de la interfaz, el idioma de certificación y el idioma de la obra son tres cosas distintas y nunca se funden en un solo ajuste.
8. **Constantes publicadas.** Cada tasa, depósito, plazo y umbral de este documento es una constante de producto, visible en la interfaz donde se aplica. Cambiar una es un evento de gobernanza versionado, no un ajuste silencioso.

---

## 2. Visión general del producto

INKBAY tiene cinco tipos de participantes, y una cuenta puede tener varios roles.

- **Lectores** descubren obras, leen capítulos gratuitos, desbloquean capítulos de pago con INK, dan propinas a los autores, siguen historias, informan de problemas en obras originales (depósito de 20 INK) y marcan traducciones por calidad (sin depósito), y apuestan INK en las obras en las que creen.
- **Autores** publican obras `NOVEL` o `COMIC`, fijan un precio de desbloqueo por capítulo, mantienen una garantía de 1.000 INK por obra, contratan traductores, gestionan las traducciones de su propia obra, y pueden apelar una violación confirmada una vez por caso.
- **Traductores** tienen un certificado direccional de traductor, se presentan a las ofertas de contratación con un depósito de 200 INK, participan detrás de sesiones de evaluación anónimas, firman un contrato de reparto y entregan capítulos traducidos. Un traductor también puede recibir informes de calidad de traducción y dispone de una ventana de 72 horas para aceptar o apelar.
- **Revisores** tienen un certificado de lengua materna más un certificado de revisor, y puntúan traducciones candidatas dentro de sesiones anónimas de 10 días con un depósito de 2 INK por revisión.
- **Moderadores** tienen un certificado de moderador de un solo idioma, votan dentro de concejos ciegos con una apuesta de 5 INK por caso, trabajan turnos de 24 horas, y ascienden o descienden según la precisión y puntualidad de su historial de decisiones.

El bucle central es: un autor publica una obra y apuesta 1.000 INK; los lectores leen capítulos gratuitos y desbloquean los de pago; los ingresos por desbloqueo quedan bloqueados 90 días y después se liberan al lado creador; se puede contratar un traductor para otro idioma, y los lectores de ese idioma desbloquean la edición traducida con las mismas reglas; los informes, las apelaciones y las revisiones de calidad pueden interrumpir el bucle en cualquier momento, y el dinero solo se mueve por las vías descritas en este documento.

Nada en INKBAY tiene precio en una segunda moneda. No hay moneda premium, ni puntos, ni gemas, ni crédito de creador aparte. Una unidad de cuenta, un tipo de cambio.

---

## 3. Arquitectura del producto

### 3.1 Modelo de contenido

Una **obra** es el objeto de nivel superior. Contiene un título, una portada en proporción 2:3, un género, un formato de contenido (`NOVEL` o `COMIC`), un idioma original, una sinopsis y un estado de publicación.

Debajo de la obra están los **capítulos**. Un capítulo `NOVEL` es un conjunto ordenado de bloques de texto; un capítulo `COMIC` es un conjunto ordenado de imágenes de página con capas de texto opcionales. Ambos comparten las mismas reglas comerciales: un capítulo tiene un precio de desbloqueo en INK, donde cero significa gratis, y un capítulo puede estar bloqueado, desbloqueado o retirado.

Una **traducción** es una obra derivada. Referencia a la obra fuente, declara un idioma destino y tiene su propia lista de capítulos, sus propios precios de desbloqueo y sus propios derechos de acceso. Un lector que desbloqueó la edición en vietnamita no posee la edición en japonés; cada edición es una compra aparte.

Los derechos de acceso son la única fuente de verdad de los permisos de lectura. No existe un indicador de "¿es este capítulo gratis?" que se consulte al leer además de la comprobación del derecho y el precio del capítulo. El contenido en sí se entrega página a página mediante enlaces firmados de corta duración vinculados a la cuenta y la sesión del lector, y cada entrega queda registrada para marcas de agua forenses.

### 3.2 Experiencia del lector

La superficie del lector se organiza en cinco destinos.

**Explorar** muestra el saldo disponible, una campana de notificaciones con distintivo de no leídas, búsqueda, chips de formato (`Todos`, `NOVEL`, `COMIC`), chips de género, chips de idioma, un bloque `Top Stake` y un bloque `Most Read`. Las tarjetas de historias muestran título, autor, idioma, formato, rango de precios y señal de lectura. La campana lista notificaciones accionables, las marca como leídas y dirige cada una a la pantalla a la que pertenece; las entradas individuales pueden descartarse.

**Biblioteca** guarda las obras guardadas y la lectura en curso, y es el lugar donde se muestran las confirmaciones de desbloqueo y de apuesta.

**Página de historia** presenta portada, sinopsis, lista de capítulos, precio de desbloqueo por capítulo, guardar/seguir, `Apply as translator`, `Unlock`, `Stake`, `Report` y, en las ediciones traducidas, `Report a translation problem`.

**Lector** presenta el capítulo, la navegación de capítulos, los controles de tamaño de fuente `A−` y `A+`, y una sola fila de acciones bajo la navegación de capítulos: `Unlock now · x INK`, `Top up INK`, `Tip`, `Stake`, `Report`, y `Highlight & report a translation error`. La supresión de copiado y la marca de agua por sesión están siempre activas.

**Monedero** se describe en la sección 3.7.

Los capítulos gratuitos se pueden leer sin ningún saldo. Un capítulo bloqueado muestra su precio y se desbloquea de inmediato cuando el saldo es suficiente, u ofrece una recarga cuando no lo es. El progreso de lectura, el tamaño de fuente, el interlineado, el fondo y el modo de página se guardan por cuenta y se sincronizan entre dispositivos.

### 3.3 Estudio del autor

El Estudio del autor tiene cuatro pestañas: **Resumen**, **Obras**, **Traducción** y **NFT**. No hay distintivo numérico en las pestañas; los contadores viven dentro de cada pestaña.

Crear una obra recoge formato, género, una portada 2:3, el idioma original, la sinopsis y el contenido, y publica con una sola acción: `Publish & lock 1,000 INK (90 days)`. El depósito se toma del saldo disponible del autor; no es una comisión y se devuelve íntegro tras 90 días limpios.

Editar una obra cubre metadatos, selección de capítulos, precio de desbloqueo y el idioma original. El idioma original queda bloqueado después de la publicación porque los certificados, las traducciones y los repartos de ingresos dependen de él.

La escritura de capítulos admite borradores que sobreviven a la navegación, contadores de palabras, publicación programada y envío. Cada capítulo pasa por el validador de contenido, que rechaza claves de audio, cuerpos vacíos, páginas de cómic mal formadas y cargas prohibidas.

La pestaña Traducción lista las ofertas de contratación creadas por esta cuenta, con un filtro por obra, y expone la lista de candidatos, el informe de evaluación y las dos acciones de contrato descritas en la sección 3.4.

### 3.4 Mercado de traducción

Un autor abre una oferta de contratación para una de sus propias obras. La oferta declara la obra, el idioma fuente leído de la obra, el idioma destino, el precio de desbloqueo esperado, el capítulo usado como prueba, y el reparto de ingresos ofrecido al traductor en pasos de 1 punto del 10% al 80%. El 10% de la plataforma es fijo y no forma parte de la negociación.

El reparto puede editarse mientras ningún traductor haya sido contratado formalmente. Una vez seleccionado un traductor, el reparto queda bloqueado para esa edición de idioma.

Un traductor se presenta enviando el capítulo de prueba junto con un **depósito de 200 INK**. La elegibilidad requiere un certificado de traductor `ACTIVE` para el par ordenado exacto, y el autor de la obra no puede presentarse a traducirla. Las solicitudes esperan en una cola durante **30 días**; salir de la cola o dejarla expirar reembolsa los 200 INK completos. Retirarse antes de que se abra una sesión siempre está disponible.

Cuando el autor abre una sesión de evaluación, los 200 INK del candidato seleccionado se convierten en la base del pool de sesión descrito en la sección 6.3. El autor ve, por candidato: la mediana agregada de puntuaciones, la decisión de consenso (`Pass`, `Needs revision`, `Fail`), el recuento de revisiones válidas y el resultado de la muestra del candidato —**no** el texto de los comentarios en la lengua materna de los revisores, porque el autor por definición no lee ese idioma—. El autor entonces selecciona un traductor, que queda comprometido contra los 200 INK ya retenidos; no se toma ninguna cantidad adicional en la selección.

Seleccionar un traductor compromete exactamente los 200 INK ya retenidos; el autor no paga nada extra en la selección. Un candidato que haya esperado más de 30 días deja una marca en la obra para que el autor pueda abrir una nueva oferta de contratación.

Después de firmar, el autor puede **advertir** a un traductor, lo que entrega un aviso a la pestaña de responsabilidades del traductor, o **rescindir el contrato**. Si se confirma un segundo informe de calidad contra la misma traducción, solo queda disponible la rescisión.

Abrir una traducción a la venta requiere un contrato activo con un reparto publicado. A un capítulo traducido cuya edición no tiene contrato ni reparto se le bloquea el desbloqueo con el estado `split_unset`. INKBAY nunca inventa un reparto predeterminado 60/30.

### 3.5 Centro de Revisión (evaluación de contratación)

El Centro de Revisión puntúa las traducciones candidatas de las ofertas de contratación. El acceso requiere un certificado de revisor para el idioma evaluado, que a su vez requiere un certificado de lengua materna activo para el mismo idioma.

Una sesión dura **10 días**. La identidad del candidato queda totalmente oculta a los revisores. Cada revisor deposita **2 INK** para unirse, y cada revisión enviada debe puntuar los cuatro criterios —**fidelidad, naturalidad, tratamiento y tono, sin traducción automática**— en una escala de 1 a 5, tomar una decisión coherente con la mediana de la sesión, y llevar un comentario de al menos 20 caracteres. Las revisiones que se alejen más de 1,25 puntos de la mediana de consenso son nulas. Las revisiones omitidas, descuidadas (no autenticadas o con puntuación de confianza inferior a 70) o no cooperativas pierden sus 2 INK a favor del pool.

El pool es **200 INK (la apuesta de solicitud del candidato) más 2 INK por revisor sentado**, y se distribuye entre los revisores válidos que coinciden con el consenso ponderados por nivel de revisor: Nivel 1 con 1.000‰ y Nivel 2 con 1.500‰. El Nivel 2 requiere una puntuación de confianza de al menos 90. Las partes se redondean hacia abajo al céntimo; el resto se registra como superávit de reconciliación (`RCN-RV-*`). El dinero nunca se acuña: una sesión sin revisiones válidas devuelve cada depósito y reembolsa al candidato.

La decisión del autor —contratar, revisar o rechazar— se toma a partir del informe agregado; los comentarios individuales quedan dentro del Centro.

### 3.6 Centro de Informes

El Centro de Informes alberga dos flujos distintos: **informes contra obras originales** e **informes contra traducciones**.

**Informes de obras originales.** El formulario de informe ofrece cuatro grupos de motivos derivados del origen de la obra. Toda obra puede informarse por **violación de la política de contenido** y, cuando el caso se confirma, el depósito en garantía del autor financia el pool de recompensas. Las obras presentadas como creación original añaden **copyright / copia no autorizada**; las obras cuya fuente web2 declarada sea falsificada añaden **fuente falsificada / suplantación**. La cuarta opción, **Otro (escrito a mano)**, exige que el informador escriba al menos 8 caracteres describiendo la violación; todos los informes `Other` contra una obra se fusionan en un único caso compartido de `Other reason`, y el texto escrito a mano se conserva por informador. Presentar cuesta un **depósito de 20 INK**, cobrado cuando el concejo del caso se completa.

**Informes de traducciones.** Un lector puede marcar un capítulo traducido específico por **calidad de traducción** o por **Otro (escrito a mano)** sin ningún depósito. Los informes contra la misma obra e idioma se fusionan en un caso de traducción. Una violación confirmada allí se dirige primero al traductor —que tiene **72 horas** para aceptar el hallazgo o apelarla con una revisión por panel— y solo después al autor, cuyas opciones son una advertencia que queda archivada, o la rescisión del contrato.

**Barrera de capacidad.** El Centro de Informes de un idioma se abre solo mientras al menos **20 moderadores posean certificados de un solo idioma ACTIVE en ese idioma**. Los informes presentados antes de eso esperan en una **cola de pendientes**: no se toma ningún depósito, la obra sigue visible y no hay caducidad. La activación ocurre automáticamente —en un nuevo envío, un cambio de listado, un cambio de certificación o un procesamiento programado— y la ventana de cobro de 30 días de cada informe en cola comienza simultáneamente. Los informadores cuyo saldo sea insuficiente en la activación reciben una **gracia de recarga de 14 días**; un puesto que aún no pueda pagar se anula y se excluye del umbral de cinco lectores, sin pérdida de dinero porque no se retenía ninguno.

**Gestión de casos.** Cinco lectores distintos en 30 días abren un caso, que después decide un concejo ciego (sección 6.5). Los moderadores solo ven casos de su idioma certificado, nunca un caso que ellos informaron, nunca un caso que involucre su propia obra o contrato, y siempre bajo un código anónimo. Los moderadores certificados pueden abrir el listado completo de informes del caso: cada envío, evidencia, alcance y marca de tiempo, cada uno etiquetado como `Anonymous #N` —las identidades de los informadores nunca se muestran, ni siquiera a los moderadores—.

Los estados son explícitos: `Collecting reports`, `Pending · center not open`, `Blind council · 24h per seat`, `Extended 48h · missing votes`, `Suspended · council could not conclude`, `Under appeal`, `Closed · violation`, `Closed · no violation`, `Removed · quorum not met`, `Violation confirmed · translator response`, `Appeal won · cleared`, y los estados de autor posteriores a la decisión (`Reminded · contract kept`, `Contract terminated`).

### 3.7 Monedero

El monedero tiene tres partes, siempre visibles juntas:

1. **Activos totales** — disponible más bloqueado, con un control mostrar/ocultar.
2. **Saldo disponible** — INK que se puede gastar ahora, con su equivalente en Pi y las acciones `＋ Top up INK` y `↗ Withdraw Pi to my wallet`.
3. **Saldo bloqueado** — el total de INK bloqueado, el número de elementos bloqueados y una acción `View details`.

Los INK bloqueados viven en cubos con nombre: `tip`, `translation_90d`, `story_deposit_90d`, `report_deposit_30d`, `appeal_100`, `stake_ink`, la apuesta de solicitud del traductor (`translator_pool`), los asientos de evaluación (`review_stake`) y el fondo de sesión (`review_pool`). Cada fila muestra su etiqueta, importe, fecha de desbloqueo y estado.

La recarga toma una cantidad de INK, muestra la conversión a Pi antes de confirmar y abona INK solo después de verificar el pago en Pi. El retiro convierte INK disponible a Pi al tipo fijo, cobra una comisión de red de **0.01 Pi** y envía al monedero vinculado.

El historial del libro mayor tiene dos filtros: cinco grupos de origen (todos; desbloqueo e invitación del 1%; propina y recarga/retiro; depósito, evaluación e informe; apuesta y retenciones de 90 días) y ocho estados (todos; disponible; bloqueado 90 días; pendiente de recarga de reconciliación; devuelto tras una violación; recuperado; completado; apostado). Cada fila muestra el tipo de transacción, la cantidad de INK con signo, la conversión a Pi, la región de saldo afectada, la marca de tiempo y el código de transacción. Tocar una fila explica el cálculo, la fuente de los INK reales, el hito de 90 días o 48 horas y el estado actual. Los importes se redondean hacia abajo a 0.01 INK. Los ingresos del autor y del traductor se registran directamente en el saldo bloqueado de 90 días y nunca reducen el saldo disponible.

### 3.8 Perfil y ajustes

El Perfil muestra identidad, insignias, certificados, ajustes de lectura, ajustes de notificaciones y cambio de cuenta. Los nombres para mostrar son únicos en toda la plataforma: guardar un nombre tomado se rechaza, sin distinguir mayúsculas y minúsculas.

La tarjeta de idioma está en Ajustes. Muestra el idioma de la interfaz actual, su nombre nativo, su nombre en inglés y si es una traducción completa o una traducción por IA, y ofrece `Choose language`.

**Los ajustes de idioma y el libro blanco son dos bloques separados.** Justo debajo de `My certificates` hay un bloque `About the platform`, encima de Ajustes, que contiene el botón `Whitepaper`; no forma parte de la tarjeta de idioma. Abre este documento en el idioma de la interfaz actual, con un aviso de que el texto en inglés es canónico. El botón está presente en los doce idiomas fijados y por sí solo nunca cambia el idioma de la interfaz.

Los ajustes de lectura cubren el fondo predeterminado (claro, sepia, oscuro), el tamaño de fuente, el interlineado, el modo de lectura (desplazamiento vertical o página a página) y la nota de la marca de agua anticopiado. Las notificaciones se controlan con un **interruptor maestro** (`Turn on notifications`, activado por defecto); cuando está activado, la campana de Explorar recoge nuevos lanzamientos de capítulos, avisos de hitos del autor, resultados de informes y apelaciones, y movimientos del saldo de INK, con un distintivo de no leídas (limitado a `9+`) y lectura y borrado por elemento. Vincular un código de invitación es una acción única: una vez vinculado, el campo y los accesos directos de comisiones se eliminan del Perfil.

### 3.9 Arquitectura del sistema

INKBAY se construye con seis servicios de responsabilidades estrechas.

- **Cliente.** Una aplicación Godot 4.5 (entregada en Summer Engine) proporciona cada pantalla descrita arriba, más la lectura sin conexión de capítulos ya desbloqueados. El cliente nunca decide un saldo; renderiza el estado del servidor.
- **API de catálogo y contenido.** Sirve obras, metadatos de capítulos, derechos de acceso y páginas de capítulos. Los cuerpos de los capítulos residen en almacenamiento de objetos detrás de un CDN; la API emite URLs firmadas de corta duración vinculadas a la cuenta y la sesión.
- **Servicio de libro mayor.** Un libro mayor de partida doble solo añadible. Cada operación es una transacción con una clave de idempotencia, y la suma de las entradas es siempre cero. No existe un endpoint que escriba un saldo directamente.
- **Pasarela de Pi.** Crea una referencia de depósito por cuenta, verifica los Pi entrantes contra ella, abona INK a 100 INK por Pi, encola los retiros, deduce la comisión de 0.01 Pi y registra el identificador de la transacción en la cadena.
- **Servicios de revisión.** El Mercado de traducción, el Centro de Revisión y el Centro de Informes, cada uno con sus propios depósitos, plazos, reglas de anonimato y registro de auditoría.
- **Trabajadores.** Los trabajos temporizados liberan ingresos de 90 días, liberan garantías de historias, abren y liquidan sesiones de evaluación de 10 días, ejecutan los turnos de concejo de 24 horas y el embudo de votación de 48 horas, hacen expirar las ventanas de apelación de 72 horas, activan las colas de pendientes cuando un idioma alcanza su censo, liquidan deudas de reconciliación y envían notificaciones.

En la versión de demostración entregada, el cliente funciona contra un almacén simulado con las mismas reglas; los saldos de demostración y los eventos simulados nunca involucran dinero real. La versión alojada reemplaza el almacén simulado por los servicios anteriores sin cambiar ninguna regla de este documento.

---

## 4. Las tres capas de idioma

El idioma es la fuente más común de confusión en un mercado de traducción, así que INKBAY lo separa en tres capas que nunca escriben entre sí.

### 4.1 Capa 1 — Idioma de la interfaz

El idioma de la interfaz es una propiedad del lector, no del contenido. Se almacena como `app_language`, su valor predeterminado es `en`, y cambia en el momento en que el lector elige otro idioma en el Perfil.

Doce idiomas están fijados y traducidos por completo: inglés, vietnamita, chino, japonés, coreano, español, francés, alemán, portugués, ruso, indonesio y tailandés. Cualquier otro idioma del catálogo mundial se ofrece mediante traducción por IA, tras un aviso explícito de que la terminología puede diferir del texto en inglés, con una ruta de un toque de vuelta al inglés y una alternativa por clave al inglés cuando falta una cadena.

El idioma de la interfaz cambia la navegación, los botones, las explicaciones, los temas de ayuda y este libro blanco. No cambia nada el idioma nativo del lector, sus certificados, los idiomas que puede traducir, ni el idioma de ninguna obra.

### 4.2 Capa 2 — Idiomas de certificación

La certificación es un conjunto de credenciales separadas y direccionales. Cada examen es gratuito, no paga nada, y tras un suspenso espera un enfriamiento en lugar de un pago.

**Certificado de lengua materna.** Demuestra que una cuenta puede leer y escribir un idioma como nativo. Doce preguntas en tres grupos ponderados, aprobado con 80, un mínimo de 90 segundos, y un enfriamiento de reintento de 72 horas. Aprobar desbloquea el examen de revisor y la insignia de revisor nativo para ese idioma.

**Certificado de traductor.** Se emite por par de idiomas ordenado —chino a vietnamita es un certificado distinto de vietnamita a chino—. Trece preguntas en tres grupos (`NOVEL` oficio ×5, `COMIC` oficio ×5, política ×3) ponderadas 35/35/30, aprobado con 80, y categorías críticas (dirección equivocada, identidad, conflicto de interés, acuñación) que suspenden el intento independientemente del total. Los estados son `NOT_STARTED`, `PENDING_REVIEW` y `ACTIVE`; una revisión pendiente bloquea un reintento.

**Certificado de revisor.** Requiere primero un certificado de lengua materna activo para el mismo idioma. Doce preguntas en tres grupos ponderados 30/40/30 —reglas de rúbrica, práctica de puntuación, veredictos de casos—, aprobado con 80, mínimo 90 segundos, enfriamiento de 72 horas. Desbloquea el Centro de Revisión solo para ese idioma.

**Certificado de moderador.** Doce preguntas en tres bloques —reglas de informes y ventanas (×5, 35%), depósitos y fondo 20/80 (×5, 35%), puntuación estructurada con rúbrica de expedientes (×2, 30%)— dentro de un límite de 45 minutos, aprobado con 80 con las preguntas críticas respetadas, mínimo 90 segundos, y un enfriamiento de 72 horas. **Un certificado de moderador cubre exactamente un idioma**, y ese idioma es el único en el que el titular puede ver o votar un caso. Los estados son `NONE`, `ACTIVE` y `PENDING_REVIEW`, con suspensión posible a través de las reglas de rango.

Ningún certificado se paga jamás con INK, y aprobar uno nunca paga INK. Los certificados habilitan responsabilidades; no son recompensas. El recuento de certificados de moderador ACTIVE por idioma es también el censo que decide si el Centro de Informes de ese idioma puede abrir (sección 3.6).

### 4.3 Capa 3 — Idiomas de las obras

Cada obra declara un **idioma original** en su creación. Ese valor es inmutable después de la publicación porque el precio de capítulos, los contratos de traducción, los certificados y los repartos de ingresos dependen de él.

Cada traducción declara exactamente un **idioma destino** y se convierte en su propia edición con sus propios capítulos y sus propios derechos de acceso. Una obra tiene por tanto una edición original y cero o más ediciones traducidas, y los lectores eligen qué edición leer.

La interfaz del lector muestra el idioma de la edición en la página de historia y en el lector, y los filtros de Explorar operan sobre el idioma de la edición, no sobre el idioma de la interfaz.

### 4.4 Reglas que mantienen las capas separadas

- Cambiar el idioma de la interfaz nunca cambia el idioma nativo, un certificado, un par de traducción ni el idioma de una obra.
- Un certificado nativo del idioma X no autoriza traducir desde X ni hacia X; solo lo hace el par ordenado exacto.
- Un certificado de traductor no autoriza revisar; un certificado nativo más un certificado de revisor sí.
- Un certificado de revisor no autoriza moderar; un certificado de moderador sí.
- Un certificado de moderador nunca otorga acceso a casos de un idioma distinto al suyo, y los certificados de pares de idiomas nunca cuentan para un censo.
- El idioma original de una obra no se puede editar después de la publicación, y el idioma destino de una traducción no se puede editar después de su primer desbloqueo de pago.
- Una traducción no puede venderse sin un contrato activo con un reparto publicado.

### 4.5 Los doce idiomas fijados

| Código | Idioma | Capa 1 | Capa 2 | Capa 3 |
|---|---|---|---|---|
| `en` | Inglés | Traducción completa de la interfaz | Exámenes de lengua materna, traductor, revisor y moderador | Idioma original y destino válido |
| `vi` | Vietnamita | Traducción completa de la interfaz | Exámenes de lengua materna, traductor, revisor y moderador | Idioma original y destino válido |
| `zh` | Chino | Traducción completa de la interfaz | Exámenes de lengua materna, traductor, revisor y moderador | Idioma original y destino válido |
| `ja` | Japonés | Traducción completa de la interfaz | Exámenes de lengua materna, traductor, revisor y moderador | Idioma original y destino válido |
| `ko` | Coreano | Traducción completa de la interfaz | Exámenes de lengua materna, traductor, revisor y moderador | Idioma original y destino válido |
| `es` | Español | Traducción completa de la interfaz | Exámenes de lengua materna, traductor, revisor y moderador | Idioma original y destino válido |
| `fr` | Francés | Traducción completa de la interfaz | Exámenes de lengua materna, traductor, revisor y moderador | Idioma original y destino válido |
| `de` | Alemán | Traducción completa de la interfaz | Exámenes de lengua materna, traductor, revisor y moderador | Idioma original y destino válido |
| `pt` | Portugués | Traducción completa de la interfaz | Exámenes de lengua materna, traductor, revisor y moderador | Idioma original y destino válido |
| `ru` | Ruso | Traducción completa de la interfaz | Exámenes de lengua materna, traductor, revisor y moderador | Idioma original y destino válido |
| `id` | Indonesio | Traducción completa de la interfaz | Exámenes de lengua materna, traductor, revisor y moderador | Idioma original y destino válido |
| `th` | Tailandés | Traducción completa de la interfaz | Exámenes de lengua materna, traductor, revisor y moderador | Idioma original y destino válido |

---

## 5. La economía: 100 INK = 1 Pi

### 5.1 Una unidad, un tipo de cambio

INK es la unidad de cuenta dentro de INKBAY. Su único precio es fijo: **100 INK = 1 Pi**, en ambas direcciones, sin diferencial y sin tasa flotante. Cada pantalla que muestra INK muestra también el equivalente en Pi a ese tipo, de modo que un lector siempre sabe cuánto cuesta un capítulo en Pi.

No hay segunda moneda. Sin créditos premium, sin token de plataforma, sin token de gobernanza, sin puntos que se conviertan en INK más adelante. Una sola unidad mantiene los precios legibles y hace el libro mayor auditable.

### 5.2 Creación y destrucción

INK tiene exactamente dos operaciones monetarias.

**Acuñación al depositar.** Un lector envía Pi a la dirección de liquidación con la referencia de la cuenta. Cuando la transferencia de Pi se confirma, la pasarela registra el ingreso de Pi en el libro mayor de reservas, abona 100 INK por Pi al saldo disponible del lector y mantiene el Pi recibido en la tesorería de liquidación.

**Quema al retirar.** Un lector solicita un retiro de INK disponible. El libro mayor carga al saldo del lector y abona a la cuenta de compensación de retiros, la pasarela envía Pi a 100 INK por Pi menos una comisión de red de **0.01 Pi**, y los INK se destruyen cuando la transferencia se confirma. La comisión se registra en Pi, nunca en INK recién creados.

Ejemplo: un lector deposita 5 Pi y recibe 500 INK. Más tarde retira 500 INK y recibe 4.99 Pi tras la comisión de 0.01 Pi. Los 500 INK ya no existen.

Ningún otro proceso crea INK. Ni certificados, ni referidos, ni staking, ni recompensas de moderación, ni promociones, ni reembolsos, ni compensaciones. Todo lo que paga a un participante mueve INK que ya está en el libro mayor.

### 5.3 Libro mayor y redondeo

El libro mayor es de partida doble y solo añadible. Cada transacción tiene una clave de idempotencia, un tipo, una marca de tiempo y un conjunto de entradas cuya suma es cero. Reintentar una solicitud con la misma clave nunca produce una segunda transacción. No hay ruta de código que actualice un saldo almacenado directamente.

Toda la aritmética monetaria usa importes de punto fijo con dos decimales. La división se redondea hacia abajo a **0.01 INK** a nivel de pool y de cada parte individual. El resto nunca se descarta ni se paga a la plataforma: se asienta en la cuenta de **Superávit de Reconciliación** con un código de caso de la forma `RCN-<case>` (las sesiones de evaluación usan `RCN-RV-*`). Cada reparto satisface por tanto `sum(shares) + surplus = pool`, y cada reparto reporta `balanced = true`.

De ello se siguen tres consecuencias. Primera, ningún participante puede recibir más de lo que contiene el pool. Segunda, la suma de todos los saldos más todos los pools más todas las cuentas de superávit es constante entre depósitos y retiros. Tercera, cualquier diferencia de redondeo es visible, nombrada y auditable en lugar de desaparecer.

### 5.4 Asignación de ingresos: 90% / 1% / 9%

Cada desbloqueo de capítulo de pago se divide con la misma regla.

| Destinatario | Parte del precio de desbloqueo | Notas |
|---|---|---|
| Lado creador (autor, y traductor cuando la edición es traducida) | **90%** | Obra original: el autor recibe el 90% completo. Traducción: autor y traductor dividen el 90% según el contrato publicado. |
| Programa de invitación | **1%** | Se paga solo cuando el comprador fue invitado y el desbloqueo es un desbloqueo de capítulo de pago. Extraído de la comisión de la plataforma. |
| Operaciones de la plataforma | **9%** | Infraestructura, liquidación de pagos, operaciones de revisión, soporte y reservas. |

La comisión bruta de la plataforma es del **10%**. La comisión del 1% por invitación se toma de ese 10%, así que el reparto es siempre 90 / 1 / 9 y nunca 90 / 1 / 10. Cuando no hay invitador, la plataforma recibe el 10% completo; el creador sigue recibiendo el 90%.

La asignación se aplica por desbloqueo, no por mes, no por nivel de autor y no por campaña. Un cambio a estos porcentajes es un cambio versionado de este documento y de los tipos de transacción del libro mayor.

### 5.5 Repartos de traducción

Una edición traducida tiene la misma comisión del 10% de la plataforma y el mismo 90% de lado creador. El 90% del creador se divide por el contrato que el autor publicó en la oferta de contratación.

| Parte del traductor | Parte del autor | Operaciones de la plataforma | Programa de invitación | Total lado creador |
|---|---|---|---|---|
| 10% | 80% | 9% | 1% | 90% |
| 30% | 60% | 9% | 1% | 90% |
| 50% | 40% | 9% | 1% | 90% |
| 80% | 10% | 9% | 1% | 90% |

La comisión bruta de la plataforma es siempre del 10%: 9% a operaciones más 1% al programa de invitación. Cuando el comprador no fue invitado, la plataforma conserva el 10% completo y el lado creador sigue recibiendo el 90%.

La parte del traductor se elige en pasos de 1 punto entre el 10% y el 80%. Es editable hasta que un traductor es contratado formalmente y queda bloqueada después. Si una edición no tiene contrato o no tiene reparto publicado, el desbloqueo se bloquea con `split_unset`; no existe un predeterminado implícito.

El redondeo hacia abajo por parte se aplica al traductor, a la parte de operaciones de la plataforma y a la comisión de invitación, y el autor recibe el resto para que todas las partes sumen exactamente el precio del capítulo. Esta es la razón por la que el importe del autor puede ser un céntimo mayor que un cálculo de porcentajes ingenuo.

### 5.6 Propinas

Una propina se paga desde INK disponible y se abona **al 100% al saldo disponible del destinatario**. Sin comisión de plataforma, sin comisión de invitación, sin bloqueo de 90 días y sin obligación de reembolso si la obra se declara después en violación. Las propinas son una transferencia directa de INK existentes entre el lector y el lado creador, registrada como transacción del libro mayor.

### 5.7 La retención de ingresos de 90 días

Los ingresos por desbloqueo se acreditan en el **saldo bloqueado de 90 días**, no en el saldo disponible. La retención existe por una razón: una violación encontrada dentro de la ventana de retención puede revertirse sin perseguir dinero que el autor ya ha retirado.

Después de 90 días sin una violación confirmada, el ingreso se libera íntegramente al saldo disponible. El ingreso bloqueado sigue siendo dinero del autor; aparece en los activos totales, es visible en el libro mayor y no puede gastarse, apostarse ni retirarse hasta su liberación.

La retención es por partida de ingreso, no por cuenta. Cada desbloqueo de capítulo produce su propia entrada fechada, así que las liberaciones ocurren de forma continua en lugar de en un evento anual.

### 5.8 El programa de invitación

Una cuenta puede compartir un código de invitación. Cuando un invitado desbloquea un capítulo de pago con INK disponible, el invitador gana **el 1% de ese precio de desbloqueo**, tomado de la comisión de la plataforma. La comisión se revisa durante **90 días** y se recupera si la obra se confirma después en violación.

Cada cuenta posee exactamente un código de invitación personal: **seis caracteres**, siempre con al menos una letra mayúscula, una letra minúscula y un dígito, único en la plataforma y sensible a mayúsculas. Una colisión regenera el código antes de almacenarlo. El vínculo se hace una vez, en el Perfil, y el campo se oculta entonces junto con los accesos directos de comisiones; un código nunca puede ser su propio invitador, y ningún código crea jamás INK.

La comisión se limita a los desbloqueos de capítulos de pago. Las propinas, los depósitos, las apuestas, las tasas de certificados (que son cero) y las recargas no generan comisión. El código de invitación queda fijado una vez establecido, y el historial de desbloqueos del invitado y la comisión acumulada son visibles en Wallet → Earn INK.

### 5.9 Ejemplos resueltos

**Obra original, 50 INK, lector invitado.** Autor 45.00 INK, plataforma 4.50 INK, invitador 0.50 INK. El importe del autor queda bloqueado 90 días; el importe del invitador se revisa durante 90 días.

**Obra traducida, 50 INK, parte del traductor 30%, lector invitado.** Traductor 15.00 INK, autor 30.00 INK, plataforma 4.50 INK, invitador 0.50 INK. El total de la plataforma es 5.00 INK, que es la comisión bruta del 10%.

**Redondeo, 10.01 INK, parte del traductor 33%.** Traductor floor(10.01 × 0.33) = 3.30 INK; plataforma floor(10.01 × 0.10) = 1.00 INK; autor 10.01 − 3.30 − 1.00 = 5.71 INK. El reparto está equilibrado y no se crea superávit porque el autor absorbe el resto.

**Depósito y retiro.** 5 Pi se depositan como 500 INK. Retirar los 500 INK completos devuelve 4.99 Pi tras la comisión de 0.01 Pi. Los activos totales del lector caen a cero y los 500 INK se queman.

### 5.10 Lo que INK no es

INK es una unidad de cuenta prepagada para contenido en INKBAY. No es un valor mobiliario, ni una acción, ni un derecho sobre ingresos de la plataforma, ni un token de gobernanza, ni un producto de inversión. No paga intereses ni rendimiento de staking. Su valor en Pi lo fija el producto, mientras que el valor de mercado del propio Pi está fuera del control de INKBAY. Mantener INK expone al titular a los mismos riesgos que mantener Pi, más el riesgo de que el servicio no esté disponible, esté restringido o se interrumpa en una jurisdicción.

INK se mueve entre cuentas solo por flujos documentados: desbloqueo, propina, depósito, retiro, garantía, reembolso, reparto, apelación, pool de evaluación y apuesta. No hay transferencia libre entre pares.

---

## 6. Depósitos, moderación, revisiones y la recuperación de 90 días

### 6.1 Garantía de historia: 1.000 INK por 90 días

Publicar una historia bloquea **1.000 INK** del saldo disponible del autor durante **90 días**. La garantía no es una comisión. Si no se confirma ninguna violación, vuelve íntegra al saldo disponible al final del período.

La garantía es por obra, no por cuenta. Publicar una segunda obra bloquea otros 1.000 INK. El bloqueo es visible en el monedero como un elemento `story_deposit_90d` con su fecha de creación, fecha de desbloqueo y estado.

Si la obra se confirma en violación, la garantía se pierde de inmediato —no hace falta que termine el plazo de 90 días— y se convierte en el pool descrito en la sección 6.6. Si el autor apela y pierde, el depósito de apelación de 100 INK se une al mismo pool.

### 6.2 Depósito de solicitud de traducción: 200 INK y una cola de 30 días

Solicitar traducir una obra requiere un certificado de traductor `ACTIVE` para el par ordenado exacto y un **depósito de 200 INK**. El depósito se mantiene en garantía mientras la solicitud espera.

La cola dura **30 días**. Salir de la cola o dejarla expirar reembolsa los 200 INK completos (la interfaz marca el puesto `Expired · 200 INK refunded`). Una vez que el autor abre una sesión de evaluación, los 200 INK se convierten en la base del pool de sesión y no se devuelven al solicitante; es el coste de que la obra sea evaluada por revisores certificados.

Seleccionar un traductor compromete exactamente los 200 INK ya retenidos; el autor no paga nada extra en la selección. Un candidato que haya esperado más de 30 días deja una marca en la obra para que el autor pueda abrir una nueva oferta de contratación.

### 6.3 Sesiones de evaluación: el pool (200 + 2N)

Una sesión sienta hasta doce revisores nativos del idioma de la muestra; cada revisor sentado bloquea **2 INK**. La sesión dura **10 días** desde la toma de asiento. Una revisión solo es válida si los cuatro criterios (fidelidad, naturalidad, tratamiento y tono, sin traducción automática) están puntuados de 1 a 5, la decisión del revisor coincide con la decisión implicada por la mediana de consenso, la puntuación compuesta está dentro de 1,25 de esa mediana, el comentario tiene al menos 20 caracteres, y el revisor está autenticado con una puntuación de confianza de al menos 70 y cooperó plenamente.

En la liquidación el pool es **200 + 2N INK** (N revisores sentados) y se distribuye entre los revisores válidos ponderado por nivel de revisor —**Nivel 1 con 1.000‰, Nivel 2 con 1.500‰** (el Nivel 2 requiere puntuación de confianza ≥ 90). Cinco revisores de Nivel 1 sobre una base de 200 INK ganan por tanto unos 40 INK cada uno. Los revisores cuyos envíos se omitan o sean inválidos pierden sus 2 INK a favor del pool; los revisores sentados que nunca envían también pierden. Las partes se redondean hacia abajo al céntimo y el resto va al superávit de reconciliación `RCN-RV-*`, manteniendo `paid + remainder = pool`.

El autor solo recibe números agregados —medianas por criterio, decisión de consenso, recuento de revisiones válidas—, nunca el texto de los comentarios.

### 6.4 Informes de lectores: 20 INK, cinco lectores y la barrera del censo

Un informe de lector contra una obra original cuesta un **depósito de 20 INK** y nombra uno de cuatro grupos de motivos: violación de la política de contenido, copyright / copia no autorizada (creaciones originales), fuente falsificada / suplantación (fuentes web2 declaradas), o `Other`, donde el informador escribe el motivo él mismo en al menos 8 caracteres. Todos los informes `Other` sobre una obra se fusionan en un único caso; el texto libre se conserva por informador dentro de él.

Un informe individual no abre un caso. Deben cumplirse dos barreras a la vez:

1. **Umbral.** **Cinco lectores distintos** deben informar la misma obra dentro de **30 días** desde la apertura de la ventana del caso. Por debajo de cinco cuando la ventana se cierra, cada depósito se reembolsa íntegramente y el caso expira.
2. **Censo.** El idioma del caso debe tener **al menos 20 certificados de moderador de un solo idioma ACTIVE**. Si no los tiene, el caso queda en la **cola de pendientes**: no se cobran depósitos, no se aplica nada a la obra, y no hay espera máxima. Cuando se alcanza el censo, el centro se activa —en el siguiente envío, cambio de listado, cambio de certificación o barrido programado—, la ventana de cada informador en cola comienza a la vez, y los depósitos de 20 INK se bloquean entonces. Un informador cuyo saldo sea insuficiente tiene **14 días** para recargar; un puesto que aún no pueda financiarse se anula y se retira del recuento de cinco lectores.

Una vez superadas ambas barreras, el caso entra en el concejo ciego.

### 6.5 El concejo ciego

Un caso lo decide un concejo ensamblado a ciegas desde el pool certificado de su idioma —la composición y las identidades se ocultan a los votantes— y dimensionado por los niveles de rango del pool:

| Regla | Valor |
|---|---|
| Asientos | floor(40% de Nivel 1) + floor(30% de Nivel 2) + floor(10% de Nivel 3) |
| Alternativa | floor(60% de Nivel 1) cuando no existen moderadores de Nivel 2 ni Nivel 3 |
| Redondeo | siempre estricto hacia abajo — un pool fino puede sentar menos de lo esperado, nunca se rellena |
| Origen de los asientos | la escalera de promoción por rango de la sección 8.5, no la nota del examen de certificación |
| Turno | cada asiento debe votar dentro de **24 horas** ("My shift") |
| Asiento retrasado | el caso se reasigna, hasta **3 reasignaciones por caso** |
| Penalización por ausencia | el asiento perdido se suspende **7 días** por incidencia, tope acumulado **30 días** |

Un caso puede concluir antes cuando **el 100% de los votos de los asientos sentados han entrado**; una conclusión alternativa necesita al menos **2/3 de los asientos participando** y al menos **60% de los votos emitidos válidos**. En caso contrario se aplica la regla del embudo: **al menos 10 votos válidos dentro de 48 horas**, una **extensión automática de 48 horas** cuando faltan votos, conservando los votos ya emitidos.

| Resultado | Regla |
|---|---|
| Consenso | Los votos que coinciden con el veredicto final lo deciden; un acuerdo de Nivel 1 del 90%+ puede cerrar antes. |
| Menos de 10 votos tras la extensión | el caso se retira; todos los depósitos de informadores y todas las apuestas de moderadores se reembolsan íntegros; no se aplica nada a la obra. |
| El concejo no puede concluir tras 3 reasignaciones | el caso se suspende con los depósitos reembolsados; puede volver a informarse tras 30 días. |
| Empate | se resuelve conservadoramente como `NO_VIOLATION`; un caso nunca queda colgando. |

Los moderadores votan solo en su idioma certificado, nunca en un caso que ellos informaron, y siempre bajo un código anónimo. Un voto válido devuelve su apuesta de **5 INK**; un voto en el bando perdedor de una violación confirmada la pierde a favor del pool.

### 6.6 El reparto de la violación: 20% / 80%

Cuando una violación se confirma, el pool es la suma de lo que la parte perdedora realmente perdió:

- la garantía de historia de **1.000 INK** perdida (tomada incluso si el plazo de 90 días no ha terminado);
- el depósito de apelación de **100 INK**, si se presentó una apelación y se perdió;
- **20 INK** de cada informador cuya participación estuvo en el bando equivocado del veredicto;
- **5 INK** de cada moderador cuyo voto estuvo en el bando equivocado.

De ese pool:

- El **20%** va a los lectores cuyos informes fueron correctos, repartido a partes iguales; cada uno recibe además su propio depósito de **20 INK** de vuelta.
- El **80%** va a los moderadores cuyos votos coincidieron con el veredicto, ponderado por su nivel de rango —**Nivel 1 = 1.000‰, Nivel 2 = 1.250‰, Nivel 3 = 1.500‰**; cada uno recibe además su apuesta de **5 INK** de vuelta.

Las partes se calculan en céntimos enteros con división hacia abajo; el resto se asienta en el superávit de reconciliación con un código de caso como `RCN-<case>`, de modo que `paid + surplus = pool` y ninguna recompensa se acuña jamás. Si la apelación prospera en cambio (`CLEAN`), no se toma nada del dinero del autor: el **100%** de los depósitos de informadores y de las apuestas perdidas fluye a los votos correctos con las mismas ponderaciones por nivel. Los lectores que pagaron por la obra se reembolsan aparte según la sección 6.8 —íntegros dentro de la retención de 90 días, proporcionalmente después; su reembolso no se toma de la parte del 20% de informadores.

**Ejemplo resuelto.** Pool = 1.000 + 100 = 1.100 INK. Cinco informadores correctos comparten 220 INK, o 44.00 INK cada uno, más sus depósitos de 20 INK. Seis moderadores correctos —tres de Nivel 1, dos de Nivel 2, uno de Nivel 3— comparten 880 INK con pesos de 3.000 + 2.500 + 1.500 = 7.000 unidades de ‰. Una unidad de peso es 125.714…, así que el Nivel 1 recibe 125.71 INK, el Nivel 2 157.14 INK y el Nivel 3 188.57 INK. El total distribuido es 879.98 INK y 0.02 INK se registra como superávit de reconciliación.

### 6.7 Apelaciones: 100 INK y 72 horas

Cuando el Nivel 1 acepta una violación, el autor recibe el expediente completo del caso y puede apelar dentro de **72 horas** depositando **100 INK**. No presentar apelación dentro de la ventana confirma la violación y liquida el fondo.

Una apelación se dirige a un panel que no votó en el caso original —revisores de nivel superior donde el idioma los tenga, en caso contrario un panel sorteado al azar de moderadores certificados que se abstuvieron—. Ganar la apelación reembolsa los 100 INK y revierte la violación; el caso se liquida como `CLEAN` según la sección 6.6. Perderla pierde los 100 INK a favor del pool de reparto y confirma el resultado original.

El autor puede ver la ruta de aceptación o rechazo y la conclusión final en el registro de apelaciones de la obra. Los lectores informadores pueden ver que se presentó una apelación, su etapa de enrutamiento y el resultado final.

### 6.8 La recuperación de 90 días

La retención de 90 días sobre los ingresos por desbloqueo existe para que una violación pueda revertirse sin perseguir dinero ya retirado.

**Violación encontrada dentro de 90 días.** La liberación se cancela, el ingreso relevante se recupera, y cada lector que pagó por la edición afectada recibe exactamente los INK que pagó en su saldo disponible, registrados como `TRANSLATION_CLAWED_BACK`. Se usa primero el ingreso bloqueado restante del autor; si es insuficiente, se aplica el orden de recuperación de la sección 6.9.

**Violación encontrada después de 90 días.** El contenido se retira de inmediato. Los reembolsos se pagan con los fondos realmente recuperados para esa edición, `S`, proporcionalmente a lo que cada lector pagó, `Rᵢ`, frente al total pagado por todos los lectores de esa edición, `T`: `floor(S × Rᵢ / T)`, redondeado hacia abajo a 0.01 INK. Cualquier déficit se registra como deuda contra la cuenta infractora con el estado `awaiting reconciliation top-up`, y se paga automáticamente a medida que se recuperan más INK de esa cuenta. La deuda es visible para los lectores afectados en el bloque de reconciliación del monedero.

Ningún lector recibe jamás pago en INK recién creados. Si el pool recuperado no puede cubrir cada reembolso hoy, el resto es una obligación nombrada y rastreada, no una promesa.

### 6.9 Orden de recuperación y deuda de reconciliación

Cuando hay que cobrar la garantía de 1.000 INK de un autor, reembolsos o multas, INKBAY toma valor en un orden fijo:

1. El saldo disponible de la cuenta.
2. El ingreso aún bloqueado en la retención de 90 días.
3. Una deuda de reconciliación registrada contra la cuenta.
4. La reserva de operaciones, solo para la porción que lo anterior no cubra.

La deuda de reconciliación no es perdón ni dinero nuevo: es una obligación liquidada con ingresos futuros. Cada entrada lleva el código del caso, el importe, el motivo y el estado. El monedero muestra el total pendiente en el bloque `Awaiting reconciliation top-up`.

### 6.10 Conflictos de interés y colusión

- Una cuenta con insignia de Autor o Traductor no puede moderar ni revisar casos; los rangos existentes se pausan automáticamente mientras un rol en conflicto está activo.
- Un autor no puede informar, moderar, revisar ni apostar en su propia obra.
- Un traductor con contrato para una obra no puede moderar ni apostar en esa obra.
- Un informador no puede votar en el caso que él informó.
- Moderadores y revisores aparecen solo como códigos anónimos; el listado completo de informes es visible para los moderadores certificados únicamente como entradas `Anonymous #N` —las identidades de las cuentas informadoras nunca se muestran en él—.
- Los depósitos hacen cara la colusión: un voto equivocado pierde INK reales, y una violación confirmada redistribuye la apuesta del perdedor entre los participantes correctos.
- Los roles siempre siguen a la cuenta conectada, nunca a una vista simulada dentro de un chat o una pantalla de vista previa.

---

## 7. Apuestas de INK, Boost Score y NFT

### 7.1 Propósito

El staking es una señal de descubrimiento. Un lector que cree que una obra merece atención puede bloquear INK detrás de ella por un plazo elegido, y el Boost Score de la obra sube. El staking no es un contrato de inversión: no paga intereses, ni dividendos, ni parte de ingresos, y nunca crea INK.

### 7.2 Mecánica

Los INK apostados pasan del saldo disponible al cubo `stake_ink` con una fecha de vencimiento. Los plazos van de 1 a 180 días. En el vencimiento, el principal vuelve **al 100%** al saldo disponible. No se ofrece retirada anticipada; el plazo es el compromiso.

La elegibilidad de apuesta sigue a la cuenta conectada. Los autores no pueden apostar en sus propias obras, y los traductores con contrato no pueden apostar en las obras que traducen. Cuando un autor abre su propia página de historia, la acción de apuesta está deshabilitada con la explicación de que la autoapuesta se excluye para mantener honesta la tabla de Stake; un traductor ve un aviso equivalente.

### 7.3 Multiplicadores de plazo

| Plazo | Multiplicador |
|---|---|
| Menos de 60 días | 1.0× |
| 60 a 89 días | 1.5× |
| 90 a 179 días | 2.0× |
| 180 días o más | 3.0× |

### 7.4 Boost Score

`Boost Score = staked INK × term multiplier`. La puntuación es solo una entrada de clasificación. No es un saldo, no es un token, no es transferible y no es canjeable. Explorar muestra un bloque `Top Stake` y una tabla de apuestas completa, donde cada fila muestra puesto, INK apostados, multiplicador, Boost Score y actividad de lectura, de modo que una apuesta grande no pueda superar en silencio a una obra realmente leída sin que los números sean visibles.

Ejemplo: 5.000 INK apostados durante 120 días producen 5.000 × 2.0 = 10.000 de Boost Score y devuelven 5.000 INK al vencimiento.

### 7.5 Reglas que mantienen el staking honesto

- Solo se pueden apostar INK disponibles; los ingresos bloqueados, las garantías y los depósitos no.
- Los mismos INK no pueden respaldar dos obras a la vez.
- El staking no otorga derechos de lectura, poder de moderación ni derechos de traducción.
- Un veredicto de violación no confisca la apuesta, porque la apuesta no es una garantía de calidad; solo deja de contar para la tabla si la obra se retira.
- El Boost Score decae a cero en el vencimiento, cuando el principal se devuelve.

### 7.6 Estado de los NFT

Los NFT se muestran en el producto como una tarjeta de estado marcada **En desarrollo**. No hay acción de acuñación, ni acción de compra, ni acción de venta, ni emisión de INK asociada a los NFT hoy.

El diseño previsto, que aún no está en marcha, es que el progreso del Boost Score de una obra habilite el derecho a comprar un NFT de esa obra. La compra se liquidaría en INK, no acuñaría INK, no prometería ingresos, valor de reventa ni beneficio, y sería opcional. Cualquier implementación futura se publicará como una nueva versión de este documento antes de habilitarse, con su contrato, custodia y análisis jurisdiccional.

---

## 8. Roles, insignias y certificados

### 8.1 Lector

Un lector no necesita certificado. La insignia de lector registra capítulos leídos y la racha de lectura actual, y se desbloquea del propio historial de lectura de la cuenta. Leer es gratis donde el autor fijó el precio en cero, y los capítulos de pago requieren un derecho de acceso comprado con INK disponible.

### 8.2 Autor

La insignia de autor registra cuántas obras están publicadas y cuánto depósito en garantía se mantiene actualmente, a 1.000 INK por obra. Publicar requiere una cuenta válida vinculada a Pi, un expediente de obra completo y la garantía. Los autores gestionan sus propias obras y las traducciones de sus propias obras, y pueden apelar una violación confirmada una vez por caso.

### 8.3 Traductor

La insignia de traductor registra el número de pares de idiomas con certificado `ACTIVE`. Un traductor solo puede presentarse a pares para los que está certificado, no puede presentarse a su propia obra, y no puede traducir una obra que ya tiene contratada a un segundo idioma sin un contrato aparte.

### 8.4 Revisor

Revisar traducciones candidatas requiere tres cosas a la vez: un **certificado de lengua materna** activo para el idioma evaluado, un **certificado de revisor** activo para ese idioma, y condición de revisor (puntuación de confianza ≥ 70; la ponderación de pago de Nivel 2 necesita ≥ 90). Los revisores nunca ven la identidad del candidato, y los autores nunca ven los comentarios de los revisores.

### 8.5 Moderador

Un moderador posee un certificado en **exactamente un idioma** y solo puede ver casos en él. La moderación es trabajo por turnos: los casos llegan a través del concejo ciego, cada asiento lleva un plazo de 24 horas, y el **nivel de rango** de un moderador —Nivel 1 Aprendiz, Nivel 2 Confiable, Nivel 3 Élite— se gana a partir del registro de decisiones, no de la nota del examen.

| Regla | Valor |
|---|---|
| Ventana móvil | los últimos 15 casos decididos |
| Nivel 1 → Nivel 2 | ≥ 15 casos, ≥ 80% de acuerdo con los veredictos finales, ≥ 80% de precisión móvil, ≥ 90% de votos puntuales |
| Nivel 2 → Nivel 3 | ≥ 35 casos totales con ≥ 15 decididos en Nivel 2, ≥ 88% de acuerdo, ≥ 86% de precisión móvil, ≥ 95% de votos puntuales |
| Descenso desde Nivel 3 | precisión móvil por debajo del 82% o acuerdo global por debajo del 84% (mínimo 10 casos en el nivel) |
| Descenso desde Nivel 2 | precisión móvil por debajo del 75% o acuerdo global por debajo del 76% (mínimo 10 casos en el nivel) |
| Reintento tras descenso | 7 días |
| Períodos de silencio | 14 días tras una violación de reglas, 30 días tras un descenso, antes de volver a ascender |
| Pausa automática | 24 horas cuando se incumplen repetidamente los plazos de turno |

Las ponderaciones de nivel (1.000 / 1.250 / 1.500‰) dimensionan el reparto de recompensas de la sección 6.6 y la composición del concejo de la sección 6.5. Los conflictos de interés pausan los rangos automáticamente: poseer una insignia de Autor o Traductor bloquea las obligaciones de moderación hasta que el rol se despeje.

### 8.6 Parámetros de los exámenes

| Credencial | Estructura | Aprobado | Reglas especiales |
|---|---|---|---|
| Lengua materna | 12 preguntas / 3 grupos ponderados | 80 | mínimo 90 s; enfriamiento de reintento de 72 h; desbloquea el examen de revisor |
| Traductor (por par ordenado) | 13 preguntas: NOVEL ×5, COMIC ×5, política ×3; pesos 35/35/30; 7/7/10 puntos | 80 | las categorías críticas (dirección, identidad, conflicto de interés, acuñación) suspenden independientemente del total; estados `NOT_STARTED`, `PENDING_REVIEW`, `ACTIVE` |
| Revisor | 12 preguntas: 3/5/4; pesos 30/40/30 | 80 | requiere el certificado nativo del mismo idioma; mínimo 90 s; enfriamiento de 72 h |
| Moderador | 12 preguntas: reglas ×5, economía ×5, rúbrica ×2; pesos 35/35/30; 7/7/15 puntos; límite de 45 minutos | 80 | preguntas críticas respetadas; mínimo 90 s; enfriamiento de 72 h; **un idioma por certificado**; censo para la barrera de idioma |

Cada examen es gratuito. Ningún examen paga INK, y ningún examen puede comprarse. Un intento fallido espera su enfriamiento en lugar de un pago.

### 8.7 Separación de insignias y roles

Las insignias describen actividad; los certificados describen competencia verificada; los niveles describen fiabilidad de revisión. Son tres sistemas distintos y ninguno puede comprarse. Poseer una insignia de Autor no convierte a una cuenta en moderadora, poseer el rango de moderación Nivel 3 no la convierte en revisora, y poseer un certificado de traductor no autoriza revisar.

---

## 9. Hoja de ruta

La hoja de ruta está escrita como etapas verificables en lugar de listas de funciones. Cada etapa nombra lo que debe ser cierto antes de que empiece la siguiente.

### Etapa 0 — Fundamentos (completa en el cliente de demostración)

Modelo de contenido para `NOVEL` y `COMIC`; precios de capítulos; monedero con regiones disponible y bloqueada; libro mayor de partida doble con claves de idempotencia; conversión fija 100 INK = 1 Pi; interfaz en doce idiomas; perfil, ajustes y este libro blanco.

**Terminado cuando:** cada cambio de saldo es una transacción equilibrada del libro mayor, los reintentos nunca duplican una transacción, y ninguna pantalla puede hacer que muestre un saldo que el libro mayor no contiene.

### Etapa 1 — Lectura (completa en el cliente de demostración)

Explorar, búsqueda, filtros, páginas de historia, lector de capítulos, biblioteca, progreso de lectura, ajustes de fuente y diseño, marcas de agua y supresión de copiado, ediciones traducidas con sus propios derechos de acceso.

**Terminado cuando:** un lector puede pasar de Explorar a un capítulo de pago, desbloquearlo, leerlo sin conexión tras desbloquearlo, y ver el mismo progreso en un segundo dispositivo.

### Etapa 2 — Economía (completa en el cliente de demostración, pendiente de liquidación alojada)

Garantía de historia, depósitos de solicitud de traducción, retención de ingresos de 90 días, asignación 90 / 1 / 9, repartos de traducción, propinas, comisión de invitación, depósito de apelación, pools de evaluación y reparto de violación.

**Terminado cuando:** un año simulado de desbloqueos, reembolsos, recuperaciones, repartos y redondeos produce un libro mayor que cuadra al céntimo contra un archivo de reconciliación independiente.

### Etapa 3 — Revisión y confianza (en gran parte completa en el cliente de demostración)

Centro de Informes con la barrera de censo de 20 moderadores, cola de pendientes, concejo ciego con turnos de 24 horas y el embudo de votación de 48 horas, liquidación ponderada por nivel, apelaciones, el flujo de informes de traducción con el paso de respuesta del traductor de 72 horas, el Centro de Revisión con sesiones anónimas de 10 días, la escalera de rango de moderadores, la advertencia al autor y la rescisión de contrato, y un registro de auditoría para cada acción privilegiada.

**Terminado cuando:** un caso de violación completo —informe, activación por censo, quórum, votos, veredicto, apelación, reembolso, reparto y reconciliación— pueda ejecutarse de principio a fin en la interfaz y reconstruirse solo desde el registro de auditoría.

### Etapa 4 — V1 pública (alojada)

Liquidación real de Pi con depósitos verificados y retiros encolados, KYC para retirar, API y almacenamiento de contenido alojados, entrega por CDN con enlaces firmados, notificaciones push, paneles operativos, copias de seguridad y recuperación a un punto en el tiempo, términos y política de privacidad publicados, revisión jurisdiccional del modelo de INK.

**Terminado cuando:** un lector pueda depositar Pi, desbloquear un capítulo y leerlo, y un autor pueda retirar ingresos liberados, cuadrando cada paso contra la tesorería de Pi y el extracto del banco o exchange.

### Etapa 5 — Escala

Separación del servicio de búsqueda, réplicas de lectura, caché de borde para capítulos populares, partición de registros de acceso, pagos por lotes, control de calidad de idiomas ampliado, dotación de moderación por idioma (la barrera de censo hace visibles por diseño los idiomas con poca dotación), y el programa de NFT solo si la revisión legal y de producto de la sección 7.6 está completa.

**Terminado cuando:** la plataforma mantenga sus objetivos de latencia y reconciliación bajo carga sostenida, en cada idioma fijado, sin añadir una sola vía nueva de emisión de INK.

---

## 10. Seguridad, cumplimiento y riesgo

### 10.1 Integridad del libro mayor

Los saldos se derivan de un libro mayor solo añadible, nunca se almacenan como un número mutable. Cada operación lleva una clave de idempotencia, y la base de datos rechaza cualquier transacción cuyas entradas no sumen cero. Los retiros se encolan, se firman y se reconcilian contra la tesorería de Pi. La reconciliación diaria compara totales del libro mayor, totales de la tesorería y extractos de la pasarela; una divergencia avisa a un operador y congela los retiros hasta resolverla.

### 10.2 Custodia y liquidación de Pi

Los depósitos requieren una transferencia en cadena confirmada que coincida con la referencia de la cuenta. Los retiros requieren un destino verificado, una solicitud firmada y, por encima de un umbral, una segunda aprobación. La comisión de 0.01 Pi cubre el coste de red y se registra en Pi. INKBAY no presta, reinvierte ni invierte el Pi de los clientes; la tesorería lo mantiene para respaldar los INK pendientes uno a uno al tipo fijo.

### 10.3 Protección del contenido

Los capítulos se entregan página a página mediante enlaces firmados de corta duración vinculados a la cuenta y la sesión del lector. La supresión de copiado, las marcas de agua por sesión y los registros de acceso admiten el rastreo forense de copias filtradas. Los derechos de acceso se comprueban en el servidor para cada página, así que ocultar un control del cliente nunca otorga acceso.

### 10.4 Integridad de la moderación

Las identidades de moderadores y revisores están enmascaradas; incluso el listado de informes visible para el moderador solo expone etiquetas `Anonymous #N`. Los concejos son ciegos: la composición se oculta mientras los votos están abiertos, y los asientos se reasignan automáticamente cuando se incumplen los turnos. Los depósitos hacen costoso el voto falso. Autores, traductores e informadores quedan excluidos de los casos en los que tienen interés. Cada veredicto, voto, extensión, reevaluación, retirada y apelación se escribe en un registro de auditoría que no pueden editar las personas que describe.

### 10.5 Riesgos económicos

- **Riesgo del tipo de cambio.** El anclaje 100 INK = 1 Pi es una regla de producto, no un precio de mercado. Si el propio Pi pierde valor, INK pierde el mismo valor.
- **Riesgo de liquidez.** Los retiros dependen de la tesorería y de las condiciones de la red Pi. Las colas pueden alargarse durante la congestión.
- **Déficit de reembolsos.** Una violación tardía puede exceder los fondos aún recuperables. El déficit se convierte en deuda rastreada, no en dinero instantáneo.
- **Concentración.** Un pequeño número de apostantes grandes puede dominar la tabla de Boost; por eso la tabla publica los INK apostados brutos y la actividad de lectura junto a la puntuación.
- **Riesgo de demanda.** Si los lectores no desbloquean capítulos, los creadores no ganan nada. No hay subsidio que oculte esto.
- **Riesgo de censo.** Un idioma con menos de 20 moderadores certificados acumula casos pendientes en lugar de decidirlos. El retraso es visible por diseño; la captación es la única palanca.

### 10.6 Riesgos de idioma y de IA

La traducción por IA de la interfaz puede traducir mal la terminología, y por eso los doce idiomas fijados están traducidos por completo, los idiomas de IA llevan un aviso, las claves faltantes caen al inglés, y este libro blanco declara que el texto en inglés prevalece. La traducción automática de contenido se penaliza explícitamente en la puntuación de traductores y revisores; no es un sustituto de un traductor certificado.

### 10.7 Riesgo regulatorio y de plataforma

El modelo de INK puede recibir un trato distinto según la jurisdicción, y el propio Pi está sujeto a su propia posición regulatoria. INKBAY por tanto: mantiene INK no transferible fuera de los flujos documentados, no paga rendimiento, no vende ningún token, no publica expectativas de beneficio, exige KYC para retirar, conserva registros para auditoría, y revisa cada mercado antes del lanzamiento. La distribución móvil puede requerir reglas de compra dentro de la aplicación distintas de la liquidación directa en Pi; los precios por canal se publicarán aparte donde sea necesario.

### 10.8 Riesgo operativo

La entrega de contenido, los webhooks de pago y los trabajos temporizados son puntos únicos de fallo si no se supervisan. INKBAY monitoriza la latencia p95, la tasa de fallos de webhooks, el retraso de trabajos y las divergencias de reconciliación; ejecuta copias de seguridad con recuperación a un punto en el tiempo; y ensaya la restauración del servicio desde copia. Un trabajo de liberación retrasado nunca cambia un importe, solo su momento.

### 10.9 Lo que INKBAY no promete

INKBAY no promete que INK se revalorice, que Pi mantenga su valor, que una obra genere ingresos, que una traducción sea seleccionada, que una apelación prospere o que un NFT tenga valor de reventa. Solo promete las reglas publicadas: un tipo fijo, un libro mayor equilibrado, depósitos reembolsables donde se indica, depósitos perdibles donde se indica, y plazos que se hacen cumplir.

---

## 11. Apéndice de parámetros

| Parámetro | Valor |
|---|---|
| Anclaje | 100 INK = 1 Pi |
| Comisión de retiro | 0.01 Pi |
| Redondeo | Hacia abajo a 0.01 INK; resto al Superávit de Reconciliación (`RCN-*`) |
| Parte del creador del desbloqueo | 90% |
| Comisión de invitación | 1% del precio de desbloqueo, de la comisión de la plataforma, revisión de 90 días |
| Parte de la plataforma | 9% neto, 10% bruto |
| Rango de parte del traductor | 10%–80% en pasos de 1 punto, bloqueado tras la contratación |
| Propina | 100% al destinatario, disponible de inmediato |
| Retención de ingresos | 90 días |
| Garantía de historia | 1.000 INK por obra, 90 días, perdida en violación incluso a mitad de plazo |
| Depósito de solicitud de traducción | 200 INK, cola de 30 días, reembolsable hasta que se abre una sesión |
| Depósito de revisión de evaluación | 2 INK por revisor sentado |
| Pool de evaluación | 200 + 2N INK para N revisores sentados |
| Sesión de evaluación | 10 días, anónima, hasta 12 revisores |
| Criterios de evaluación | Fidelidad, naturalidad, tratamiento y tono, sin traducción automática (1–5 cada uno, peso igual) |
| Comentario de evaluación | Al menos 20 caracteres |
| Desviación del consenso | 1,25 puntos de la mediana anulan una revisión |
| Suelo de confianza del revisor | 70 para votar; 90 para la ponderación de Nivel 2 |
| Ponderaciones de nivel de evaluación | 1.000‰ / 1.500‰ |
| Censo del centro de informes | ≥ 20 certificados de moderador de un solo idioma ACTIVE por idioma |
| Cola de pendientes | sin depósito retenido, sin caducidad, gracia de recarga de 14 días en la activación |
| Depósito del informe de lector | 20 INK |
| Motivos de informe | Política de contenido; copyright (obras originales); fuente falsificada (obras con fuente web2); Otro con ≥ 8 caracteres escritos a mano |
| Informes para abrir un caso | 5 lectores distintos en 30 días (tras la activación) |
| Apuesta del voto de moderador | 5 INK |
| Asientos del concejo | floor(40% / 30% / 10% por nivel de rango); alternativa floor(60% de Nivel 1) |
| Turno del concejo | 24 h por asiento, hasta 3 reasignaciones, suspensión de 7 días por ausencia (tope 30 días) |
| Conclusión anticipada | 100% de los votos de asientos sentados; alternativa ≥ 2/3 de asientos y ≥ 60% válidos |
| Embudo de votación | ≥ 10 votos válidos en 48 h, una extensión de 48 h, por debajo de eso el caso se retira con reembolsos íntegros |
| Bloqueo del concejo | suspendido, depósitos reembolsados, reinformable tras 30 días |
| Empate | se resuelve como `NO_VIOLATION` |
| Ponderaciones de nivel de moderador | 1.000 / 1.250 / 1.500‰ (basadas en rango) |
| Reparto de la violación | 20% informadores correctos, 80% moderadores correctos, de garantía + apelación + depósitos perdidos + apuestas perdidas |
| Apelación ganada | 100% de los depósitos de informadores y apuestas perdidas a los votos correctos |
| Depósito y ventana de apelación | 100 INK, 72 horas |
| Informe de traducción | sin depósito del lector; respuesta del traductor 72 h; acción del autor: advertir o rescindir |
| Multiplicadores de apuesta | 1.0× / 1.5× / 2.0× / 3.0× a 60 / 90 / 180 días; plazos de 1–180 días |
| Boost Score | INK apostados × multiplicador |
| Certificado de moderador | un idioma por certificado; 12 preguntas; enfriamiento de 72 h |
| Idiomas de la interfaz | 12 fijados, los demás traducidos por IA con alternativa en inglés |
| Formatos de contenido | `NOVEL`, `COMIC`; sin audio |

---

## 12. Glosario

**INK** — la unidad de cuenta dentro de INKBAY, fijada en 100 INK por Pi, creada solo por depósito y destruida solo por retiro.

**Pi** — la moneda externa usada para financiar depósitos de INK y para recibir retiros.

**Novel** — una obra en formato de texto hecha de bloques de texto ordenados.

**Comic** — una obra ilustrada hecha de imágenes de página ordenadas con capas de texto opcionales.

**Edición** — una versión en un idioma de una obra. La edición original y cada edición traducida tienen capítulos, precios y derechos de acceso separados.

**Derecho de acceso** — el permiso registrado de una cuenta para leer un capítulo específico de una edición específica.

**Depósito en garantía** — INK retenidos por el sistema en nombre de un participante durante un período y condición definidos, como la garantía de historia de 1.000 INK o el depósito de traducción de 200 INK.

**Cubo** — una región nombrada del saldo bloqueado, como `translation_90d`, `story_deposit_90d`, `review_stake` o `stake_ink`.

**Censo** — el recuento de certificados de moderador de un solo idioma ACTIVE de un idioma; 20 es la barrera a la que el Centro de Informes de ese idioma puede abrir casos.

**Cola de pendientes** — la etapa de retención de informes válidos en un idioma por debajo del censo: sin depósitos cobrados, sin caducidad, activada por el siguiente evento cualificado.

**Concejo ciego** — el panel de moderadores para un caso, sentado por nivel de rango sin revelar la composición, con cada asiento atado a un turno de 24 horas.

**Turno ("My shift")** — la ventana de votación de 24 horas de un asiento del concejo; perderla reasigna el asiento y lo suspende para la programación futura.

**Reparto** — la división publicada de la parte del creador de una edición traducida entre autor y traductor.

**`split_unset`** — el estado que bloquea el desbloqueo cuando una edición traducida no tiene contrato con un reparto publicado.

**Recuperación (clawback)** — la reversión de un pago liberado o bloqueado tras una violación confirmada, incluidos los reembolsos proporcionales cuando la retención ya ha expirado.

**Superávit de Reconciliación** — la cuenta que recibe los restos redondeados hacia abajo, etiquetada con un código de caso `RCN-` (`RCN-RV-` para sesiones de evaluación).

**Nivel de rango** — el nivel de fiabilidad de un moderador (Aprendiz, Confiable, Élite) ganado por la precisión y puntualidad de sus turnos; dimensiona los asientos del concejo y las ponderaciones de recompensa.

**Nivel de revisor** — el nivel equivalente en las sesiones de evaluación de contratación, derivado de la puntuación de confianza; pondera el pago (200 + 2N).

**Boost Score** — los INK apostados multiplicados por el multiplicador de plazo; solo una señal de clasificación.

**Revisor nativo** — una cuenta con un certificado de lengua materna más un certificado de revisor para el mismo idioma.

**Idioma fijado** — uno de los doce idiomas de interfaz traducidos por completo: `en`, `vi`, `zh`, `ja`, `ko`, `es`, `fr`, `de`, `pt`, `ru`, `id`, `th`.

---

*Este documento es la versión 2.0. Cada cambio a una tasa, depósito, plazo, umbral o asignación se publica como una nueva versión, con la fecha de efectos y los tipos de transacción del libro mayor que afecta.*
