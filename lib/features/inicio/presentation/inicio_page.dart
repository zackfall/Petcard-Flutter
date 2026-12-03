import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../shared/colores_petcard.dart';
import '../../../shared/estado_carga.dart';
import '../../../shell/rutas.dart';
import '../../mascotas/data/mascotas_repository.dart';
import 'inicio_view_model.dart';

/// Contenedor CON estado de Inicio: crea su ViewModel con las dependencias
/// que entrega Provider y navega a Eventos pendientes. A la vista solo le
/// pasa estado + acciones.
class InicioPage extends StatelessWidget {
  const InicioPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) =>
          InicioViewModel(repositorio: ctx.read<MascotasRepository>()),
      child: Consumer<InicioViewModel>(
        builder: (context, vm, _) => _InicioContent(
          estado: vm.estado,
          // Igual que antes: quita la pila y deja la pestaña Salud activa.
          onVerTodos: () => context.go(Rutas.eventosPendientes),
          onReintentar: vm.onReintentar,
        ),
      ),
    );
  }
}

/// Vista SIN estado de Inicio. Recibe estado inmutable + callbacks;
/// jamás un ViewModel.
class _InicioContent extends StatelessWidget {
  const _InicioContent({
    required this.estado,
    required this.onVerTodos,
    required this.onReintentar,
  });

  final InicioUiState estado;
  final VoidCallback onVerTodos;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final sinDatos = estado.proximos.isEmpty && estado.historial.isEmpty;

    // Carga → error con reintento → contenido (con aviso si algo falló).
    if (estado.cargando && sinDatos) return const CargaCentrada();
    if (estado.error != null && sinDatos) {
      return ErrorCarga(mensaje: estado.error!, onReintentar: onReintentar);
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (estado.error != null)
          AvisoErrorCarga(mensaje: estado.error!, onReintentar: onReintentar),
        Text(
          'Próximos Eventos de Salud',
          style: tema.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        if (estado.proximos.isEmpty) const Text('No tienes eventos próximos.'),
        for (final e in estado.proximos)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const CircleAvatar(child: Icon(Icons.pets)),
            title: Text(
              e.titulo,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(e.mascota),
            trailing: const Icon(Icons.info_outline),
          ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                'Historial Reciente',
                style: tema.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton(onPressed: onVerTodos, child: const Text('Ver todos')),
          ],
        ),
        if (estado.historial.isEmpty) const Text('Aún no hay historial.'),
        for (final e in estado.historial)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: const Icon(Icons.check, color: verdePetCard),
            title: Text(e.titulo),
            subtitle: Text(e.mascota),
            trailing: Text(e.fechaTexto ?? '', style: tema.textTheme.bodySmall),
          ),
      ],
    );
  }
}
