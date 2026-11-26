import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_controlador.dart';
import '../../../core/errores/fallo_api.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/validadores/validadores.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import 'marco_autenticacion.dart';

/// Elige la contraseña nueva. El token llega en el enlace del correo (`/restablecer?token=…`); si el usuario abre la pantalla
/// sin él (móvil o escritorio), puede pegar el código que viene en el mismo correo.
class PaginaRestablecerContrasena extends ConsumerStatefulWidget {
  const PaginaRestablecerContrasena({super.key, this.token});

  final String? token;

  @override
  ConsumerState<PaginaRestablecerContrasena> createState() => _EstadoRestablecer();
}

class _EstadoRestablecer extends ConsumerState<PaginaRestablecerContrasena> {
  final _formulario = GlobalKey<FormState>();
  late final _codigo = TextEditingController(text: widget.token ?? '');
  final _contrasena = TextEditingController();
  final _repetida = TextEditingController();
  bool _enviando = false;
  bool _ocultar = true;
  bool _enlaceInvalido = false;
  String? _error;

  bool get _traeToken => widget.token != null && widget.token!.trim().isNotEmpty;

  @override
  void dispose() {
    _codigo.dispose();
    _contrasena.dispose();
    _repetida.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formulario.currentState!.validate()) return;
    final t = AppLocalizations.of(context);
    setState(() {
      _enviando = true;
      _error = null;
      _enlaceInvalido = false;
    });
    try {
      await ref.read(authProvider.notifier).restablecerContrasena(_codigo.text.trim(), _contrasena.text);
      if (!mounted) return;
      mostrarMensaje(context, t.restablecerHecho);
      context.go('/login');
    } on FalloApi catch (f) {
      if (!mounted) return;
      setState(() {
        final errorToken = f.errorDe('token');
        _enlaceInvalido = errorToken != null;
        _error = errorToken ?? f.errorDe('contrasenaNueva') ?? mensajeDeFallo(t, f);
      });
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final v = Validadores(t);
    return MarcoAutenticacion(
      titulo: t.restablecerTitulo,
      child: Form(
        key: _formulario,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t.restablecerInstrucciones),
            const SizedBox(height: 16),
            if (!_traeToken) ...[
              TextFormField(
                controller: _codigo,
                decoration: decoracionCuenta(t.campoCodigoCorreo, Icons.vpn_key_outlined),
                textInputAction: TextInputAction.next,
                validator: v.obligatorio,
              ),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _contrasena,
              decoration: decoracionCuenta(
                t.campoContrasenaNueva,
                Icons.lock_outline,
                sufijo: IconButton(
                  icon: Icon(_ocultar ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _ocultar = !_ocultar),
                ),
              ),
              obscureText: _ocultar,
              autofillHints: const [AutofillHints.newPassword],
              autofocus: _traeToken,
              textInputAction: TextInputAction.next,
              validator: v.longitudMinima(12),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _repetida,
              decoration: decoracionCuenta(t.campoRepetirContrasena, Icons.lock_reset_outlined),
              obscureText: _ocultar,
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _enviando ? null : _guardar(),
              validator: (x) => x == _contrasena.text ? null : t.validaContrasenasIguales,
            ),
            if (_error != null) ...[const SizedBox(height: 16), AvisoCuenta(_error!, error: true)],
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                onPressed: _enviando ? null : _guardar,
                child: _enviando
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : Text(t.botonRestablecer, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 8),
            if (_enlaceInvalido)
              TextButton(onPressed: () => context.go('/olvide-contrasena'), child: Text(t.restablecerPedirOtro)),
            TextButton(onPressed: () => context.go('/login'), child: Text(t.volverAlLogin)),
          ],
        ),
      ),
    );
  }
}
