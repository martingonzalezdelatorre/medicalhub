import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/auth/auth_controlador.dart';
import '../../../core/auth/modelos.dart';
import '../../../core/errores/fallo_api.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/descarga/descargar_archivo.dart';
import '../../../shared/widgets/estado_asincrono.dart';
import '../../../shared/widgets/seleccion.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../../estructura/data/estructura_repositorio.dart';
import '../../planificacion/data/planificacion_repositorio.dart' show fechaParaApi;
import '../data/informes_repositorio.dart';

/// Informes de horas y de cobertura, calculados en el servidor. Los gestores además registran horas y descargan CSV.
class PaginaInformes extends ConsumerStatefulWidget {
  const PaginaInformes({super.key});

  @override
  ConsumerState<PaginaInformes> createState() => _EstadoPaginaInformes();
}

class _EstadoPaginaInformes extends ConsumerState<PaginaInformes> {
  late DateTime _desde;
  late DateTime _hasta;
  String? _servicio;

  @override
  void initState() {
    super.initState();
    final hoy = DateTime.now();
    _desde = DateTime(hoy.year, hoy.month, 1);
    _hasta = DateTime(hoy.year, hoy.month + 1, 0);
  }

  FiltroInforme get _filtro => FiltroInforme(desde: _desde, hasta: _hasta, servicioId: _servicio);

