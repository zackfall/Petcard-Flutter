import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../notifications/notificaciones.dart';
import '../../../shared/adaptable.dart';
import '../../../shared/evento_ui.dart';
import '../../../shared/estado_carga.dart';
import '../../../shared/fechas.dart';
import '../../mascotas/data/mascotas_repository.dart';
import '../../veterinarias/data/veterinarias_repository.dart';
import 'calendario_view_model.dart';

const _diasSemana = ['Do', 'Lu', 'Ma', 'Mi', 'Ju', 'Vi', 'Sá'];

/// Contenedor CON estado del Calendario (diseño screen-container-5):
/// crea su ViewModel con Provider y traduce las acciones puntuales en
/// programar/cancelar avisos. A la vista solo le pasa estado + acciones.
class CalendarioPage extends StatelessWidget {
  const CalendarioPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => CalendarioViewModel(
        repositorio: ctx.read<MascotasRepository>(),
        veterinarias: ctx.read<VeterinariasRepository>(),
      ),
      child: Consumer<CalendarioViewModel>(
        builder: (context, vm, _) => _CalendarioContent(
          estado: vm.estado,
          onMesAnterior: vm.onMesAnterior,
          onMesSiguiente: vm.onMesSiguiente,
          onDiaElegido: vm.onDiaElegido,
          onReintentar: vm.onReintentar,
          onAlternarRecordatorio: (id) async {
            final accion = await vm.onAlternarRecordatorio(id);
            switch (accion) {
              case ProgramarAviso():
                await Notificaciones.programar(
                  eventoId: accion.eventoId,
                  titulo: accion.titulo,
                  detalle: 'Tienes un evento de salud hoy.',
                  trigger: accion.trigger,
                );
              case CancelarAviso():
                await Notificaciones.cancelar(accion.eventoId);
              case null:
                break;
            }
          },
        ),
      ),
    );
  }
}

/// Vista SIN estado del Calendario. Recibe estado inmutable + callbacks;
/// jamás un ViewModel.
class _CalendarioContent extends StatelessWidget {
  const _CalendarioContent({
    required this.estado,
    required this.onMesAnterior,
    required this.onMesSiguiente,
    required this.onDiaElegido,
    required this.onReintentar,
    required this.onAlternarRecordatorio,
  });

  final CalendarioUiState estado;
  final VoidCallback onMesAnterior;
  final VoidCallback onMesSiguiente;
  final ValueChanged<DateTime> onDiaElegido;
  final VoidCallback onReintentar;
  final ValueChanged<int> onAlternarRecordatorio;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return LayoutBuilder(
      builder: (context, medidas) {
        // Pantalla estrecha: calendario arriba y eventos del día debajo.
        if (!pantallaAncha(medidas.maxWidth)) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ..._estadoCarga(),
              ..._calendario(tema),
              ..._eventosDelDia(tema),
            ],
          );
        }
        // Pantalla ancha: calendario a la izquierda y eventos a la derecha.
        return ContenidoAdaptable(
          anchoMaximo: 1100,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ..._estadoCarga(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: _calendario(tema),
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: _eventosDelDia(tema),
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

  /// Fallo de la última carga: aviso con reintento (la grilla local sigue
  /// visible) o barra de progreso mientras se reintenta.
  List<Widget> _estadoCarga() => [
    if (estado.error != null)
      AvisoErrorCarga(mensaje: estado.error!, onReintentar: onReintentar)
    else if (estado.cargando)
      const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: LinearProgressIndicator(),
      ),
  ];

  /// Navegación del mes, encabezado de días y grilla mensual.
  List<Widget> _calendario(ThemeData tema) {
    final celdas = estado.celdas;
    return [
      Row(
        children: [
          IconButton(
            tooltip: 'Mes anterior',
            onPressed: onMesAnterior,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(
              '${nombreMes(estado.anio, estado.mes)} ${estado.anio}',
              style: tema.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
          ),
          IconButton(
            tooltip: 'Mes siguiente',
            onPressed: onMesSiguiente,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          for (final d in _diasSemana)
            Expanded(
              child: Text(
                d,
                style: tema.textTheme.labelLarge?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
      const SizedBox(height: 4),
      // Grilla mensual: filas de 7 celdas (la última se completa con huecos).
      for (var i = 0; i < celdas.length; i += 7) ...[
        Row(
          children: [
            for (final celda in celdas.skip(i).take(7))
              Expanded(
                child: Center(
                  child: _CeldaDia(celda: celda, onElegido: onDiaElegido),
                ),
              ),
            for (var j = celdas.skip(i).take(7).length; j < 7; j++)
              const Expanded(child: SizedBox()),
          ],
        ),
        const SizedBox(height: 2),
      ],
      const SizedBox(height: 12),
    ];
  }

  /// Título del día elegido y sus eventos con su recordatorio.
  List<Widget> _eventosDelDia(ThemeData tema) {
    final dia = estado.diaSeleccionado;
    return [
      Text(
        'Eventos para hoy (${dia.day} de ${nombreMes(dia.year, dia.month)})',
        style: tema.textTheme.titleMedium,
      ),
      const SizedBox(height: 12),
      if (estado.eventos.isEmpty)
        Text(
          'Sin eventos este día.',
          style: tema.textTheme.bodyMedium?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
      for (final evento in estado.eventos) ...[
        EventoRow(
          titulo: evento.titulo,
          subtitulo: evento.subtitulo,
          detalle: evento.detalle,
          accion: IconButton(
            tooltip: 'Alternar recordatorio',
            onPressed: () => onAlternarRecordatorio(evento.id),
            icon: Icon(
              Icons.notifications,
              color: evento.tieneRecordatorio
                  ? tema.colorScheme.primary
                  : tema.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }
}

/// Celda circular de 40 con el número del día y el punto de eventos.
class _CeldaDia extends StatelessWidget {
  const _CeldaDia({required this.celda, required this.onElegido});

  final CeldaDia celda;
  final ValueChanged<DateTime> onElegido;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final numero = celda.numero;
    if (numero == null) return const SizedBox(width: 40, height: 40);

    final fondo = celda.seleccionado
        ? tema.colorScheme.primaryContainer
        : celda.esHoy
        ? tema.colorScheme.secondaryContainer
        : tema.colorScheme.surface;

    return SizedBox(
      width: 40,
      height: 40,
      child: Material(
        color: fondo,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: celda.fecha != null ? () => onElegido(celda.fecha!) : null,
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('$numero', style: tema.textTheme.bodyMedium),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: celda.tieneEventos
                        ? tema.colorScheme.primary
                        : tema.colorScheme.surface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
