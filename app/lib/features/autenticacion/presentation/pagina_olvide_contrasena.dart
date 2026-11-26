import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_controlador.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/validadores/validadores.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import 'marco_autenticacion.dart';

/// Pide el correo y solicita el enlace de recuperación. El mensaje de éxito es el mismo exista o no la cuenta.
class PaginaOlvideContrasena extends ConsumerStatefulWidget {
  const PaginaOlvideContrasena({super.key});

  @override
  ConsumerState<PaginaOlvideContrasena> createState() => _EstadoOlvide();
}

class _EstadoOlvide extends ConsumerState<PaginaOlvideContrasena> {
  final _formulario = GlobalKey<FormState>();
  final _correo = TextEditingController();
  bool _enviando = false;
  bool _enviado = false;
  String? _error;

  @override
  void dispose() {
    _correo.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_formulario.currentState!.validate()) return;
    final t = AppLocalizations.of(context);
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).solicitarRestablecimiento(_correo.text.trim());
      if (mounted) setState(() => _enviado = true);
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeFallo(t, e));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final v = Validadores(t);
    return MarcoAutenticacion(
      titulo: t.olvideTitulo,
      child: Form(
        key: _formulario,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_enviado)
              AvisoCuenta(t.olvideEnviado)
            else ...[
              Text(t.olvideInstrucciones),
              const SizedBox(height: 16),
              TextFormField(
                controller: _correo,
                decoration: decoracionCuenta(t.campoCorreo, Icons.alternate_email),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                autofocus: true,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _enviando ? null : _enviar(),
                validator: v.correo,
              ),
              if (_error != null) ...[const SizedBox(height: 16), AvisoCuenta(_error!, error: true)],
              const SizedBox(height: 24),
              SizedBox(
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  onPressed: _enviando ? null : _enviar,
                  child: _enviando
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                      : Text(t.botonEnviarEnlace, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
            const SizedBox(height: 8),
            TextButton(onPressed: () => context.go('/login'), child: Text(t.volverAlLogin)),
          ],
        ),
      ),
    );
  }
}