  Future<void> _elegir({required bool inicio}) async {
    final f = await showDatePicker(context: context, initialDate: inicio ? _desde : _hasta, firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (f == null) return;
    setState(() {
      if (inicio) {
        _desde = f;
        if (_hasta.isBefore(f)) _hasta = f;
      } else {
        _hasta = f;
        if (_desde.isAfter(f)) _desde = f;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final servicios = ref.watch(serviciosActivosProvider).value ?? const <ServicioDto>[];
    final gestion = ref.watch(authProvider).perfil?.let((p) => p.tieneRol(Rol.administradorSociedad) || p.tieneRol(Rol.coordinadorMedico)) ?? false;
    // Los costes (tarifas e importes) solo los ve el administrador general.
    final costes = ref.watch(authProvider).perfil?.tieneRol(Rol.administradorSociedad) ?? false;

    return DefaultTabController(
      length: costes ? 5 : 3,
      child: Column(children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          ),
          child: Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            OutlinedButton.icon(icon: const Icon(Icons.event_outlined, size: 18), onPressed: () => _elegir(inicio: true), label: Text('${t.campoDesde}: ${formatearFecha(fechaParaApi(_desde))}')),
            OutlinedButton.icon(icon: const Icon(Icons.event_outlined, size: 18), onPressed: () => _elegir(inicio: false), label: Text('${t.campoHasta}: ${formatearFecha(fechaParaApi(_hasta))}')),
            SizedBox(
              width: 240,
              child: DropdownButtonFormField<String?>(
                initialValue: _servicio,
                isExpanded: true,
                decoration: InputDecoration(labelText: t.filtroServicio, isDense: true),
                items: [
                  DropdownMenuItem(value: null, child: Text(t.filtroTodos)),
                  for (final s in servicios) DropdownMenuItem(value: s.id, child: Text(s.nombre, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _servicio = v),
              ),
            ),
          ]),
        ),
        TabBar(indicatorWeight: 3, tabs: [
          Tab(text: t.informesTabHoras),
          Tab(text: t.informesTabRegistro),
          Tab(text: t.informesTabCobertura),
          if (costes) Tab(text: t.informesTabCostes),
          if (costes) Tab(text: t.informesTabRetribuciones),
        ]),
        Expanded(
          child: TabBarView(children: [
            _TablaHoras(filtro: _filtro, puedeExportar: gestion),
            _RegistroHoras(filtro: _filtro, puedeEditar: gestion),
            _TablaCobertura(filtro: _filtro, puedeExportar: gestion),
            if (costes) _TablaCostes(filtro: _filtro),
            if (costes) _TablaRetribuciones(filtro: _filtro),
          ]),
        ),
      ]),
    );
  }
}

extension on PerfilUsuario {
  R let<R>(R Function(PerfilUsuario p) f) => f(this);
}

Future<void> _descargar(BuildContext context, WidgetRef ref, String informe, FiltroInforme f) async {
  final t = AppLocalizations.of(context);
  try {
    final bytes = await ref.read(informesRepositorioProvider).csv(informe, f);
    final nombre = 'informe-$informe-${fechaParaApi(f.desde)}-${fechaParaApi(f.hasta)}.csv';
    if (!await descargarArchivo(nombre, bytes, 'text/csv')) {
      await Clipboard.setData(ClipboardData(text: utf8.decode(bytes).replaceFirst('﻿', '')));
      if (context.mounted) mostrarMensaje(context, t.csvCopiado);
    }
  } catch (e) {
    if (context.mounted) mostrarMensaje(context, mensajeDeFallo(t, e));
  }
}

class _TablaHoras extends ConsumerWidget {
  const _TablaHoras({required this.filtro, required this.puedeExportar});
  final FiltroInforme filtro;
  final bool puedeExportar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final datos = ref.watch(informeHorasProvider(filtro));
    return EstadoAsincrono(
      valor: datos,
      alReintentar: () => ref.invalidate(informeHorasProvider),
      constructor: (i) => i.filas.isEmpty
          ? EstadoVacio(mensaje: t.sinDatosPeriodo)
          : ListView(padding: const EdgeInsets.all(12), children: [
              if (puedeExportar)
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(icon: const Icon(Icons.download_outlined), label: Text(t.exportarCsv), onPressed: () => _descargar(context, ref, 'horas', filtro)),
                ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Card(margin: EdgeInsets.zero, child: DataTable(
                  columns: [
                    DataColumn(label: Text(t.campoProfesional)),
                    DataColumn(label: Text(t.colTurnos), numeric: true),
                    DataColumn(label: Text(t.colGuardias), numeric: true),
                    DataColumn(label: Text(t.colPlanificadas), numeric: true),
                    DataColumn(label: Text(t.colNocturnas), numeric: true),
                    DataColumn(label: Text(t.colRegistradas), numeric: true),
                    DataColumn(label: Text(t.colAjustes), numeric: true),
                    DataColumn(label: Text(t.colEfectivas), numeric: true),
                  ],
                  rows: [
                    for (final f in [...i.filas, i.total])
                      DataRow(cells: [
                        DataCell(Text(f == i.total ? t.colTotal : f.profesional, style: f == i.total ? const TextStyle(fontWeight: FontWeight.bold) : null)),
                        DataCell(Text('${f.turnos}')),
                        DataCell(Text('${f.guardias}')),
                        DataCell(Text(formatearMinutos(f.planificadasMin))),
                        DataCell(Text(formatearMinutos(f.nocturnasPlanMin))),
                        DataCell(Text(f.turnosRegistrados == 0 ? '—' : formatearMinutos(f.realesMin))),
                        DataCell(Text(formatearMinutos(f.ajustesMin))),
                        DataCell(Text(f.turnosRegistrados == 0 ? '—' : formatearMinutos(f.efectivasMin))),
                      ]),
                  ],
                )),
              ),
              const SizedBox(height: 20),
              Text(t.informesDesgloseTitulo, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(t.informesDesgloseNota, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Card(margin: EdgeInsets.zero, child: DataTable(
                  columns: [
                    DataColumn(label: Text(t.campoProfesional)),
                    DataColumn(label: Text(t.colOrdinariasPlan), numeric: true),
                    DataColumn(label: Text(t.colGuardiasPlan), numeric: true),
                    DataColumn(label: Text(t.colExtraordinariasPlan), numeric: true),
                    DataColumn(label: Text(t.colOrdinariasEfec), numeric: true),
                    DataColumn(label: Text(t.colGuardiasEfec), numeric: true),
                    DataColumn(label: Text(t.colExtraordinariasEfec), numeric: true),
                    DataColumn(label: Text(t.colTurnosExtraAprobados), numeric: true),
                  ],
                  rows: [
                    for (final f in [...i.filas, i.total])
                      DataRow(cells: [
                        DataCell(Text(f == i.total ? t.colTotal : f.profesional, style: f == i.total ? const TextStyle(fontWeight: FontWeight.bold) : null)),
                        DataCell(Text(formatearMinutos(f.ordinariasPlanMin))),
                        DataCell(Text(formatearMinutos(f.guardiasPlanMin))),
                        DataCell(Text(formatearMinutos(f.extraordinariasPlanMin))),
                        DataCell(Text(f.tieneEfectivas ? formatearMinutos(f.ordinariasEfectivasMin) : '—')),
                        DataCell(Text(f.tieneEfectivas ? formatearMinutos(f.guardiasEfectivasMin) : '—')),
                        DataCell(Text(f.tieneEfectivas ? formatearMinutos(f.extraordinariasEfectivasMin) : '—')),
                        DataCell(Text(f.turnosExtra == 0 ? '—' : '${f.turnosExtra} (${formatearMinutos(f.turnosExtraMin)})')),
                      ]),
                  ],
                )),
              ),
            ]),
    );
  }
}

