import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/estado_asincrono.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../data/portal_repositorio.dart';

/// Registro de acciones administrativas: quién cambió qué y cuándo. Solo para el administrador general.
class PaginaAuditoria extends ConsumerWidget {
  const PaginaAuditoria({super.key});

  static String _d2(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final datos = ref.watch(auditoriaProvider);
    return EstadoAsincrono(
      valor: datos,
      alReintentar: () => ref.invalidate(auditoriaProvider),
      constructor: (lista) => ContenidoCentrado(
        anchoMaximo: 900,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text(t.menuAuditoria, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(t.auditoriaAyuda, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          if (lista.isEmpty) EstadoVacio(mensaje: t.listaVacia),
          for (final r in lista)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.history),
                title: Text('${r.accion} · ${r.entidad}'),
                subtitle: Text('${_d2(r.fecha.toLocal().day)}/${_d2(r.fecha.toLocal().month)}/${r.fecha.toLocal().year} '
                    '${_d2(r.fecha.toLocal().hour)}:${_d2(r.fecha.toLocal().minute)} · ${r.usuario ?? '—'}'),
              ),
            ),
        ]),
      ),
    );
  }
}
