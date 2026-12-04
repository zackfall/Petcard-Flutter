import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../shared/adaptable.dart';
import '../../../shared/evento_ui.dart';
import '../../../shared/estado_carga.dart';
import '../../../shell/rutas.dart';
import '../../mascotas/data/mascotas_repository.dart';
import '../../veterinarias/data/veterinarias_repository.dart';
import 'eventos_pendientes_view_model.dart';
import 'nuevo_evento_page.dart';
import '../../../shared/avisos.dart';

/// Contenedor CON estado de Eventos pendientes (diseño screen-container-6):
/// crea su ViewModel con las dependencias que entrega Provider y navega a
/// Nuevo Evento / Veterinarias. A la vista solo le pasa estado + acciones.
class EventosPendientesPage extends StatelessWidget {
  const EventosPendientesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => EventosPendientesViewModel(
        repositorio: ctx.read<MascotasRepository>(),
        veterinarias: ctx.read<VeterinariasRepository>(),
      ),
      child: Consumer<EventosPendientesViewModel>(
        builder: (context, vm, _) => _PendientesContent(
          estado: vm.estado,
          onHecho: (id) async {
            final error = await vm.onHecho(id);
            if (error != null && context.mounted) mostrarAviso(context, error);
          },
          onEliminar: (id) async {
            final error = await vm.onEliminar(id);
            if (error != null && context.mounted) mostrarAviso(context, error);
          },
          onReintentar: vm.onReintentar,
          onCrearEvento: () => NuevoEventoPage.abrir(
            context,
            hayMascotas: vm.estado.hayMascotas,
          ),
          onAgregarVeterinaria: () => context.push(Rutas.veterinarias),
        ),
      ),
    );
  }
}

/// Vista SIN estado de Eventos pendientes. Recibe estado inmutable +
/// callbacks; jamás un ViewModel.
class _PendientesContent extends StatelessWidget {
  const _PendientesContent({
    required this.estado,
    required this.onHecho,
    required this.onEliminar,
    required this.onReintentar,
    required this.onCrearEvento,
    required this.onAgregarVeterinaria,
  });

  final PendientesUiState estado;
  final ValueChanged<int> onHecho;
  final ValueChanged<int> onEliminar;
  final VoidCallback onReintentar;
  final VoidCallback onCrearEvento;
  final VoidCallback onAgregarVeterinaria;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final hayDatos = estado.eventos.isNotEmpty;

    // Carga → error con reintento → lista (con aviso si el refresco falló).
    if (estado.cargando && !hayDatos) return const CargaCentrada();
    if (estado.error != null && !hayDatos) {
      return ErrorCarga(mensaje: estado.error!, onReintentar: onReintentar);
    }

    return Scaffold(
      // Botón verde único: al tocarlo se despliegan las opciones de creación
      // (evento o veterinaria) en vez de apilar botones en el AppBar.
      floatingActionButton: PopupMenuButton<String>(
        tooltip: 'Crear',
        onSelected: (opcion) {
          if (opcion == 'evento') {
            onCrearEvento();
          } else {
            onAgregarVeterinaria();
          }
        },
        itemBuilder: (context) => const [
          PopupMenuItem(
            value: 'evento',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add),
                SizedBox(width: 12),
                // Flexible: el menú está acotado a 256 px y el texto no
                // debe desbordar la fila.
                Flexible(
                  child: Text('Nuevo evento', overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'veterinaria',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.local_hospital),
                SizedBox(width: 12),
                Flexible(
                  child: Text(
                    'Nueva veterinaria',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
        // El FAB queda deshabilitado a propósito: el que abre el menú es el
        // PopupMenuButton que lo envuelve (patrón FAB + menú desplegable).
        child: const FloatingActionButton(
          onPressed: null,
          child: Icon(Icons.add),
        ),
      ),
      body: ContenidoAdaptable(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (estado.error != null)
              AvisoErrorCarga(
                mensaje: estado.error!,
                onReintentar: onReintentar,
              ),
            Text('Eventos Pendientes', style: tema.textTheme.titleLarge),
            const SizedBox(height: 12),
            if (!estado.cargando && estado.eventos.isEmpty)
              Text(
                'Sin pendientes. ¡Buen trabajo!',
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            for (final evento in estado.eventos) ...[
              EventoRow(
                titulo: evento.titulo,
                subtitulo: evento.subtitulo,
                detalle: evento.detalle,
                accion: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: false,
                      onChanged: (hecho) {
                        if (hecho == true) onHecho(evento.id);
                      },
                    ),
                    Text(
                      'Hecho (eliminar)',
                      style: tema.textTheme.labelLarge?.copyWith(
                        color: tema.colorScheme.primary,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Eliminar evento',
                      onPressed: () => onEliminar(evento.id),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}
