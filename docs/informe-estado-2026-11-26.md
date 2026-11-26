# MedicalHub — Informe de estado y plan para continuar

Fecha: 2026-11-26 · Rama `main` en `c45ba44` (3-nov-2026), árbol limpio y sincronizado con `origin/main`.

## 1. Resumen ejecutivo

MedicalHub es un SaaS B2B multiempresa para planificar turnos, guardias, ausencias, sustituciones y control horario de profesionales sanitarios. Backend ASP.NET Core (.NET 10) con EF Core sobre **SQL Server**; frontend único en Flutter (web, Android, escritorio).

- **Funcionalmente está muy avanzado**: las entregas E0–E8 del plan original están hechas y, además, hay una E9 (fichaje con geolocalización) y funciones posteriores que no están en el plan: tarifas por turno y por hora, turnos extra con aprobación, «Mis turnos», disponibilidad por hospital y por hora, fichajes del personal con mapa, y los roles `RecursosHumanos` y `ResponsableHospital`.
- **Hay un problema de seguridad que debe resolverse antes de cualquier otra cosa** (sección 3, C1): la contraseña del usuario `sa` de un servidor SQL real está en `appsettings.json` y `appsettings.Development.json`, y está en el historial de git ya publicado en GitHub. `docs/seguridad.md` afirma que ese hallazgo está corregido y **no lo está**.
- **La suite de pruebas estaba en rojo y ya está en verde** (25 de integración por fechas fijas, 4 de la app por pruebas desfasadas respecto a la interfaz). Corregido el mismo día solo en pruebas; falta commitear y confirmar el CI en GitHub.
- Lo que falta para «producción» no es código de negocio sino **cerrar el despliegue**: la API, la base de datos y la web nunca se han levantado de extremo a extremo fuera del PC de desarrollo (Docker e IIS sin probar, usuario SQL de mínimo privilegio sin probar, móvil solo por USB contra `localhost`).
- La documentación se ha quedado atrás de las últimas ~3 entregas (README, scripts de migraciones y varias secciones de `docs/`).

## 2. Qué hay construido

### 2.1 Tamaño y forma

| Medida | Valor |
|---|---|
| Ficheros versionados | 438 (app 231 · backend 180 · deploy 12 · docs 12) |
| C# (sin migraciones) | ~16 300 líneas |
| Dart (incluye código generado) | ~21 800 líneas |
| Endpoints REST | 145 en 12 controladores (56 GET · 67 POST · 15 PUT · 7 DELETE) |
| Migraciones EF | 13 (desde `Inicial` hasta `TurnosExtraYTarifaHora`) |
| Pruebas | backend: 28 ficheros de integración, 10 de dominio, 3 de aplicación · app: 12 ficheros |
| Historial | 27 commits, 22-oct a 3-nov-2026 (sin actividad desde hace 3 semanas) |

### 2.2 Arquitectura

Monolito modular por capas, tal y como se diseñó en `docs/fase-1-analisis.md`:

- `Domain` (entidades e invariantes) → `Application` (servicios por funcionalidad, motor de reglas, sin MediatR) → `Infrastructure` (EF Core/SQL Server, seguridad, tokens, TOTP) → `Api` (controladores MVC, JWT, rate limiting, CORS, cabeceras de seguridad, Serilog, health checks).
- Multiempresa por columna `OrganizacionId` con filtro global de EF; la organización sale siempre del token.
- Autenticación JWT de 15 min, refresco rotatorio con detección de reutilización, MFA TOTP obligatorio para roles de gestión; en web el refresco va en cookie `HttpOnly; SameSite=Strict`.
- Flutter: Riverpod + go_router + Dio, `features/<nombre>/{data,application,presentation}`, es-ES.

### 2.3 Estado por entrega

