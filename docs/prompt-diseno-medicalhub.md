# Prompt para crear una aplicación con el diseño de MedicalHub

Copia todo lo que hay debajo de la línea, rellena los datos del principio y pégalo al empezar un proyecto nuevo.

---

Crea desde cero el **esqueleto** de una aplicación con el sistema de diseño que describo abajo. Sigue los valores al pie de la letra.

## Datos de esta aplicación (rellenar)
- Nombre: `<NOMBRE>`
- A qué se dedica: `<UNA FRASE>`
- Icono de marca (Material, versión outlined): `<ICONO, p. ej. monitor_heart_outlined>`
- Color de marca: `#0B6E8A` (si lo cambio, deriva con la misma relación de tonos los degradados y el color del modo oscuro)
- Secciones del menú, en orden: `<Inicio, …>`
- Roles de usuario y qué ve cada uno: `<…, o «un solo rol»>`

## Alcance
Solo el esqueleto: tema, navegación, componentes compartidos, inicio de sesión, pantalla de inicio y una sección de ejemplo (lista + alta/edición en diálogo) con datos simulados en memoria. Sin backend ni lógica de negocio. No copies textos ni conceptos sanitarios salvo que la aplicación lo sea.

## Tecnología
- Flutter estable, Material 3; web, móvil y escritorio con un solo código.
- `flutter_riverpod` (estado), `go_router` (rutas con `ShellRoute`), `intl` y `flutter_localizations`. Textos en ficheros `.arb`, en español.
- Estructura: `lib/core/{tema,router,auth}`, `lib/shared/widgets`, `lib/features/<sección>/{data,presentation}`.

## Carácter visual
Limpio, luminoso y sereno: fondo gris azulado muy claro, tarjetas blancas con borde fino y **sin sombra**, esquinas redondeadas, mucho aire. El degradado de marca se reserva para la barra superior, el logotipo, la cabecera de inicio y el acceso. Iconos Material en versión outlined. Tipografía por defecto de Material (Roboto), sin fuentes externas.

## Color

| Uso | Claro | Oscuro |
|---|---|---|
| Semilla (`ColorScheme.fromSeed`) | `#0B6E8A` | `#0B6E8A` |
| primary | `#0B6E8A` | `#5CC8E0` |
| surface (tarjetas, menú) | `#FFFFFF` | `#131A1F` |
| surfaceContainerLowest (fondo) | `#F3F7FA` | `#0E1417` |
| surfaceContainerLow | `#F6F9FB` | `#182026` |
| outlineVariant (bordes) | `#E2E9EE` | `#2A353C` |

- Degradado de marca (diagonal, arriba-izquierda a abajo-derecha): `#0B6E8A → #138FA8 → #2BB3B8`
- Degradado de la barra superior (izquierda a derecha): `#0A5A73 → #0B6E8A → #117F97`
- Estados: correcto `#2E7D32`, aviso `#E08A00`, error `colorScheme.error`
- Acentos para distinguir accesos y categorías: `#00796B`, `#0B6E8A`, `#7C5CE0`, `#C2185B`, `#E08A00`, `#2E7D32`

El modo oscuro sigue al sistema. Los colores salen del tema; no se escriben sueltos en las pantallas, salvo los de estado y acento, definidos en un único sitio.

## Forma y tipografía
- Radios: tarjetas 16 · botones, campos y avisos 12 · diálogos 20 · cabecera de inicio y tarjeta de acceso 24 · chips 10 · menús emergentes 14 · hoja inferior 28 arriba.
- `headlineMedium` 700 (espaciado −0,5), `headlineSmall` 700 (−0,3), `titleLarge` 700 (−0,2), `titleMedium`, `titleSmall` y `labelLarge` 600.

## Tema (`ThemeData`)
- Tarjetas: elevación 0, borde 1 px `outlineVariant`, margen vertical 6, `clipBehavior: antiAlias`, sin tinte.
- Campos: rellenos (blanco en claro), borde `outlineVariant`, foco `primary` de 2 px, relleno interior 16 × 14.
- Botones Filled, Elevated y Outlined: alto mínimo 46, radio 12; Filled con peso 600. FAB extendido `primary`, radio 16.
- AppBar sin elevación y con título a la izquierda.
- SnackBar flotante, fondo `#1B2A33` (claro) / `#E3EEF3` (oscuro). Tooltip `#1B2A33`.
- Barra inferior: alto 64, sin etiquetas visibles, indicador `primary` con alfa 40 y radio 16.
- Cabecera de tablas con fondo `primary` alfa 22 y texto `primary` 700.
- Transiciones: `FadeForwardsPageTransitionsBuilder`; en iOS, Cupertino.
- Ningún diálogo, hoja ni barra usa `surfaceTint`.

## Adaptable
Cortes: móvil < 600, tableta < 1000, escritorio ≥ 1400 (ancho). Margen de página: 12 / 20 / 28.