String _euros(double v) => NumberFormat.currency(locale: 'es_ES', symbol: '€').format(v);

class _TablaCostes extends ConsumerWidget {
  const _TablaCostes({required this.filtro});
  final FiltroInforme filtro;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final datos = ref.watch(informeCostesProvider(filtro));
    return EstadoAsincrono(
      valor: datos,
      alReintentar: () => ref.invalidate(informeCostesProvider),
      constructor: (i) => i.filas.isEmpty
          ? EstadoVacio(mensaje: t.sinDatosPeriodo)
          : ListView(padding: const EdgeInsets.all(12), children: [
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(icon: const Icon(Icons.download_outlined), label: Text(t.exportarCsv), onPressed: () => _descargar(context, ref, 'costes', filtro)),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Card(margin: EdgeInsets.zero, child: DataTable(
                  columns: [
                    DataColumn(label: Text(t.filtroCentro)),
                    DataColumn(label: Text(t.filtroServicio)),
                    DataColumn(label: Text(t.colProfesionales), numeric: true),
                    DataColumn(label: Text(t.colHoras), numeric: true),
                    DataColumn(label: Text(t.colCosteTurnos), numeric: true),
                    DataColumn(label: Text(t.colCosteExtras), numeric: true),
                    DataColumn(label: Text(t.colCosteTotal), numeric: true),
                    DataColumn(label: Text(t.colCostePorHora), numeric: true),
                    DataColumn(label: Text(t.colSinTarifa), numeric: true),
                  ],
                  rows: [
                    for (final f in [...i.filas, i.total])
                      DataRow(cells: [
                        DataCell(Text(f.centro)),
                        DataCell(Text(f == i.total ? t.colTotal : f.servicio, style: f == i.total ? const TextStyle(fontWeight: FontWeight.bold) : null)),
                        DataCell(Text('${f.profesionales}')),
                        DataCell(Text(formatearMinutos(f.minutos))),
                        DataCell(Text(_euros(f.costeTurnos))),
                        DataCell(Text(_euros(f.costeTurnosExtra))),
                        DataCell(Text(_euros(f.costeTotal), style: const TextStyle(fontWeight: FontWeight.w600))),
                        DataCell(Text(f.costePorHora == null ? '—' : _euros(f.costePorHora!))),
                        DataCell(Text(f.sinTarifa == 0 ? '—' : '${f.sinTarifa}')),
                      ]),
                  ],
                )),
              ),
              const SizedBox(height: 8),
              Text(t.informesCostesNota, style: Theme.of(context).textTheme.bodySmall),
            ]),
    );
  }
}

/// Profesionales por régimen (autónomos, contratados, sin clasificar) y, dentro de cada uno, por rango (médicos, enfermeras, celadores).
/// Los autónomos con el importe de sus turnos y los contratados con su salario. Solo lo ve el administrador general.
class _TablaRetribuciones extends ConsumerWidget {
  const _TablaRetribuciones({required this.filtro});
  final FiltroInforme filtro;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final datos = ref.watch(informeRetribucionesProvider(filtro));
    return EstadoAsincrono(
      valor: datos,
      alReintentar: () => ref.invalidate(informeRetribucionesProvider),
      constructor: (i) => i.bloques.isEmpty
          ? EstadoVacio(mensaje: t.sinDatosPeriodo)
          : ListView(padding: const EdgeInsets.all(12), children: [
              Text(t.informesRetribucionesNota, style: Theme.of(context).textTheme.bodySmall),
              for (final b in i.bloques) _BloqueRetribucion(bloque: b),
              const SizedBox(height: 20),
              _ResumenRetribuciones(total: i.total),
            ]),
    );
  }
}

class _BloqueRetribucion extends StatelessWidget {
  const _BloqueRetribucion({required this.bloque});
  final BloqueRetribucionDto bloque;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final titulo = switch (bloque.regimen) {
      'Autonomo' => t.retribBloqueAutonomos,
      'Contratado' => t.retribBloqueContratados,
      _ => t.retribBloqueSinClasificar,
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 24),
      Row(children: [
        Expanded(child: Text('$titulo · ${bloque.totales.profesionales}', style: tema.titleLarge)),
        if (bloque.regimen != null) Text(_euros(bloque.totales.total), style: tema.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
      ]),
      if (bloque.regimen == null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(t.retribSinClasificarAyuda, style: tema.bodySmall)),
      for (final g in bloque.grupos) ...[
        const SizedBox(height: 12),
        Text('${_nombreGrupo(t, g.grupo)} (${g.filas.length})', style: tema.titleSmall),
        const SizedBox(height: 4),
        _TablaGrupoRetribucion(regimen: bloque.regimen, grupo: g),
      ],
    ]);
  }
}

