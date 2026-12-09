import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_controlador.dart';
import '../../../core/auth/modelos.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/estado_asincrono.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../../catalogos/data/catalogos_repositorio.dart';
import '../data/profesionales_repositorio.dart';

class PaginaProfesionales extends ConsumerStatefulWidget {
  const PaginaProfesionales({super.key});

  @override
  ConsumerState<PaginaProfesionales> createState() => _EstadoPaginaProfesionales();
}

class _EstadoPaginaProfesionales extends ConsumerState<PaginaProfesionales> {
  final _busqueda = TextEditingController();
  FiltroProfesionales _filtro = const FiltroProfesionales();

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final admin = ref.watch(authProvider).perfil?.tieneRol(Rol.administradorSociedad) ?? false;
    final profesionales = ref.watch(profesionalesProvider(_filtro));
    final categorias = {for (final c in ref.watch(catalogoCompletoProvider(TipoCatalogo.categorias)).value ?? <CatalogoDto>[]) c.id: c.nombre};

    return Scaffold(
      floatingActionButton: admin
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.person_add_alt),
              label: Text(t.nuevoProfesional),
              onPressed: () => context.go('/profesionales/nuevo'),
            )
          : null,
      body: ContenidoCentrado(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _busqueda,
                  decoration: InputDecoration(prefixIcon: const Icon(Icons.search), labelText: t.buscar, isDense: true, border: const OutlineInputBorder()),
                  textInputAction: TextInputAction.search,
                  onSubmitted: (v) => setState(() => _filtro = FiltroProfesionales(texto: v, soloActivos: _filtro.soloActivos)),
                ),
              ),
              if (admin) ...[
                const SizedBox(width: 12),
                IconButton.outlined(
                  icon: const Icon(Icons.upload_file_outlined),
                  tooltip: t.importarPersonal,
                  onPressed: () async {
                    if (await showDialog<bool>(context: context, builder: (_) => const _DialogoImportar()) == true) ref.invalidate(profesionalesProvider(_filtro));
                  },
                ),
              ],
              const SizedBox(width: 12),
              FilterChip(
                label: Text(t.soloActivos),
                selected: _filtro.soloActivos,
                onSelected: (v) => setState(() => _filtro = FiltroProfesionales(texto: _filtro.texto, soloActivos: v)),
              ),
            ]),
          ),
          Expanded(
            child: EstadoAsincrono(
              valor: profesionales,
              alReintentar: () => ref.invalidate(profesionalesProvider(_filtro)),
              constructor: (lista) => lista.isEmpty
                  ? EstadoVacio(mensaje: t.listaVacia, icono: Icons.badge_outlined)
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                      itemCount: lista.length,
                      itemBuilder: (_, i) {
                        final p = lista[i];
                        return TarjetaElemento(
                          inicial: p.nombre.characters.first.toUpperCase(),
                          titulo: p.nombreCompleto,
                          tachado: !p.activo,
                          subtitulo: [categorias[p.categoriaId] ?? '', if (p.numeroColegiado != null) p.numeroColegiado!].where((x) => x.isNotEmpty).join(' · '),
                          onTap: () => context.go('/profesionales/${p.id}'),
                        );
                      },
                    ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Carga inicial de personal pegando filas copiadas de Excel (separadas por tabulador) o un CSV (; o ,).
class _DialogoImportar extends ConsumerStatefulWidget {
  const _DialogoImportar();

  @override
  ConsumerState<_DialogoImportar> createState() => _EstadoDialogoImportar();
}

class _EstadoDialogoImportar extends ConsumerState<_DialogoImportar> {
  final _texto = TextEditingController();
  bool _enviando = false;
  String? _resultado;
  bool _hayCreados = false;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  List<List<String>> _filas() {
    final lineas = _texto.text.split(RegExp(r'\r?\n')).where((l) => l.trim().isNotEmpty).toList();
    if (lineas.isEmpty) return [];
    final sep = lineas.first.contains('\t') ? '\t' : (lineas.first.contains(';') ? ';' : ',');
    final filas = [for (final l in lineas) [for (final c in l.split(sep)) c.trim()]];
    if (filas.first.first.toLowerCase() == 'nombre') filas.removeAt(0);
    return filas;
  }

  Future<void> _enviar() async {
    final t = AppLocalizations.of(context);
    final filas = _filas();
    if (filas.isEmpty) return;
    setState(() => _enviando = true);
    try {
      final r = await ref.read(profesionalesRepositorioProvider).importar(filas);
      if (!mounted) return;
      setState(() {
        _hayCreados = r.creados > 0;
        _resultado = [t.importadosN(r.creados), for (final e in r.errores) t.importarErrorFila(e.$1, e.$2)].join('\n');
      });
    } catch (e) {
      if (mounted) setState(() => _resultado = mensajeDeFallo(t, e));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(t.importarPersonal),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.importarAyuda),
            const SizedBox(height: 12),
            TextField(controller: _texto, minLines: 6, maxLines: 10, decoration: const InputDecoration(border: OutlineInputBorder())),
            if (_resultado != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_resultado!)),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, _hayCreados), child: Text(t.cerrar)),
        FilledButton(onPressed: _enviando ? null : _enviar, child: Text(t.importar)),
      ],
    );
  }
}
