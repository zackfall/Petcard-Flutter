import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../shared/adaptable.dart';
import '../../../shared/colores_petcard.dart';
import '../../../shared/estado_carga.dart';
import '../../../shell/rutas.dart';
import '../data/mascotas_repository.dart';
import 'foto_mascota.dart';
import 'mascotas_view_model.dart';
import '../../../shared/avisos.dart';

/// Contenedor CON estado de Mascotas: crea su ViewModel con las dependencias
/// que entrega Provider y navega al perfil / formularios. A la vista solo le
/// pasa estado + acciones.
class MascotasPage extends StatelessWidget {
  const MascotasPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) =>
          MascotasViewModel(repositorio: ctx.read<MascotasRepository>()),
      child: Consumer<MascotasViewModel>(
        builder: (context, vm, _) => _MascotasContent(
          estado: vm.estado,
          onAgregar: () => context.push(Rutas.agregarMascota),
          // Igual que en Kotlin: "Editar" abre el perfil.
          onAbrirPerfil: (id) => context.push(Rutas.perfilMascota(id)),
          onNuevoEvento: () => context.push(Rutas.nuevoEvento),
          onEliminar: (id) async {
            final error = await vm.onEliminar(id);
            if (error != null && context.mounted) mostrarAviso(context, error);
          },
          onReintentar: vm.onReintentar,
        ),
      ),
    );
  }
}

/// Vista SIN estado de la lista de Mascotas. Recibe estado inmutable +
/// callbacks; jamás un ViewModel.
class _MascotasContent extends StatelessWidget {
  const _MascotasContent({
    required this.estado,
    required this.onAgregar,
    required this.onAbrirPerfil,
    required this.onNuevoEvento,
    required this.onEliminar,
    required this.onReintentar,
  });

  final MascotasUiState estado;
  final VoidCallback onAgregar;
  final ValueChanged<int> onAbrirPerfil;
  final VoidCallback onNuevoEvento;
  final ValueChanged<int> onEliminar;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final hayDatos = estado.mascotas.isNotEmpty;

    // Material propio: el ColoredBox del Scaffold taparía el ink splash
    // del ListTile (assert de Flutter en modo debug).
    return Material(
      color: Colors.transparent,
      child: _cuerpo(tema, hayDatos),
    );
  }

  /// Carga → error con reintento → lista (con aviso si el refresco falló).
  /// En pantalla ancha las mascotas se reparten en dos columnas.
  Widget _cuerpo(ThemeData tema, bool hayDatos) {
    if (estado.cargando && !hayDatos) return const CargaCentrada();
    if (estado.error != null && !hayDatos) {
      return ErrorCarga(mensaje: estado.error!, onReintentar: onReintentar);
    }
    return LayoutBuilder(
      builder: (context, medidas) {
        final esAncha = pantallaAncha(medidas.maxWidth);
        final lista = estado.mascotas;
        final mitad = (lista.length + 1) ~/ 2;
        return ContenidoAdaptable(
          anchoMaximo: esAncha ? 1100 : 840,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (estado.error != null)
                AvisoErrorCarga(
                  mensaje: estado.error!,
                  onReintentar: onReintentar,
                ),
              Center(
                child: TextButton.icon(
                  onPressed: onAgregar,
                  icon: const Icon(Icons.add, color: verdePetCard),
                  label: const Text(
                    'Agregar Mascota',
                    style: TextStyle(
                      color: verdePetCard,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text('Tus Mascotas', style: tema.textTheme.titleMedium),
              const SizedBox(height: 8),
              if (lista.isEmpty)
                const Text('Aún no tienes mascotas registradas.')
              else ...[
                if (!esAncha)
                  for (final m in lista) _filaMascota(m)
                else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final m in lista.take(mitad)) _filaMascota(m),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final m in lista.skip(mitad)) _filaMascota(m),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }

  /// Fila de la lista: avatar, nombre, próximo evento y acciones.
  Widget _filaMascota(MascotaItem m) => ListTile(
    contentPadding: EdgeInsets.zero,
    // Avatar con la foto de la lista (si no hay, ícono de patas).
    leading: FotoMascota(fotoPath: m.fotoPath, size: 40, tamanoIcono: 22),
    title: Text(
      m.nombre,
      style: const TextStyle(fontWeight: FontWeight.bold),
    ),
    subtitle: Text(m.proximo),
    onTap: () => onAbrirPerfil(m.id),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Editar',
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => onAbrirPerfil(m.id),
        ),
        IconButton(
          tooltip: 'Agregar evento',
          icon: const Icon(Icons.add),
          onPressed: onNuevoEvento,
        ),
        IconButton(
          tooltip: 'Eliminar',
          icon: const Icon(Icons.delete_outline),
          onPressed: () => onEliminar(m.id),
        ),
      ],
    ),
  );
}