String _nombreGrupo(AppLocalizations t, String? grupo) => switch (grupo) {
      'Medico' => t.rangoMedico,
      'Enfermeria' => t.rangoEnfermeria,
      'Celador' => t.rangoCelador,
      _ => t.retribGrupoOtros,
    };

class _TablaGrupoRetribucion extends StatelessWidget {
  const _TablaGrupoRetribucion({required this.regimen, required this.grupo});
  final String? regimen;
  final GrupoRetribucionDto grupo;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final autonomo = regimen == 'Autonomo';
    final contratado = regimen == 'Contratado';
    const negrita = TextStyle(fontWeight: FontWeight.bold);
    String euros(double? v) => v == null ? '—' : _euros(v);

    final columnas = [
      DataColumn(label: Text(t.campoProfesional)),
      DataColumn(label: Text(t.campoCategoria)),
      DataColumn(label: Text(t.colTurnos), numeric: true),
      DataColumn(label: Text(t.colHoras), numeric: true),
      if (autonomo) DataColumn(label: Text(t.colImporteTurnos), numeric: true),
      if (contratado) DataColumn(label: Text(t.colSalarioMensual), numeric: true),
      if (autonomo || contratado) DataColumn(label: Text(t.colTurnosExtraImporte), numeric: true),
      if (autonomo || contratado) DataColumn(label: Text(t.colCosteTotal), numeric: true),
      if (autonomo) DataColumn(label: Text(t.colSinTarifa), numeric: true),
    ];
    final filas = [
      for (final f in grupo.filas)
        DataRow(cells: [
          DataCell(Text(f.profesional)),
          DataCell(Text(f.categoria)),
          DataCell(Text('${f.turnos}')),
          DataCell(Text(formatearMinutos(f.minutos))),
          if (autonomo) DataCell(Text(euros(f.importeTurnos))),
          if (contratado) DataCell(Text(euros(f.salarioMensual))),
          if (autonomo || contratado) DataCell(Text(euros(f.importeTurnosExtra))),
          if (autonomo || contratado) DataCell(Text(euros(f.total), style: const TextStyle(fontWeight: FontWeight.w600))),
          if (autonomo) DataCell(Text(f.sinTarifa == 0 ? '—' : '${f.sinTarifa}')),
        ]),
      // Totales del grupo
      DataRow(cells: [
        DataCell(Text(t.colTotal, style: negrita)),
        const DataCell(Text('')),
        DataCell(Text('${grupo.totales.turnos}', style: negrita)),
        DataCell(Text(formatearMinutos(grupo.totales.minutos), style: negrita)),
        if (autonomo) DataCell(Text(_euros(grupo.totales.importeTurnos), style: negrita)),
        if (contratado) DataCell(Text(_euros(grupo.totales.salarios), style: negrita)),
        if (autonomo || contratado) DataCell(Text(_euros(grupo.totales.importeTurnosExtra), style: negrita)),
        if (autonomo || contratado) DataCell(Text(_euros(grupo.totales.total), style: negrita)),
        if (autonomo) DataCell(Text(grupo.totales.sinTarifa == 0 ? '—' : '${grupo.totales.sinTarifa}', style: negrita)),
      ]),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Card(margin: EdgeInsets.zero, child: DataTable(columns: columnas, rows: filas)),
    );
  }
}

class _ResumenRetribuciones extends StatelessWidget {
  const _ResumenRetribuciones({required this.total});
  final TotalesRetribucionDto total;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final aviso = TextStyle(color: tema.colorScheme.error);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${t.retribTotalGeneral} · ${total.profesionales} ${t.colProfesionales.toLowerCase()}', style: tema.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(_euros(total.total), style: tema.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          if (total.sinSalario > 0) Padding(padding: const EdgeInsets.only(top: 8), child: Text(t.retribAvisoSinSalario(total.sinSalario), style: aviso)),
          if (total.sinTarifa > 0) Padding(padding: const EdgeInsets.only(top: 4), child: Text(t.retribAvisoSinTarifa(total.sinTarifa), style: aviso)),
        ]),
      ),
    );
  }
}

