import 'package:flutter/material.dart';

/// Estado de error de una carga remota, centrado: ícono + mensaje + botón
/// "Reintentar". Lo usan las pantallas cuya lista quedó vacía porque la
/// consulta al servicio remoto falló (documento: "ofrecer una opción de
/// reintento cuando corresponda").
class ErrorCarga extends StatelessWidget {
  const ErrorCarga({
    super.key,
    required this.mensaje,
    required this.onReintentar,
  });

  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off,
              size: 48,
              color: tema.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              onPressed: onReintentar,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Aviso compacto (banner) para cuando SÍ hay datos en pantalla pero el
/// último intento de recarga falló: no se oculta lo ya cargado y se ofrece
/// reintentar en línea.
class AvisoErrorCarga extends StatelessWidget {
  const AvisoErrorCarga({
    super.key,
    required this.mensaje,
    required this.onReintentar,
  });

  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tema.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 20, color: tema.colorScheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              mensaje,
              style: tema.textTheme.bodySmall?.copyWith(
                color: tema.colorScheme.onErrorContainer,
              ),
            ),
          ),
          TextButton(
            onPressed: onReintentar,
            child: Text(
              'Reintentar',
              style: TextStyle(color: tema.colorScheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

/// Spinner centrado para la primera carga (o un reintento sin datos).
class CargaCentrada extends StatelessWidget {
  const CargaCentrada({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: CircularProgressIndicator(),
      ),
    );
  }
}
