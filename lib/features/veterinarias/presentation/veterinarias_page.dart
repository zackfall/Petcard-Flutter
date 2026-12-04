import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/adaptable.dart';
import '../../../shared/estado_carga.dart';
import '../data/veterinarias_repository.dart';
import '../domain/veterinaria.dart';
import 'veterinarias_view_model.dart';
import '../../../shared/avisos.dart';

/// Firma de la acción de guardar que recibe el formulario (la valida y
/// persiste el ViewModel; devuelve null si todo salió bien o el mensaje).
typedef GuardarVeterinaria = Future<String?> Function({
  required String nombre,
  String? telefono,
  String? direccion,
});

/// Contenedor CON estado de Veterinarias: crea su ViewModel con las
/// dependencias que entrega Provider. A la vista solo le pasa estado +
/// acciones (patrón de las demás pantallas del proyecto).
class VeterinariasPage extends StatelessWidget {
  const VeterinariasPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => VeterinariasViewModel(
        repositorio: ctx.read<VeterinariasRepository>(),
      ),
      child: Consumer<VeterinariasViewModel>(
        builder: (context, vm, _) => _VeterinariasContent(
          estado: vm.estado,
          onReintentar: vm.onReintentar,
          onEliminar: (id) async {
            final error = await vm.onEliminar(id);
            if (error != null && context.mounted) mostrarAviso(context, error);
          },
          onAgregar: () => _mostrarFormulario(context, onGuardar: vm.onGuardar),
        ),
      ),
    );
  }
}

/// Vista SIN estado de la lista de Veterinarias. Recibe estado inmutable +
/// callbacks; jamás un ViewModel.
class _VeterinariasContent extends StatelessWidget {
  const _VeterinariasContent({
    required this.estado,
    required this.onReintentar,
    required this.onEliminar,
    required this.onAgregar,
  });

  final VeterinariasUiState estado;
  final VoidCallback onReintentar;
  final ValueChanged<int> onEliminar;
  final VoidCallback onAgregar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final lista = estado.veterinarias;
    final hayDatos = lista.isNotEmpty;

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: onAgregar,
        tooltip: 'Agregar veterinaria',
        child: const Icon(Icons.add),
      ),
      body: _cuerpo(context, tema, lista, hayDatos),
    );
  }

  /// Carga → error con reintento → lista (con aviso si el refresco falló).
  Widget _cuerpo(
    BuildContext context,
    ThemeData tema,
    List<Veterinaria> lista,
    bool hayDatos,
  ) {
    if (estado.cargando && !hayDatos) return const CargaCentrada();
    if (estado.error != null && !hayDatos) {
      return ErrorCarga(mensaje: estado.error!, onReintentar: onReintentar);
    }
    return ContenidoAdaptable(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (estado.error != null)
            AvisoErrorCarga(mensaje: estado.error!, onReintentar: onReintentar),
          Text('Veterinarias registradas', style: tema.textTheme.titleLarge),
          const SizedBox(height: 8),
          if (lista.isEmpty)
            Text(
              'Aún no hay veterinarias registradas. Crea una con el botón +.',
              style: tema.textTheme.bodyMedium?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          for (final v in lista)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                child: Icon(Icons.local_hospital, size: 22),
              ),
              title: Text(
                v.nombre,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: v.lineaLista.isEmpty ? null : Text(v.lineaLista),
              trailing: IconButton(
                tooltip: 'Eliminar',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => onEliminar(v.id),
              ),
            ),
        ],
      ),
    );
  }
}

/// Abre el diálogo de alta. El formulario solo pinta y devuelve lo que
/// decide el ViewModel (mensaje de error o null = guardado).
Future<void> _mostrarFormulario(
  BuildContext context, {
  required GuardarVeterinaria onGuardar,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _FormularioVeterinaria(onGuardar: onGuardar),
  );
}

class _FormularioVeterinaria extends StatefulWidget {
  const _FormularioVeterinaria({required this.onGuardar});

  final GuardarVeterinaria onGuardar;

  @override
  State<_FormularioVeterinaria> createState() =>
      _FormularioVeterinariaState();
}

class _FormularioVeterinariaState extends State<_FormularioVeterinaria> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _direccion = TextEditingController();

  String? _error;
  bool _guardando = false;

  @override
  void dispose() {
    _nombre.dispose();
    _telefono.dispose();
    _direccion.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _guardando = true;
      _error = null;
    });
    final error = await widget.onGuardar(
      nombre: _nombre.text,
      telefono: _telefono.text,
      direccion: _direccion.text,
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _guardando = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final borde = OutlineInputBorder(borderRadius: BorderRadius.circular(8));
    return AlertDialog(
      title: const Text('Nueva Veterinaria'),
      content: SizedBox(
        width: 320,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              TextFormField(
                controller: _nombre,
                maxLines: 1,
                enabled: !_guardando,
                decoration: InputDecoration(
                  labelText: 'Nombre *',
                  hintText: 'Ej. Clínica Veterinaria Central',
                  border: borde,
                ),
                validator: (valor) =>
                    (valor == null || valor.trim().isEmpty)
                    ? 'El nombre es obligatorio.'
                    : null,
              ),
              TextFormField(
                controller: _telefono,
                maxLines: 1,
                enabled: !_guardando,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Teléfono (opcional)',
                  border: borde,
                ),
              ),
              TextFormField(
                controller: _direccion,
                maxLines: 1,
                enabled: !_guardando,
                decoration: InputDecoration(
                  labelText: 'Dirección (opcional)',
                  border: borde,
                ),
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _guardando ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _guardando ? null : _enviar,
          child: Text(_guardando ? 'Guardando...' : 'Guardar'),
        ),
      ],
    );
  }
}