class _TablaCobertura extends ConsumerWidget {
  const _TablaCobertura({required this.filtro, required this.puedeExportar});
  final FiltroInforme filtro;
  final bool puedeExportar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final datos = ref.watch(informeCoberturaProvider(filtro));
    return EstadoAsincrono(
      valor: datos,
      alReintentar: () => ref.invalidate(informeCoberturaProvider),
      constructor: (i) => i.filas.isEmpty
          ? EstadoVacio(mensaje: t.sinDatosPeriodo)
          : ListView(padding: const EdgeInsets.all(12), children: [
              if (puedeExportar)
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(icon: const Icon(Icons.download_outlined), label: Text(t.exportarCsv), onPressed: () => _descargar(context, ref, 'cobertura', filtro)),
                ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Card(margin: EdgeInsets.zero, child: DataTable(
                  columns: [
                    DataColumn(label: Text(t.filtroCentro)),
                    DataColumn(label: Text(t.filtroServicio)),
                    DataColumn(label: Text(t.colPlazas), numeric: true),
                    DataColumn(label: Text(t.colCubiertas), numeric: true),
                    DataColumn(label: Text(t.colLibres), numeric: true),
                    DataColumn(label: Text(t.colPorcentaje), numeric: true),
                    DataColumn(label: Text(t.colVacantes), numeric: true),
                  ],
                  rows: [
                    for (final f in [...i.filas, i.total])
                      DataRow(cells: [
                        DataCell(Text(f.centro)),
                        DataCell(Text(f == i.total ? t.colTotal : f.servicio, style: f == i.total ? const TextStyle(fontWeight: FontWeight.bold) : null)),
                        DataCell(Text('${f.plazas}')),
                        DataCell(Text('${f.cubiertas}')),
                        DataCell(Text('${f.libres}')),
                        DataCell(Text('${f.porcentajeCobertura.toStringAsFixed(1).replaceAll('.', ',')} %')),
                        DataCell(Text('${f.vacantesAbiertas}')),
                      ]),
                  ],
                )),
              ),
            ]),
    );
  }
}

class _RegistroHoras extends ConsumerWidget {
  const _RegistroHoras({required this.filtro, required this.puedeEditar});
  final FiltroInforme filtro;
  final bool puedeEditar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final datos = ref.watch(lineasHorasProvider(filtro));

    Future<void> registrar(LineaHorasDto l) async {
      if (await showDialog<bool>(context: context, builder: (_) => _DialogoRegistro(linea: l)) == true) {
        ref.invalidate(lineasHorasProvider);
        ref.invalidate(informeHorasProvider);
      }
    }

    Future<void> ajustar(LineaHorasDto l) async {
      if (await showDialog<bool>(context: context, builder: (_) => _DialogoAjuste(linea: l)) == true) {
        ref.invalidate(lineasHorasProvider);
        ref.invalidate(informeHorasProvider);
      }
    }

    return EstadoAsincrono(
      valor: datos,
      alReintentar: () => ref.invalidate(lineasHorasProvider),
      constructor: (lista) => lista.isEmpty
          ? EstadoVacio(mensaje: t.sinDatosPeriodo)
          : ContenidoCentrado(
              child: ListView(padding: const EdgeInsets.symmetric(vertical: 8), children: [
                for (final l in lista)
                  Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: ListTile(
                      isThreeLine: true,
                      title: Text('${l.profesional} · ${formatearFecha(l.fecha)}'),
                      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${l.turno} · ${l.centro} · ${l.servicio}'),
                        Text('${t.colPlanificadas}: ${formatearMinutos(l.planificadasMin)} (${t.colNocturnas}: ${formatearMinutos(l.nocturnasPlanMin)})'),
                        Text(l.registrada
                            ? '${t.colRegistradas}: ${formatearMinutos(l.realesMin!)} · ${t.colAjustes}: ${formatearMinutos(l.ajustesMin)} · ${t.colEfectivas}: ${formatearMinutos(l.efectivasMin!)}'
                            : t.sinRegistroHoras),
                        for (final a in l.ajustes) Text('${formatearMinutos(a.minutos)} — ${a.motivo} (${a.usuario})', style: Theme.of(context).textTheme.bodySmall),
                      ]),
                      trailing: puedeEditar && !l.inicioUtc.isAfter(DateTime.now())
                          ? Wrap(spacing: 4, children: [
                              TextButton(onPressed: () => registrar(l), child: Text(t.registrarHoras)),
                              if (l.registrada) TextButton(onPressed: () => ajustar(l), child: Text(t.ajustarHoras)),
                            ])
                          : null,
                    ),
                  ),
              ]),
            ),
    );
  }
}

