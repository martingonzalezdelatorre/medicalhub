import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import 'fondo_login.dart';

/// Marco de las pantallas públicas de cuenta (recuperar/restablecer contraseña): el fondo del login con una tarjeta centrada.
class MarcoAutenticacion extends StatelessWidget {
  const MarcoAutenticacion({super.key, required this.titulo, required this.child});

  final String titulo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final tema = Theme.of(context);
    return Scaffold(
      body: FondoLoginAnimado(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.monitor_heart_outlined, size: 44, color: Colors.white),
                    const SizedBox(height: 8),
                    Text(t.tituloApp, style: tema.textTheme.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 24),
                    Card(
                      elevation: 8,
                      shadowColor: Colors.black38,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(titulo, style: tema.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700), textAlign: TextAlign.center),
                            const SizedBox(height: 16),
                            child,
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Aviso en línea con el estilo de error o de información de las pantallas de cuenta.
class AvisoCuenta extends StatelessWidget {
  const AvisoCuenta(this.texto, {super.key, this.error = false});

  final String texto;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final fondo = error ? esquema.errorContainer : esquema.primaryContainer;
    final color = error ? esquema.onErrorContainer : esquema.onPrimaryContainer;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(error ? Icons.error_outline : Icons.mark_email_read_outlined, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(texto, style: TextStyle(color: color))),
        ],
      ),
    );
  }
}

InputDecoration decoracionCuenta(String etiqueta, IconData icono, {Widget? sufijo}) => InputDecoration(
      labelText: etiqueta,
      prefixIcon: Icon(icono),
      suffixIcon: sufijo,
      filled: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    );
