# Informe de huecos — Gestión de turnos de la sociedad de anestesia

Comparación del código existente (E0–E9 + extras) con la especificación funcional. Estado revisado el 9-dic-2026, **antes** de aplicar los cambios de la fase 1.

## 1. Ya cumple

- Hospitales (centros) y servicios/quirófanos con necesidades de cobertura definidas una vez; activar/desactivar sin perder historial.
- Profesionales con categoría, competencias con caducidad, servicios autorizados y vínculo con usuario; historial de cambios por ficha.
- Cuadrantes con borrador/publicado/archivado, versiones, plantillas, copia entre periodos, exportación CSV, validación previa a publicar (sin cubrir, solapes, categoría/competencias, descansos, exceso de horas).
- Calendario día/semana/mes/agenda con huecos sin cubrir y lista de candidatos elegibles por categoría, competencias, hospital, disponibilidad, ausencias, solapes y descansos.
- Motor de reglas configurables con justificación de excepciones (fase 2 adelantada).
- Ausencias (vacaciones, permisos, bajas) con aprobación, aviso de turnos afectados y búsqueda de sustituto; disponibilidad por hospital y hora; vacantes y ofertas de sustitución (bolsa).
- Horas planificadas/realizadas e informes de horas y cobertura; tarifas por turno y por hora (fase 3 adelantada).
- Panel del administrador con indicadores y alertas; avisos dentro de la aplicación y por correo (recuperación de contraseña).
- Aislamiento por sociedad, MFA para perfiles de gestión, auditoría de cambios y eventos de seguridad, retención de datos.

## 2. Cumplía a medias (y qué se hace en esta entrega)

| Punto de la especificación | Situación previa | Cambio |
| --- | --- | --- |
| Perfiles: administrador general, responsable de planificación, profesional, solo lectura | Faltaba «Solo lectura»; nombres técnicos («Coordinador médico») | Nuevo rol **Solo lectura** (ve cuadrantes e informes, sin modificar). Etiquetas: «Administrador general» y «Responsable de planificación» |
| Ficha del profesional | Sin fecha de incorporación, situación, tipo de contrato, jornada, horas objetivo, preferencias ni observaciones | Campos añadidos (migración sin pérdida de datos). Baja y excedencia impiden ser asignado |
| Tipos de turno | Solo «guardia sí/no» | Naturaleza (ordinario, extraordinario, guardia de presencia, guardia localizada), color, descanso, duración computable y días de la semana |
| Avisos | Sin aviso al publicar un cuadrante | Se avisa a cada profesional asignado al publicar; confirmación de lectura |
| Portal del profesional | Sin «quién trabaja hoy», sin descarga al calendario, sin confirmar lectura, sin editar teléfono | Añadidos; pantalla inicial con 4 botones grandes |
| Registro de acciones administrativas | Se guardaba, pero no se podía consultar | Pantalla «Registro de actividad» (administrador general) |
| Administrador ve quién ha leído el cuadrante | No existía | Endpoint y recuento por cuadrante |

## 3. Contradecía la especificación (eliminado y después restablecido)

- **Fichaje de entrada y salida con geolocalización, geovalla por centro y revisión «fuera de zona»**: la especificación dice «No hay fichaje de entrada y salida en esta versión». Se eliminaron completos backend, pantallas y pruebas (y la recogida de ubicación, que además era un riesgo RGPD sin cerrar).

  > **Actualización 2026-12-10:** el fichaje se ha restablecido a petición del titular del proyecto, con la funcionalidad completa de [E9](e9-fichaje.md) (geolocalización, geovalla por centro, pausas, «fuera de zona» y turno extra por fichaje). Mantiene abiertos los puntos de RGPD de [rgpd.md](rgpd.md): EIPD, información a los profesionales y a su representación legal.

## 4. Falta (no incluido en esta entrega)

Fase 1 pendiente:
- Arrastrar y soltar para asignar, «deshacer últimos cambios» y asignación a varias personas a la vez (hoy se asigna pulsando el hueco y eligiendo de la lista corta).

- Carga inicial de personal desde Excel; DNI/NIE y documentos laborales opcionales.
- Notificaciones push al móvil (hoy: dentro de la aplicación y correo).

Fase 2: cambios de turno entre compañeros con aceptación y autorización (hoy solo existe la bolsa/ofertas de sustitución), aprobación automática opcional, aviso masivo «primero que acepta», incidencias, propuesta automática de cuadrante (existe un asignador automático básico), recordatorio del turno del día siguiente.

Fase 3: mensajería a colectivos, informes en Excel y PDF (hoy CSV; requiere una dependencia nueva que hay que aprobar), exportar/borrar datos de una persona (RGPD), integración con nóminas.

Pendiente de definir con la sociedad: tipos de turno reales, reglas del convenio, cómo se registran las horas realizadas, tamaño, aprobación de cambios y tarifas.

## 5. Actualización (segunda pasada de la fase 1)

- **Hecho:** el responsable de planificación queda limitado a los hospitales que se le asignen en «Centros → responsables» (sin ninguno asignado ve toda la sociedad, para no romper instalaciones existentes). Saldo de vacaciones por persona (días al año editables en la ficha; se descuentan aprobadas y pendientes) visible para el profesional en «Mi disponibilidad».
- **Sigue pendiente de la fase 1:** arrastrar y soltar, deshacer y asignación múltiple; ocultar tarifas y costes a RRHH; carga desde Excel; DNI/NIE y documentos; notificaciones push.