class _DialogoRegistro extends ConsumerStatefulWidget {
  const _DialogoRegistro({required this.linea});
  final LineaHorasDto linea;

  @override
  ConsumerState<_DialogoRegistro> createState() => _EstadoDialogoRegistro();
}

class _EstadoDialogoRegistro extends ConsumerState<_DialogoRegistro> {
  late DateTime _inicio = (widget.linea.inicioRealUtc ?? widget.linea.inicioUtc).toLocal();
  late DateTime _fin = (widget.linea.finRealUtc ?? widget.linea.finUtc).toLocal();
  String? _error;
  bool _enviando = false;

  Future<void> _elegir({required bool inicio}) async {
    final actual = inicio ? _inicio : _fin;
    final fecha = await showDatePicker(context: context, initialDate: actual, firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (fecha == null || !mounted) return;
    final hora = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(actual));
    if (hora == null) return;
    final nuevo = DateTime(fecha.year, fecha.month, fecha.day, hora.hour, hora.minute);
    setState(() => inicio ? _inicio = nuevo : _fin = nuevo);
  }

  String _texto(DateTime d) {
    String dos(int n) => n.toString().padLeft(2, '0');
    return '${dos(d.day)}/${dos(d.month)}/${d.year} ${dos(d.hour)}:${dos(d.minute)}';
  }

  Future<void> _guardar() async {
    final t = AppLocalizations.of(context);
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await ref.read(informesRepositorioProvider).registrarHoras(widget.linea.asignacionId, _inicio, _fin);
      if (mounted) {
        mostrarMensaje(context, t.horasGuardadas);
        Navigator.pop(context, true);
      }
    } on FalloApi catch (f) {
      if (mounted) setState(() => _error = mensajeDeFallo(t, f));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return AlertDialog(
      title: Text('${t.registrarHoras} · ${widget.linea.profesional}'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${widget.linea.turno} · ${formatearFecha(widget.linea.fecha)}'),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: () => _elegir(inicio: true), child: Text('${t.horaInicioReal}: ${_texto(_inicio)}')),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: () => _elegir(inicio: false), child: Text('${t.horaFinReal}: ${_texto(_fin)}')),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
      ]),
      actions: [
        TextButton(onPressed: _enviando ? null : () => Navigator.pop(context, false), child: Text(t.botonCancelar)),
        FilledButton(onPressed: _enviando ? null : _guardar, child: Text(t.botonGuardar)),
      ],
    );
  }
}

class _DialogoAjuste extends ConsumerStatefulWidget {
  const _DialogoAjuste({required this.linea});
  final LineaHorasDto linea;

  @override
  ConsumerState<_DialogoAjuste> createState() => _EstadoDialogoAjuste();
}

class _EstadoDialogoAjuste extends ConsumerState<_DialogoAjuste> {
  final _minutos = TextEditingController();
  final _motivo = TextEditingController();
  String? _error;
  bool _enviando = false;

  @override
  void dispose() {
    _minutos.dispose();
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final t = AppLocalizations.of(context);
    final m = int.tryParse(_minutos.text.trim().replaceAll('−', '-'));
    if (m == null || m == 0 || _motivo.text.trim().length < 10) {
      setState(() => _error = t.ajusteInvalido);
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await ref.read(informesRepositorioProvider).ajustarHoras(widget.linea.asignacionId, m, _motivo.text.trim());
      if (mounted) {
        mostrarMensaje(context, t.ajusteGuardado);
        Navigator.pop(context, true);
      }
    } on FalloApi catch (f) {
      if (mounted) setState(() => _error = mensajeDeFallo(t, f));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return AlertDialog(
      title: Text('${t.ajustarHoras} · ${widget.linea.profesional}'),
      content: SizedBox(
        width: 420,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: _minutos, keyboardType: const TextInputType.numberWithOptions(signed: true), decoration: InputDecoration(labelText: t.ajusteMinutos)),
          TextField(controller: _motivo, maxLength: 300, maxLines: 2, decoration: InputDecoration(labelText: t.ajusteMotivo)),
          if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ]),
      ),
      actions: [
        TextButton(onPressed: _enviando ? null : () => Navigator.pop(context, false), child: Text(t.botonCancelar)),
        FilledButton(onPressed: _enviando ? null : _guardar, child: Text(t.botonGuardar)),
      ],
    );
  }
}