| Entrega | Contenido | Estado |
|---|---|---|
| E0 | Cimientos, CI, health checks, OpenAPI | Hecha |
| E1 | Identidad, multiempresa, MFA, auditoría | Hecha |
| E2 | Catálogos, centros, servicios, profesionales, datos demo | Hecha |
| E3 | Cuadrantes, turnos, necesidades, asignaciones, plantillas, versiones, CSV | Hecha |
| E4 | Motor de reglas, excepciones justificadas | Hecha |
| E5 | Ausencias, disponibilidad, vacantes | Hecha |
| E6 | Ofertas de sustitución, notificaciones in-app | Hecha |
| E7 | Panel, horas, informes, control horario | Hecha |
| E8 | Endurecimiento, RGPD, copias, CI, guía de instalación | Hecha en lo escrito; **sin verificar en un entorno real** (ver 3.3) |
| E9 | Fichaje con geolocalización y pausas | Hecha, incluidas la geovalla por centro y la revisión «fuera de zona» en la app |
| Extra | Tarifas por turno/hora, turnos extra (con aprobación), Mis turnos, disponibilidad por hospital y hora, fichajes del personal con mapa, roles RRHH y Responsable de hospital | Hecho en código y con pruebas de integración; **sin documentar** |

### 2.4 Lo que el plan original dejaba fuera y sigue sin existir

- **Correo electrónico**: solo hay notificaciones in-app. No existe ninguna abstracción de email ni *outbox* en el código (la decisión D8 del análisis hablaba de ambas).
- Seguridad a nivel de fila en SQL Server (P2).
- Informes en Excel/PDF (solo CSV).
- Borrado/exportación automática de datos de un profesional (RGPD, hoy procedimiento manual).

## 3. Hallazgos

### 3.1 Críticos

**C1 · Credencial de `sa` versionada y publicada.**
- `backend/src/MedicalHub.Api/appsettings.json` y `appsettings.Development.json` contienen una cadena de conexión con `User ID=sa` y su contraseña contra una IP pública (`82.223.18.41`, base `medicalHub`).
- Entró en el commit `2d5a2b1` (23-oct) y sigue en `HEAD`; `main` está empujado a `origin` (GitHub), así que está en el historial remoto. No he podido comprobar si el repositorio es público o privado (no hay `gh` instalado).
- `docs/seguridad.md` (hallazgo 1) y `docs/rgpd.md` (lista de comprobación) dicen que se corrigió moviéndola a *User Secrets*. El commit `1253a13` lo hizo y `2d5a2b1` lo deshizo.
- Efecto práctico: un `dotnet run` en Desarrollo se conecta con `sa` a ese servidor, no a LocalDB como dice el README. Las pruebas de integración **no** tocan ese servidor (usan configuración en memoria con máxima precedencia, bien hecho).
- Acciones, por orden: (1) cambiar la contraseña de `sa` en el servidor ya, sin esperar a limpiar nada; (2) comprobar el log del servidor por accesos no esperados; (3) sustituir la cadena en ambos ficheros por una sin credenciales y usar `dotnet user-secrets`; (4) crear y usar `medicalhub_app` (`deploy/sql/crear-usuario-aplicacion.sql`) en lugar de `sa`; (5) decidir si se reescribe el historial (`git filter-repo` + push forzado) o se asume la clave quemada; con la contraseña rotada, (5) es higiene, no urgencia.

### 3.2 Importantes

- **I1 · Script de migraciones desincronizado.** `backend/db/medicalhub-migraciones.sql` (el que documenta la guía de instalación) solo llega a `TarifasTurno` (11 migraciones); faltan `DisponibilidadHoraDesde` y `TurnosExtraYTarifaHora`. Las 13 están en `backend/migraciones-pendientes.sql`, un duplicado en la raíz de `backend/`. Quien siga la guía instalará un esquema incompleto. Regenerar `db/` con `dotnet ef migrations script --idempotent` y borrar el duplicado.
- **I2 · Documentación atrasada.**
  - `README.md` da E8 como última entrega y no cita E9 ni lo posterior; en «Estructura» omite `Application.Tests`.
  - `docs/e9-fichaje.md` lista como pendientes la pantalla de geovalla y la de fuera de zona; ya existen (`pagina_centros.dart`, `pagina_fichajes_personal.dart`, `mapa_ubicaciones.dart`).
  - No hay documento de tarifas, turnos extra, «Mis turnos» ni de los roles nuevos (solo se menciona algo en `docs/e1-...`).
  - `docs/seguridad.md` hallazgo 1 es incorrecto (ver C1).
