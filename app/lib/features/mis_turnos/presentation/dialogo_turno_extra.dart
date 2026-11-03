import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/errores/fallo_api.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../data/mis_turnos_repositorio.dart';

String _hora(TimeOfDay h) =>
    '${h.hour.toString().padLeft(2, '0')}:${h.minute.toString().padLeft(2, '0')}';

/// Añade un turno ya terminado que no estaba planificado (p. ej. se quedó por la tarde). Queda pendiente de aprobación.
/// Se cierra con `true` si se envió.
class DialogoTurnoExtra extends ConsumerStatefulWidget {
  const DialogoTurnoExtra({super.key, required this.fechaInicial});

  final DateTime fechaInicial;

  @override
  ConsumerState<DialogoTurnoExtra> createState() => _EstadoDialogoTurnoExtra();
}

class _EstadoDialogoTurnoExtra extends ConsumerState<DialogoTurnoExtra> {
  late DateTime _fecha = widget.fechaInicial;
  TimeOfDay _inicio = const TimeOfDay(hour: 15, minute: 0);
  TimeOfDay _fin = const TimeOfDay(hour: 20, minute: 0);
  final _motivo = TextEditingController();
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final f = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(
        hoy.year,
        hoy.month,
        hoy.day,
      ).subtract(const Duration(days: 31)),
      lastDate: DateTime(hoy.year, hoy.month, hoy.day),
      locale: const Locale('es', 'ES'),
    );
    if (f != null) setState(() => _fecha = f);
  }

  Future<void> _elegirHora(bool inicio) async {
    final h = await showTimePicker(
      context: context,
      initialTime: inicio ? _inicio : _fin,
    );
    if (h != null) setState(() => inicio ? _inicio = h : _fin = h);
  }

  Future<void> _enviar() async {
    final t = AppLocalizations.of(context);
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await ref
          .read(misTurnosRepositorioProvider)
          .solicitarExtra(
            fecha: _fecha,
            inicio: _hora(_inicio),
            fin: _hora(_fin),
            motivo: _motivo.text,
          );
      if (!mounted) return;
      mostrarMensaje(context, 'Turno añadido: queda pendiente de aprobación.');
      Navigator.pop(context, true);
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
      title: const Text('Añadir turno realizado'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Para un turno que hizo sin tenerlo planificado. Lo aprobará administración, RR. HH. o el responsable del hospital.',
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _enviando ? null : _elegirFecha,
                icon: const Icon(Icons.event),
                label: Text(
                  toBeginningOfSentenceCase(
                    DateFormat('EEEE d MMMM yyyy', 'es_ES').format(_fecha),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _enviando ? null : () => _elegirHora(true),
                      child: Text('Entrada ${_hora(_inicio)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _enviando ? null : () => _elegirHora(false),
                      child: Text('Salida ${_hora(_fin)}'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _motivo,
                maxLength: 300,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Motivo (opcional)',
                ),
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _enviando ? null : () => Navigator.pop(context),
          child: Text(t.botonCancelar),
        ),
        FilledButton(
          onPressed: _enviando ? null : _enviar,
          child: const Text('Enviar'),
        ),
      ],
    );
  }
}
