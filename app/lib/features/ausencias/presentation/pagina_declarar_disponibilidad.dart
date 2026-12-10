import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errores/fallo_api.dart';
import '../../../core/tema/tema.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/seleccion.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../../planificacion/data/planificacion_repositorio.dart' show fechaParaApi;
import '../data/ausencias_repositorio.dart';
import 'calendario_rango.dart';
import 'etiquetas_ausencias.dart';

/// Una franja que declara el profesional: un periodo (arrastrando en el calendario o escribiendo las fechas), un hospital
/// y los turnos de ese hospital. Puede haber varias franjas, también del mismo hospital o con fechas que se cruzan
/// (p. ej. mañana en un hospital y tarde en otro el mismo día).
class _Entrada {
  _Entrada({required this.desde, this.centroId}) : hasta = desde;
  DateTime desde;
  DateTime hasta;
  String? centroId;

  /// Cambia al rechazar un hospital para reconstruir el selector con el valor vigente.
  int version = 0;

  /// Turnos elegidos como `nombre|franja` (agrupan los de igual nombre y horario de los distintos servicios). Vacío = todos.
  final Set<String> turnos = {};
}

String _claveTurno(TipoTurnoPropioDto x) => '${x.nombre}|${x.franja}';

String _etiquetaTurno(String clave) => clave.replaceFirst('|', ' · ');

DateTime _soloDia(DateTime f) => DateTime(f.year, f.month, f.day);

/// Interpreta «d/m/aaaa» o «d-m-aaaa» (año de dos cifras = 20aa); null si no es una fecha válida.
DateTime? _leerFecha(String texto) {
  final m = RegExp(r'^\s*(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2}|\d{4})\s*$').firstMatch(texto);
  if (m == null) return null;
  final d = int.parse(m[1]!);
  final mes = int.parse(m[2]!);
  var a = int.parse(m[3]!);
  if (a < 100) a += 2000;
  final f = DateTime(a, mes, d);
  return f.day == d && f.month == mes && f.year == a ? f : null;
}

/// Campo para escribir una fecha; se mantiene sincronizado con lo que se marque en el calendario.
class _CampoFecha extends StatefulWidget {
  const _CampoFecha({super.key, required this.etiqueta, required this.valor, required this.alCambiar});
  final String etiqueta;
  final DateTime valor;
  final ValueChanged<DateTime> alCambiar;

  @override
  State<_CampoFecha> createState() => _EstadoCampoFecha();
}

class _EstadoCampoFecha extends State<_CampoFecha> {
  late final _controlador = TextEditingController(text: _texto(widget.valor));
  bool _invalida = false;

  static String _texto(DateTime f) => formatearFecha(fechaParaApi(f));

  @override
  void didUpdateWidget(_CampoFecha anterior) {
    super.didUpdateWidget(anterior);
    final escrita = _leerFecha(_controlador.text);
    if (escrita == null || _soloDia(escrita) != _soloDia(widget.valor)) {
      _controlador.text = _texto(widget.valor);
      _invalida = false;
    }
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controlador,
      keyboardType: TextInputType.datetime,
      decoration: InputDecoration(
        labelText: widget.etiqueta,
        hintText: 'dd/mm/aaaa',
        errorText: _invalida ? 'Fecha no válida' : null,
        prefixIcon: const Icon(Icons.edit_calendar_outlined),
        suffixIcon: IconButton(
          tooltip: widget.etiqueta,
          icon: const Icon(Icons.calendar_today_outlined, size: 18),
          onPressed: () async {
            final f = await elegirFecha(context, widget.valor);
            if (f != null) widget.alCambiar(_soloDia(f));
          },
        ),
      ),
      onChanged: (v) {
        final f = _leerFecha(v);
        setState(() => _invalida = f == null && v.trim().isNotEmpty);
        if (f != null) widget.alCambiar(f);
      },
    );
  }
}