## Navegación (armazón)
- **Barra superior** siempre: degradado de barra, texto e iconos blancos, título de la sección en peso 800, flecha atrás en pantallas de detalle, campana de notificaciones a la derecha.
- **≥ 1000 px**: menú lateral fijo de 264 px, separado por una línea de 1 px. Arriba, la marca: cuadrado de 40 px con degradado, radio 12, sombra suave del color primario e icono blanco, junto al nombre en `titleLarge` 800. Cada opción: radio 12, icono de 21 px y texto; la seleccionada con fondo `primary` alfa 28, texto e icono `primary` en 700 y una barrita vertical de 4 × 18 a la derecha. Abajo, caja con borde y radio 14: avatar circular con degradado e inicial, nombre, organización y botón de salir.
- **< 1000 px**: el mismo menú en un cajón, más barra inferior con un máximo de 5 posiciones; si hay más secciones, 4 y «Más», que abre el cajón. Avatar con menú de usuario en la barra superior.
- El menú solo muestra lo que permite el rol, y el enrutador redirige si se entra por URL.

## Componentes compartidos
- `EstadoAsincrono(valor, constructor, alReintentar)`: indicador de carga; si hay error, círculo de 72 px con `error` alfa 24, icono `cloud_off_outlined`, mensaje y botón «Reintentar»; si hay datos, los pinta.
- `EstadoVacio(mensaje, icono)`: círculo de 72 px con `primary` alfa 24, icono de 34 px y texto centrado en `onSurfaceVariant`.
- `TarjetaElemento(titulo, subtitulo, inicial | icono, trailing, onTap, tachado)`: cuadro de 42 px, radio 12, `primary` alfa 24; textos; flecha a la derecha. Margen vertical 4, relleno 14 × 12.
- `ContenidoCentrado(anchoMaximo: 720)`: centra arriba y limita el ancho (× 1,25 desde 1400 px).
- `Seccion(titulo, icono, child)`: tarjeta con relleno 20 y encabezado de icono sobre cuadro `primary` alfa 24.
- `AccesoRapido(icono, titulo, color)`: tarjeta con icono blanco sobre cuadro de color (radio 12), título y `add_circle_outline` del mismo color.
- `Indicador(etiqueta, valor, color, alertar)`: fondo en degradado del color (alfa 30 → 10; 48 si alerta), borde del color, icono blanco sobre cuadro de color, cifra grande en 700 y etiqueta pequeña.
- `mostrarMensaje(context, texto)`: SnackBar que sustituye al anterior.

## Pantallas
**Inicio de sesión.** Fondo a pantalla completa con degradado animado (`#0B6E8A → #138FA8 → #3CC1C4`; en oscuro `#062A36 → #0B4A5E → #0B6E8A`), 7 burbujas blancas translúcidas que suben despacio y una línea de fondo que se desplaza (en una app sanitaria, un electrocardiograma; en otra, un motivo propio de su tema), ciclo de 12 s, quieto si el sistema pide reducir movimiento. Desde 900 px: a la izquierda la marca (icono en círculo translúcido con borde, nombre y lema en blanco) y a la derecha la tarjeta; por debajo, apilados. Tarjeta de máximo 440 px, radio 24, elevación 8, relleno 28; campos con icono y sin borde, ver/ocultar contraseña, botón de 52 de alto con indicador de carga dentro, error en una caja `errorContainer` con icono, enlace de contraseña olvidada. Entrada con desvanecimiento y desplazamiento.

**Inicio.** Cabecera con degradado de marca, radio 24, sombra suave y dos círculos blancos translúcidos decorativos; avatar con inicial, saludo, correo y organización, y etiquetas en píldora. Debajo, accesos rápidos (dos columnas desde 520 px), indicadores y secciones. Ancho máximo 1000.

**Sección de ejemplo.** Lista de `TarjetaElemento` centrada, FAB extendido «Nuevo», alta y edición en `AlertDialog` de 400 px con validación, botones «Cancelar» (texto) y «Guardar» (relleno), errores dentro del diálogo y botón desactivado mientras se envía.

## Comportamiento
- Toda pantalla con datos resuelve carga, error y vacío.
- Acciones destructivas con confirmación; resultado de cada acción en SnackBar.
- Contraste mínimo 4,5:1, `tooltip` en botones de solo icono y color acompañado siempre de texto o icono.
- Nada desborda a 375 px de ancho.

## Entrega
1. Proyecto que arranca con `flutter run -d chrome`, con un usuario de demostración de datos ficticios.
2. Pruebas de widget: inicio de sesión, navegación y sección de ejemplo a 375 px y a 1200 px sin desbordes.
3. `flutter analyze` sin errores.
4. Un `README.md` breve que explique cómo añadir una sección nueva.

Antes de terminar, abre la aplicación y revisa las pantallas en móvil y escritorio, en claro y en oscuro.