- **I0 · (Resuelto en el árbol de trabajo, sin commitear) Suite de pruebas en rojo.** Ver sección 4. Riesgo que queda: el resto de pruebas de integración (`AsignacionesTests`, `CuadrantesTests`, `ReglasTests`, `DisponibilidadTests`) siguen con fechas literales de oct-nov 2026; hoy pasan porque no dependen de que sean futuras, pero conviene migrarlas a `Fechas.S` si se añaden reglas que rechacen fechas pasadas.
- **I3 · Despliegue nunca ejecutado.** Según `docs/e8` §10: Dockerfiles y `docker-compose` sin construir, guía de IIS sin ejecutar, usuario de mínimo privilegio sin probar contra autenticación SQL, web con `API_BASE_URL=/` tras proxy HTTPS sin probar, móvil/escritorio sin compilar en CI. Lo único contrastado: backup/restore en LocalDB y la web en Chrome. La app Android se ha probado por USB contra `localhost` (`adb reverse`), configuración que acordamos mantener hasta subir los servicios al servidor.
- **I4 · RGPD sin cerrar.** Contrato de encargo, plazos de conservación de turnos/horas/ausencias, EIPD formal del fichaje con geolocalización, información a los profesionales y a su representación legal: todo pendiente de DPO/asesor. Sin función de «borrar profesional» ni «exportar mis datos».

### 3.3 Mejorables

- **M1 · Limitador de peticiones en memoria**: válido con una sola instancia de la API (ya documentado).
- **M2 · Fichero grande**: `pagina_cobertura.dart` (1 131 líneas) y `pagina_mis_turnos.dart` (700) concentran demasiada lógica de UI; conviene trocearlos antes de seguir añadiendo.
- **M3 · Cobertura de pruebas desigual.** Backend bien cubierto (integración con SQL Server real, aislamiento multiempresa, autorización por endpoint, retención, cookie de sesión). En la app no hay pruebas para tarifas ni turnos extra, ni *golden tests* por tamaño de pantalla (previstos en E8). El proyecto `Application.Tests` solo cubre el motor de reglas.
- **M4 · Sin pruebas de penetración ni WAF** (ya documentado).
- **M5 · iOS y macOS** no se pueden compilar desde este equipo.

## 4. Verificación ejecutada en esta revisión

Ejecutado hoy sobre `main` limpio, en este equipo (SQL Server LocalDB):

Estado inicial (antes de corregir): backend de integración 184 de 209 (25 fallaban) y app 99 de 103 (4 fallaban) + 1 aviso de `flutter analyze`. **Corregido el mismo día** (ver más abajo); estado actual:

| Suite | Resultado actual |
|---|---|
| Backend · Dominio | 123 de 123 correctas |
| Backend · Aplicación | 35 de 35 correctas |
| Backend · Integración (API + SQL Server) | 209 de 209 correctas |
| App · `flutter analyze` | Sin incidencias |
| App · `flutter test` | 103 de 103 correctas |

**Backend (24 + 1 fallos).** 24 fallaban por la fecha: pruebas de ausencias, ofertas, escenario piloto, dashboard y retención usaban el cuadrante fijo del 2-8 nov 2026 y piden ausencias en esos días; con el reloj ya en 26-nov el servicio las rechaza (no se admiten ausencias que ya han empezado) y devolvía 400 donde se esperaba 201. Arreglo: nuevo `Fechas.S(...)` (`backend/tests/MedicalHub.Api.IntegrationTests/Fechas.cs`) que traslada esas fechas un número entero de semanas al futuro, conservando el día de la semana y evitando semanas con cambio de hora; aplicado a `AusenciasTests`, `OfertasTests`, `EscenarioPilotoTests`, `RetencionTests` y 5 líneas de `HorasInformesTests`. Esto también desactiva otra bomba: esas pruebas usaban fechas de diciembre 2026 que habrían caducado el 21-dic. El fallo restante (`RetencionTests`) era un defecto de esa prueba, no de fechas: su configuración «todo desactivado» no ponía a 0 `UbicacionesFichajeDias` (añadido en E9), así que si otra prueba de fichajes corría en paralelo la depuración anonimizaba sus coordenadas y devolvía 2 en vez de 0.