/// Disponibilidad del propio profesional, en pantalla completa: tipo y una o varias franjas (periodo · hospital · turnos).
/// Todo queda pendiente hasta que el coordinador o el administrador lo aprueba o lo rechaza.
class PaginaDeclararDisponibilidad extends ConsumerStatefulWidget {
  const PaginaDeclararDisponibilidad({super.key});

  @override
  ConsumerState<PaginaDeclararDisponibilidad> createState() => _EstadoPagina();
}

class _EstadoPagina extends ConsumerState<PaginaDeclararDisponibilidad> {
  static const _anchoDosColumnas = 860.0;

  final _comentario = TextEditingController();
  TipoDisponibilidad _tipo = TipoDisponibilidad.disponible;
  final List<_Entrada> _entradas = [];
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _comentario.dispose();
    super.dispose();
  }

  void _volver() => context.go('/mi-disponibilidad');

  DateTime get _manana => _soloDia(DateTime.now()).add(const Duration(days: 1));

  /// Hospitales donde el profesional tiene turnos, por id → nombre.
  Map<String, String> _hospitalesDisponibles(List<TipoTurnoPropioDto> tipos) =>
      {for (final x in tipos) if (x.centroId != null) x.centroId!: x.centro};

  /// Ids de tipo de turno de un hospital agrupados por nombre y horario.
  Map<String, List<String>> _turnosDe(List<TipoTurnoPropioDto> tipos, String? centroId) {
    final grupos = <String, List<String>>{};
    if (centroId == null) return grupos;
    for (final x in tipos.where((x) => x.centroId == centroId)) {
      grupos.putIfAbsent(_claveTurno(x), () => []).add(x.id);
    }
    return grupos;
  }

  List<BloqueDisponibilidad> _bloques(List<TipoTurnoPropioDto> tipos) {
    final bloques = <BloqueDisponibilidad>[];
    for (final e in _entradas) {
      final grupos = _turnosDe(tipos, e.centroId);
      final claves = e.turnos.where(grupos.containsKey).toList();
      if (claves.isEmpty) {
        bloques.add(BloqueDisponibilidad(desde: e.desde, hasta: e.hasta, centroId: e.centroId));
      } else {
        for (final c in claves) {
          for (final id in grupos[c]!) {
            bloques.add(BloqueDisponibilidad(desde: e.desde, hasta: e.hasta, centroId: e.centroId, tipoTurnoId: id));
          }
        }
      }
    }
    return bloques;
  }

  Future<void> _enviar(List<TipoTurnoPropioDto> tipos) async {
    final t = AppLocalizations.of(context);
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await ref.read(ausenciasRepositorioProvider).declararLote(
            tipo: _tipo,
            bloques: _bloques(tipos),
            comentario: _comentario.text.trim().isEmpty ? null : _comentario.text.trim(),
          );
      ref.invalidate(miDisponibilidadProvider);
      if (!mounted) return;
      mostrarMensaje(context, t.disponibilidadDeclarada);
      _volver();
    } on FalloApi catch (f) {
      if (mounted) setState(() => _error = f.errores.isEmpty ? mensajeDeFallo(t, f) : f.errores.values.expand((e) => e).join(' '));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Widget _tarjeta(IconData icono, String titulo, Widget hijo, {Widget? accion}) {
    final tema = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: tema.colorScheme.primary.withAlpha(24), borderRadius: BorderRadius.circular(10)),
              child: Icon(icono, size: 18, color: tema.colorScheme.primary),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(titulo, style: tema.textTheme.titleSmall)),
            ?accion,
          ]),
          const SizedBox(height: 14),
          hijo,
        ]),
      ),
    );
  }

  Widget _tarjetaEntrada(AppLocalizations t, List<TipoTurnoPropioDto> tipos, _Entrada e, int indice) {
    final nombres = _hospitalesDisponibles(tipos);
    final grupos = _turnosDe(tipos, e.centroId);
    return _tarjeta(
      Icons.event_available_outlined,
      'Franja ${indice + 1}',
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t.seccionPeriodo, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        Text('Arrastre sobre los días del calendario o escriba las fechas.', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        CalendarioRango(
          desde: e.desde,
          hasta: e.hasta,
          alCambiar: (d, h) => setState(() {
            e.desde = _soloDia(d);
            e.hasta = _soloDia(h);
          }),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, c) {
          final desde = _CampoFecha(
            key: ValueKey('desde-${e.hashCode}'),
            etiqueta: t.campoDesde,
            valor: e.desde,
            alCambiar: (f) => setState(() {
              e.desde = f;
              if (e.hasta.isBefore(f)) e.hasta = f;
            }),
          );
          final hasta = _CampoFecha(
            key: ValueKey('hasta-${e.hashCode}'),
            etiqueta: t.campoHasta,
            valor: e.hasta,
            alCambiar: (f) => setState(() => e.hasta = f.isBefore(e.desde) ? e.desde : f),
          );
          return c.maxWidth >= 420
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: desde), const SizedBox(width: 12), Expanded(child: hasta)])
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [desde, const SizedBox(height: 10), hasta]);
        }),
        const SizedBox(height: 16),
        Text(t.campoHospital, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        DropdownButtonFormField<String?>(
          key: ValueKey('${e.hashCode}-${e.centroId}-${e.version}'),
          initialValue: e.centroId,
          isExpanded: true,
          decoration: const InputDecoration(prefixIcon: Icon(Icons.apartment_outlined)),
          items: [
            DropdownMenuItem(value: null, child: Text(t.cualquierHospital)),
            for (final h in nombres.entries) DropdownMenuItem(value: h.key, child: Text(h.value, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (v) => setState(() {
            e.centroId = v;
            // Los turnos elegidos solo valen para el hospital seleccionado.
            final validos = _turnosDe(tipos, v).keys.toSet();
            e.turnos.removeWhere((c) => !validos.contains(c));
          }),
        ),
        const SizedBox(height: 16),
        Text(t.turnosEnLosDias, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          ChoiceChip(label: Text(t.todosLosTurnos), selected: e.turnos.isEmpty, onSelected: (_) => setState(e.turnos.clear)),
          for (final clave in grupos.keys)
            FilterChip(
              label: Text(_etiquetaTurno(clave)),
              selected: e.turnos.contains(clave),
              onSelected: (v) => setState(() => v ? e.turnos.add(clave) : e.turnos.remove(clave)),
            ),
        ]),
        if (e.centroId == null && nombres.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Elija un hospital para poder escoger turnos concretos.', style: Theme.of(context).textTheme.bodySmall),
          ),
      ]),
      accion: _entradas.length > 1
          ? IconButton(tooltip: t.quitarBloque, icon: const Icon(Icons.delete_outline), onPressed: () => setState(() => _entradas.remove(e)))
          : null,
    );
  }

  Widget _formulario(AppLocalizations t, List<TipoTurnoPropioDto> tipos) {
    final nombres = _hospitalesDisponibles(tipos);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _tarjeta(
        Icons.tune_outlined,
        t.campoTipoDisponibilidad,
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final x in TipoDisponibilidad.values)
            ChoiceChip(label: Text(etiquetaTipoDisponibilidad(t, x)), selected: _tipo == x, onSelected: (_) => setState(() => _tipo = x)),
        ]),
      ),
      if (tipos.isEmpty) ...[
        const SizedBox(height: 12),
        Text(t.sinTurnosPropios, style: Theme.of(context).textTheme.bodySmall),
      ],
      for (var i = 0; i < _entradas.length; i++) ...[
        const SizedBox(height: 12),
        _tarjetaEntrada(t, tipos, _entradas[i], i),
      ],
      const SizedBox(height: 8),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Añadir otra franja'),
          onPressed: () => setState(() {
            // La nueva franja parte del día siguiente al último periodo y del mismo hospital.
            final ultima = _entradas.lastOrNull;
            final e = _Entrada(desde: ultima?.desde ?? _manana, centroId: ultima?.centroId ?? nombres.keys.firstOrNull);
            e.hasta = ultima?.hasta ?? e.desde;
            _entradas.add(e);
          }),
        ),
      ),
      const SizedBox(height: 12),
      _tarjeta(
        Icons.notes_outlined,
        t.campoComentarioOpcional,
        TextField(controller: _comentario, maxLength: 300, maxLines: 3, decoration: const InputDecoration(alignLabelWithHint: true)),
      ),
    ]);
  }

  Widget _resumen(AppLocalizations t, List<TipoTurnoPropioDto> tipos) {
    final tema = Theme.of(context);
    final cs = tema.colorScheme;
    final nombres = _hospitalesDisponibles(tipos);
    Widget fila(IconData icono, String texto, {bool negrita = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icono, size: 18, color: cs.onSurfaceVariant),
            const SizedBox(width: 10),
            Expanded(child: Text(texto, style: negrita ? tema.textTheme.titleSmall : tema.textTheme.bodyMedium)),
          ]),
        );
    return _tarjeta(
      Icons.fact_check_outlined,
      t.resumenTitulo,
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        fila(Icons.tune_outlined, etiquetaTipoDisponibilidad(t, _tipo), negrita: true),
        for (final e in _entradas) ...[
          const Divider(height: 20),
          fila(Icons.date_range_outlined, rangoFechasApi(fechaParaApi(e.desde), fechaParaApi(e.hasta)), negrita: true),
          fila(Icons.local_hospital_outlined, e.centroId == null ? t.cualquierHospital : nombres[e.centroId] ?? ''),
          fila(Icons.schedule_outlined, e.turnos.isEmpty ? t.todosLosTurnos : e.turnos.map(_etiquetaTurno).join(', ')),
        ],
        const SizedBox(height: 10),
        Text(
          'Quedará pendiente hasta que el coordinador del hospital o el administrador la apruebe o la rechace.',
          style: tema.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final tipos = ref.watch(misTiposTurnoProvider).value ?? const <TipoTurnoPropioDto>[];
    final ancho = MediaQuery.sizeOf(context).width;
    final dosColumnas = ancho >= _anchoDosColumnas;

    // Al llegar los turnos propios se parte de su primer hospital; sin ellos, de «cualquier hospital».
    if (_entradas.isEmpty && ref.read(misTiposTurnoProvider).hasValue) {
      _entradas.add(_Entrada(desde: _manana, centroId: _hospitalesDisponibles(tipos).keys.firstOrNull));
    }

    final contenido = dosColumnas
        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 3, child: _formulario(t, tipos)),
            const SizedBox(width: 16),
            Expanded(flex: 2, child: _resumen(t, tipos)),
          ])
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_formulario(t, tipos), const SizedBox(height: 12), _resumen(t, tipos)]);

    return Column(children: [
      Expanded(
        child: ContenidoCentrado(
          anchoMaximo: 960,
          child: ListView(padding: EdgeInsets.all(ancho < Pantalla.movil ? 12 : 20), children: [
            Text(t.declararDisponibilidad, style: tema.textTheme.headlineSmall),
            const SizedBox(height: 16),
            contenido,
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: tema.colorScheme.error))),
          ]),
        ),
      ),
      Material(
        elevation: 6,
        color: tema.colorScheme.surface,
        child: SafeArea(
          top: false,
          child: ContenidoCentrado(
            anchoMaximo: 960,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                TextButton(onPressed: _enviando ? null : _volver, child: Text(t.botonCancelar)),
                const SizedBox(width: 8),
                FilledButton.icon(
                  icon: const Icon(Icons.check),
                  onPressed: _enviando || _entradas.isEmpty ? null : () => _enviar(tipos),
                  label: Text(t.declarar),
                ),
              ]),
            ),
          ),
        ),
      ),
    ]);
  }
}
