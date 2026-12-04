import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../shared/adaptable.dart';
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

    return LayoutBuilder(
      builder: (context, medidas) {
        // Pantalla estrecha: una sola columna, como siempre.
        if (!pantallaAncha(medidas.maxWidth)) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (estado.error != null) _aviso,
              ..._proximos(tema),
              const SizedBox(height: 16),
              ..._historial(tema),
            ],
          );
        }
        // Pantalla ancha: próximos e historial en dos columnas.
        return ContenidoAdaptable(
          anchoMaximo: 1100,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (estado.error != null) _aviso,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: _proximos(tema),
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: _historial(tema),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Aviso de fallo del refresco (la lista sigue visible debajo).
  Widget get _aviso => AvisoErrorCarga(
    mensaje: estado.error!,
    onReintentar: onReintentar,
  );

  /// Sección "Próximos Eventos de Salud": cabecera + lista.
  List<Widget> _proximos(ThemeData tema) => [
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
  ];

  /// Sección "Historial Reciente": cabecera con "Ver todos" + lista.
  List<Widget> _historial(ThemeData tema) => [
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
  ];
}