**App (4 fallos).** No eran de fechas, como había supuesto: eran pruebas desfasadas respecto a la interfaz.
- `planificacion_test` (2): el selector de vista Día/Semana/Mes/Agenda pasó de `ChoiceChip` a `SegmentedButton` en el commit del 30-oct y las pruebas seguían buscando chips.
- `informes_test` (1): pulsaba el primer texto «Cobertura» de la pantalla, que ahora es el menú lateral (existe una entrada nueva), no la pestaña del informe.
- `estructura_test` (1): en móvil la barra inferior solo muestra 4 entradas + «Más»; «Profesionales» quedó en el cajón por las entradas nuevas del menú.
- Aviso de `flutter analyze`: import sin usar eliminado en `fichaje_test.dart`.

Solo se han modificado pruebas; no se ha tocado código de producción. Sin commitear.

## 5. Plan recomendado para continuar

### Fase A — Inmediata (hoy)
1. Rotar la contraseña de `sa` del servidor `82.223.18.41` y revisar accesos (C1.1–C1.2).
2. Quitar la cadena de ambos `appsettings*.json`, configurar *User Secrets* y confirmar que `dotnet run` ya no depende del servidor remoto.
3. Corregir `docs/seguridad.md` para que refleje la realidad (o dejarlo ya correcto tras el paso 2).

### Fase B — Cerrar la base (1–2 días)
3b. Commitear la corrección de pruebas (sección 4) y comprobar que el CI de GitHub queda en verde con SQL Server 2022 en contenedor.
4. Regenerar `backend/db/medicalhub-migraciones.sql` con las 13 migraciones y eliminar `backend/migraciones-pendientes.sql`.
5. Actualizar README y `docs/`: E9 sin pendientes obsoletos; nuevo `docs/e10-tarifas-y-turnos-extra.md` (tarifas, turnos extra, aprobación, roles RRHH y Responsable de hospital, disponibilidad por hospital/hora).
6. Decidir con el equipo si el historial de git se reescribe (C1.5).

### Fase C — Despliegue real (3–5 días)
7. Crear en el servidor la base y los usuarios `medicalhub_app` / `medicalhub_migrador`; aplicar el script; conectar la API **sin `sa`**.
8. Construir y levantar `docker-compose` (o IIS, lo que se elija), con proxy HTTPS y web bajo el mismo origen. Es la primera vez que se probarán Dockerfiles, nginx y la cookie de sesión en HTTPS real.
9. Cambiar `API_BASE_URL` de la app móvil al dominio público y probar en un Android real: permisos de ubicación y precisión del GPS en el fichaje (pendiente en `docs/e9`). Retirar el apaño de `adb reverse` solo entonces.
10. Ensayo de restauración en ese entorno y activar cifrado en reposo.

### Fase D — Producto (siguiente bloque)
11. Correo electrónico: interfaz de envío + *outbox* con idempotencia (diseñado en D8, no implementado) y elegir proveedor (SMTP/Graph/SendGrid).
12. Pruebas de app para tarifas y turnos extra; *golden tests* de las pantallas principales.
13. Trocear `pagina_cobertura.dart` y `pagina_mis_turnos.dart`.
14. Informes en Excel/PDF si el cliente los pide.

### Fase E — Cumplimiento
15. Con el DPO: contrato de encargo, plazos de conservación, EIPD del fichaje con geolocalización, comunicación a profesionales y representación legal.
16. Automatizar «exportar mis datos» y «borrar profesional».
17. Prueba de penetración externa antes de abrir a clientes.

## 6. Decisiones que necesito de ti

1. ¿El repositorio de GitHub es público o privado? Cambia la urgencia de reescribir el historial.
2. ¿Dónde se va a desplegar (el servidor de la IP actual, Docker, IIS, Azure)? Condiciona la Fase C.
3. ¿Qué proveedor de correo, si se quiere notificar por email?
4. ¿Se retoma el desarrollo tras la Fase A y B, o se quiere primero el despliegue completo?
