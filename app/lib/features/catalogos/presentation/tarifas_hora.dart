import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo_api.dart';
import '../../../shared/widgets/estado_asincrono.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../../../l10n/app_localizations.dart';
import '../data/catalogos_repositorio.dart';
import '../data/tarifas_hora_repositorio.dart';

/// Precio por hora de cada perfil profesional. Valora las horas de los turnos extra aprobados.
class TarifasHora extends ConsumerWidget {
  const TarifasHora({super.key, required this.perfiles});

  final List<CatalogoDto> perfiles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tarifas = ref.watch(tarifasHoraProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Precio por hora', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text('Se aplica a las horas de los turnos extra aprobados (importe = horas × precio por hora del perfil).',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          EstadoAsincrono(
            valor: tarifas,
            alReintentar: () => ref.invalidate(tarifasHoraProvider),
            constructor: (mapa) => Column(children: [
              for (final p in perfiles) _FilaTarifaHora(key: ValueKey('${p.id}-${mapa[p.id]}'), perfil: p, importe: mapa[p.id]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _FilaTarifaHora extends ConsumerStatefulWidget {
  const _FilaTarifaHora({super.key, required this.perfil, required this.importe});

  final CatalogoDto perfil;
  final double? importe;

  @override
  ConsumerState<_FilaTarifaHora> createState() => _EstadoFilaTarifaHora();
}

class _EstadoFilaTarifaHora extends ConsumerState<_FilaTarifaHora> {
  late final _texto = TextEditingController(text: widget.importe == null ? '' : widget.importe!.toStringAsFixed(2).replaceAll('.', ','));
  bool _guardando = false;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final t = AppLocalizations.of(context);
    final repo = ref.read(tarifasHoraRepositorioProvider);
    final bruto = _texto.text.trim().replaceAll(',', '.');
    setState(() => _guardando = true);
    try {
      if (bruto.isEmpty) {
        await repo.eliminar(widget.perfil.id);
      } else {
        final valor = double.tryParse(bruto);
        if (valor == null) throw const FormatException();
        await repo.establecer(widget.perfil.id, valor);
      }
      ref.invalidate(tarifasHoraProvider);
      if (mounted) mostrarMensaje(context, 'Precio por hora guardado');
    } on FormatException {
      if (mounted) mostrarMensaje(context, 'Importe no válido');
    } on FalloApi catch (f) {
      if (mounted) mostrarMensaje(context, mensajeDeFallo(t, f));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Expanded(child: Text(widget.perfil.nombre)),
        SizedBox(
          width: 130,
          child: TextField(
            controller: _texto,
            enabled: !_guardando,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
            decoration: const InputDecoration(isDense: true, suffixText: '€/h', hintText: 'Sin precio'),
            onSubmitted: (_) => _guardar(),
          ),
        ),
        IconButton(tooltip: 'Guardar', onPressed: _guardando ? null : _guardar, icon: const Icon(Icons.save_outlined)),
      ]),
    );
  }
}