## 6. Actualización (arrastrar y soltar)

- **Hecho:** en el calendario (vistas semana, día y agenda; solo cuadrantes en borrador) el administrador y el responsable de planificación pueden arrastrar el nombre de un profesional desde el panel «Profesionales» hasta un turno para asignarlo, o arrastrar una asignación existente a otro turno para cambiarla (se asigna en el nuevo y se quita del anterior). El servidor aplica las mismas comprobaciones que en la lista de candidatos; si rechaza la asignación, se muestra el motivo y la lista de quién sí puede cubrir el hueco. Tras cada movimiento aparece «Deshacer», que revierte esa última acción.
- **Sigue pendiente de la fase 1:** historial de deshacer de varios pasos y asignación múltiple; ocultar tarifas y costes a RRHH; carga desde Excel; DNI/NIE y documentos; notificaciones push.

## 7. Actualización (resto de la fase 1)

- **Tarifas y costes solo para el administrador general:** RR. HH. ya no ve ni modifica tarifas por turno ni precio por hora, y los importes de los turnos extra solo los devuelve el servidor al administrador (el profesional tampoco los ve). La pestaña «Tarifas» de Catálogos se oculta al resto.
- **Deshacer de varios pasos:** el calendario guarda los últimos 20 cambios hechos arrastrando; el botón «Deshacer (n)» revierte el más reciente cada vez.
- **Carga inicial de personal:** botón «Importar personal» en Profesionales (administrador). Se pegan filas copiadas de Excel o un CSV con nombre, apellidos, email, teléfono, nº de colegiado y categoría; se crean las filas correctas y se devuelven los errores fila a fila. Endpoint `POST /api/profesionales/importar` (máx. 1000 filas).
- **Sigue pendiente de la fase 1:** asignar a varias personas a la vez, DNI/NIE y documentos laborales, notificaciones push al móvil, y leer ficheros .xlsx directamente (hoy se pega desde Excel; leer el fichero requeriría una dependencia nueva).

## 8. Actualización (cierre de la fase 1)

- **Asignación a varias personas:** en el panel «Profesionales» del calendario se marcan varias casillas y se arrastra cualquiera de las marcadas; se reparten entre las plazas libres del turno y se indica quiénes no han cabido. «Deshacer» revierte el grupo entero.
- **DNI/NIE opcional:** campo en la ficha, con validación de formato y letra (migración `DocumentoProfesional`, script SQL regenerado). Solo lo ven y editan el administrador general; el resto de perfiles recibe el campo vacío.
- **Sin hacer en la fase 1:**
  - *Notificaciones push al móvil:* requieren un servicio externo (p. ej. Firebase Cloud Messaging) y dependencias nuevas en la app y el backend; hay que aprobarlo antes.
  - *Documentos laborales adjuntos:* requieren almacenamiento de ficheros (qué proveedor, cuánto tiempo se conservan, cifrado); pendiente de definir.
  - *Lectura directa de .xlsx:* hoy se pega desde Excel; leer el fichero requiere una dependencia nueva.

## 9. Fase 2 — cambios de turno entre compañeros

- **Flujo:** el profesional pide a un compañero que cubra su turno futuro (o propone un intercambio por un turno del compañero); el compañero acepta o rechaza; la planificación autoriza o deniega. El cuadrante no cambia hasta que se aprueba, y entonces se aplica de una vez (también en cuadrantes publicados) evaluando las reglas de cada nuevo ocupante; si hay infracciones que admiten excepción, se pide justificación como en cualquier asignación. Cada paso avisa a las partes (nuevos tipos de aviso) y deja rastro en el registro de actividad.
- **Aprobación automática (opcional):** interruptor del administrador general. Si está activo y el compañero acepta, el cambio se aplica solo cuando cumple todas las reglas; si no las cumple, queda pendiente para la planificación y se le avisa.
- **Pantalla «Cambios de turno»** (profesionales, administrador y responsable de planificación); el botón «Cambiar turno» del inicio lleva a ella. Migración `CambiosTurno` (tabla nueva y columna en la sociedad); script SQL regenerado.
- **Sigue pendiente de la fase 2:** aviso masivo «el primero que acepta» (la bolsa actual ofrece a hasta 10 personas y aprueba la planificación), incidencias del día, propuesta automática de cuadrante completo, recordatorio del turno del día siguiente.

## 10. Fase 2 — recordatorios e incidencias

- **Recordatorio del turno de mañana:** un proceso en segundo plano revisa cada 30 minutos y, a partir de las 18:00 (hora local de la sociedad), avisa a cada profesional con usuario de los turnos que tiene al día siguiente en cuadrantes **publicados**. No repite el aviso de una misma asignación y respeta cada zona horaria. Aparece en «Avisos» y lleva a «Mi planificación». (Sigue siendo un aviso dentro de la aplicación; el envío al móvil depende de aprobar las notificaciones push.)
- **Incidencias:** retraso, no presentado, salida anticipada, cambio de última hora u otra. El profesional registra las suyas (se vinculan a su turno del día si solo tiene uno); la planificación ve todas, puede registrar las de otros profesionales y las resuelve con una nota. Avisos a la planificación al registrar y al profesional al resolver. El texto lleva la indicación de no incluir datos de salud. Pantalla «Incidencias» en el menú; migración `IncidenciasYRecordatorios`; script SQL regenerado.
- **Sigue pendiente de la fase 2:** aviso masivo «el primero que acepta» y propuesta automática del cuadrante completo (hoy existe un asignador automático básico).
