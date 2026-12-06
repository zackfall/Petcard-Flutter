import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../shared/adaptable.dart';
import '../../../shared/colores_petcard.dart';
import '../../../shared/estado_carga.dart';
import '../../../shared/fechas.dart';
import '../../../shell/rutas.dart';
import '../data/mascotas_repository.dart';
import '../domain/evento.dart';
import 'foto_mascota.dart';
import 'perfil_mascota_view_model.dart';

/// Contenedor CON estado del Perfil de Mascota. El `mascotaId` llega como
/// argumento de la ruta (ver `petcard_shell.dart`).
class PerfilMascotaPage extends StatelessWidget {
  // "required this.mascotaId" = es obligatorio decir de QUÉ mascota es el perfil.
  const PerfilMascotaPage({super.key, required this.mascotaId});

  final int mascotaId;

  @override
  Widget build(BuildContext context) {
    // ChangeNotifierProvider: crea el cerebro y lo deja disponible para esta
    // pantalla. Cuando la pantalla se cierra, lo destruye solo.
    return ChangeNotifierProvider(
      create: (ctx) => PerfilMascotaViewModel(
        repositorio: ctx.read<MascotasRepository>(),
        mascotaId: mascotaId,
      ),
      // Consumer: "quédate escuchando el view model; si avisa que algo cambió,
      // vuelve a dibujar lo de adentro".
      child: Consumer<PerfilMascotaViewModel>(
        // ContenidoAdaptable: en tablet o Chrome, el contenido queda
        // centrado y no se estira por toda la pantalla.
        builder: (context, vm, _) => ContenidoAdaptable(
          child: _PerfilMascotaContent(
            estado: vm.estado,
            // Al tocar "+ Nuevo Evento", va a esa pantalla.
            // "push" = la pone ENCIMA de esta; luego puedes volver atrás.
            onNuevoEvento: () => context.push(Rutas.nuevoEvento),
            // Al tocar "Reintentar", se le pide al cerebro que vuelva a
            // descargar los datos. Se pasa la función sin los paréntesis:
            // no se llama ahora, se llama cuando el usuario toque el botón.
            onReintentar: vm.onReintentar,
          ),
        ),
      ),
    );
  }
}

/// Vista SIN estado del perfil. Recibe estado inmutable + callbacks.
class _PerfilMascotaContent extends StatelessWidget {
  const _PerfilMascotaContent({
    required this.estado,
    required this.onNuevoEvento,
    required this.onReintentar,
  });

  final PerfilMascotaUiState estado;
  final VoidCallback onNuevoEvento;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final mascota = estado.mascota;

    // SingleChildScrollView: permite hacer scroll si el perfil no cabe.
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      // SizedBox con "double.infinity" = que ocupe todo el ancho disponible.
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            // CASO 1: se están descargando los datos → círculo girando
            if (estado.cargando) ...[
              const SizedBox(height: 48),
              const CircularProgressIndicator(),
            ] 
            // CASO 2: la descarga FALLÓ y no hay mascota que mostrar
            // (sin internet, por ejemplo) → mensaje de error con botón.
            else if (mascota == null && estado.error != null) ...[
              // La carga falló y no hay datos: error con reintento.
              ErrorCarga(mensaje: estado.error!, onReintentar: onReintentar),
            ] 
            // CASO 3: la descarga salió bien, pero no existe esa mascota
            // (por ejemplo, se borró) → mensaje simple.
            else if (mascota == null) ...[
              const SizedBox(height: 48),
              Text(
                'No se encontró la mascota.',
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyLarge?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ] 
            // CASO 4: todo bien, hay mascota → el perfil completo.
            else ...[
              if (estado.error != null)
                AvisoErrorCarga(
                  mensaje: estado.error!,
                  onReintentar: onReintentar,
                ),
              FotoMascota(
                fotoPath: mascota.fotoPath,
                size: 96,
                colorBorde: verdePetCard.withValues(alpha: 0.35),
              ),
              const SizedBox(height: 12),
              Text(
                mascota.nombre,
                textAlign: TextAlign.center,
                style: tema.textTheme.headlineSmall?.copyWith(
                  color: verdePetCard,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                estado.subtitulo,
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyMedium,
              ),
              TextButton(
                onPressed: onNuevoEvento,
                child: Text(
                  '+ Nuevo Evento',
                  style: tema.textTheme.bodyLarge?.copyWith(
                    color: verdePetCard,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Historial de Eventos',
                    style: tema.textTheme.titleMedium,
                  ),
                ),
              ),
              if (estado.eventos.isEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Aún no hay eventos registrados.',
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: tema.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
               // Por CADA evento de la lista, dibuja una fila del historial.
              for (final evento in estado.eventos)
                _ItemHistorial(evento: evento),
            ],
          ],
        ),
      ),
    );
  }
}

/// Fila del historial: círculo hueco + título, fecha en verde y detalle.
class _ItemHistorial extends StatelessWidget {
  const _ItemHistorial({required this.evento});

  final Evento evento;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 4),
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: verdePetCard, width: 2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                // 1. El título del evento (ej. "Vacuna antirrábica")
                Text(evento.titulo, style: tema.textTheme.titleSmall),
                // 2. La fecha en verde (ej. "24 oct 2026")
                Text(
                  formatearFecha(evento.fecha),
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: verdePetCard,
                  ),
                ),
                Text(
                  _detalleDe(evento),
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Notas → lugar → etiqueta del tipo (la primera que no esté vacía).
String _detalleDe(Evento evento) {
  // "?." = "si hay notas, quítales los espacios; si no, queda null".
  final notas = evento.notas?.trim();
  // Si hay notas y no están vacías, ese es el detalle y se termina aquí.
  if (notas != null && notas.isNotEmpty) return notas;
  final lugar = evento.lugar?.trim();
  if (lugar != null && lugar.isNotEmpty) return lugar;
  // Si no hay notas ni lugar, se usa el nombre del tipo de evento.
  return evento.tipo.etiqueta;
}
