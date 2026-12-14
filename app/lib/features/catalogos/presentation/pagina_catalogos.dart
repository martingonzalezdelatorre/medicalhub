import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_controlador.dart';
import '../../../core/auth/modelos.dart';
import '../../../core/errores/fallo_api.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/validadores/validadores.dart';
import '../../../shared/widgets/estado_asincrono.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../data/catalogos_repositorio.dart';
import 'pestana_tarifas.dart';

/// Catálogos. Las tarifas (dato económico) solo las ve el administrador general.
class PaginaCatalogos extends ConsumerWidget {
  const PaginaCatalogos({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final admin = ref.watch(authProvider).perfil?.tieneRol(Rol.administradorSociedad) ?? false;
    return DefaultTabController(
      length: TipoCatalogo.values.length + (admin ? 1 : 0),
      child: Column(children: [
        TabBar(isScrollable: true, tabAlignment: TabAlignment.start, tabs: [
          Tab(text: t.catEspecialidades),
          Tab(text: t.catCategorias),
          Tab(text: t.catCompetencias),
          if (admin) Tab(text: t.catTarifas),
        ]),
        Expanded(
          child: TabBarView(children: [
            _ListaCatalogo(TipoCatalogo.especialidades),
            _ListaCatalogo(TipoCatalogo.categorias),
            _ListaCatalogo(TipoCatalogo.competencias),
            if (admin) PestanaTarifas(),
          ]),
        ),
      ]),
    );
  }
}

String _etiquetaRango(AppLocalizations t, String? grupo) => switch (grupo) {
      'Medico' => t.rangoMedico,
      'Enfermeria' => t.rangoEnfermeria,
      'Celador' => t.rangoCelador,
      _ => t.rangoSinAsignar,
    };

class _ListaCatalogo extends ConsumerWidget {
  const _ListaCatalogo(this.tipo);
  final TipoCatalogo tipo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final datos = ref.watch(catalogoCompletoProvider(tipo));
    final repo = ref.read(catalogosRepositorioProvider);

    Future<void> editar([CatalogoDto? existente]) async {
      final guardado = await showDialog<bool>(context: context, builder: (_) => _DialogoCatalogo(tipo: tipo, existente: existente));
      if (guardado == true) ref.invalidate(catalogoCompletoProvider(tipo));
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-${tipo.name}',
        icon: const Icon(Icons.add),
        label: Text(t.catNuevo),
        onPressed: () => editar(),
      ),
      body: EstadoAsincrono(
        valor: datos,
        alReintentar: () => ref.invalidate(catalogoCompletoProvider(tipo)),
        constructor: (lista) => lista.isEmpty
            ? EstadoVacio(mensaje: t.listaVacia, icono: Icons.category_outlined)
            : ContenidoCentrado(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                  itemCount: lista.length,
                  itemBuilder: (_, i) {
                    final c = lista[i];
                    return TarjetaElemento(
                      icono: Icons.label_outline,
                      titulo: c.nombre,
                      tachado: !c.activa,
                      subtitulo: tipo == TipoCatalogo.categorias
                          ? [_etiquetaRango(t, c.grupo), if (c.descripcion != null) c.descripcion!].join(' · ')
                          : c.descripcion,
                      trailing: PopupMenuButton<String>(
                        onSelected: (accion) async {
                          if (accion == 'editar') return editar(c);
                          try {
                            await repo.cambiarEstado(tipo, c.id, activa: !c.activa);
                            ref.invalidate(catalogoCompletoProvider(tipo));
                          } catch (e) {
                            if (context.mounted) mostrarMensaje(context, mensajeDeFallo(t, e));
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(value: 'editar', child: Text(t.editar)),
                          PopupMenuItem(value: 'estado', child: Text(c.activa ? t.accionDesactivar : t.accionActivar)),
                        ],
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

class _DialogoCatalogo extends ConsumerStatefulWidget {
  const _DialogoCatalogo({required this.tipo, this.existente});
  final TipoCatalogo tipo;
  final CatalogoDto? existente;

  @override
  ConsumerState<_DialogoCatalogo> createState() => _EstadoDialogoCatalogo();
}

class _EstadoDialogoCatalogo extends ConsumerState<_DialogoCatalogo> {
  final _formulario = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.existente?.nombre);
  late final _descripcion = TextEditingController(text: widget.existente?.descripcion);
  late String? _grupo = widget.existente?.grupo;
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formulario.currentState!.validate()) return;
    final t = AppLocalizations.of(context);
    setState(() {
      _enviando = true;
      _error = null;
    });
    final repo = ref.read(catalogosRepositorioProvider);
    final descripcion = _descripcion.text.trim().isEmpty ? null : _descripcion.text.trim();
    try {
      if (widget.existente == null) {
        await repo.crear(widget.tipo, _nombre.text.trim(), descripcion, grupo: _grupo);
      } else {
        await repo.actualizar(widget.tipo, widget.existente!.id, _nombre.text.trim(), descripcion, grupo: _grupo);
      }
      if (mounted) Navigator.pop(context, true);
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
      title: Text(widget.existente == null ? t.catNuevo : t.catEditar),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formulario,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              controller: _nombre,
              autofocus: true,
              decoration: InputDecoration(labelText: t.campoNombre),
              validator: Validadores(t).obligatorio,
            ),
            TextFormField(controller: _descripcion, decoration: InputDecoration(labelText: t.campoDescripcion), maxLines: 2),
            if (widget.tipo == TipoCatalogo.categorias)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: DropdownButtonFormField<String?>(
                  initialValue: _grupo,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: t.campoRango, helperText: t.campoRangoAyuda, helperMaxLines: 2),
                  items: [
                    DropdownMenuItem(value: null, child: Text(t.rangoSinAsignar)),
                    for (final g in rangosProfesionales) DropdownMenuItem(value: g, child: Text(_etiquetaRango(t, g))),
                  ],
                  onChanged: (v) => setState(() => _grupo = v),
                ),
              ),
            if (_error != null)
              Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: _enviando ? null : () => Navigator.pop(context), child: Text(t.botonCancelar)),
        FilledButton(onPressed: _enviando ? null : _guardar, child: Text(t.botonGuardar)),
      ],
    );
  }
}
