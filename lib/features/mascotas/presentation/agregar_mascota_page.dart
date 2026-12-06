import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../shared/adaptable.dart';
import '../../../shared/avisos.dart';
import '../../../shared/colores_petcard.dart';
import '../../../shell/navegacion.dart';
import '../../../shell/rutas.dart';
import '../data/foto_store.dart';
import '../data/mascotas_repository.dart';
import 'agregar_mascota_view_model.dart';
import 'foto_mascota.dart';
import 'formato_peso.dart';
import 'validaciones_mascota.dart';

/// Contenedor CON estado de Agregar/Editar Mascota: crea su ViewModel con las
/// dependencias que entrega Provider, abre la galería y vuelve atrás al
/// guardar. A la vista solo le pasa estado + acciones.
class AgregarMascotaPage extends StatelessWidget {
  // Ahora puede recibir un "mascotaId" (el "?" significa que es opcional)
  const AgregarMascotaPage({super.key, this.mascotaId});

  /// null = mascota nueva; con id = mismo formulario en modo edición.
  /// Un solo formulario sirve para DOS cosas:
  //   - sin id → AGREGAR una mascota nueva
  //   - con id → EDITAR una mascota que ya existe
  final int? mascotaId;

  @override
  Widget build(BuildContext context) {
    final repositorio = context.read<MascotasRepository>();
    // Si hay id, busca esa mascota. Si no hay id, queda en null.
    final mascota = mascotaId == null
        ? null
        : repositorio.mascotaPorId(mascotaId!);

    // Caso raro: te pasaron un id pero esa mascota no existe (por ejemplo
    // se borró). Mostramos un mensaje en vez de dejar la pantalla rota.
    if (mascotaId != null && mascota == null) {
      return const ContenidoAdaptable(
        anchoMaximo: 600,
        child: Center(child: Text('No se encontró la mascota.')),
      );
    }

    // Crea el cerebro y lo deja disponible para esta pantalla.
    return ChangeNotifierProvider(
      create: (_) =>
          AgregarMascotaViewModel(repositorio: repositorio, mascota: mascota),
      // Consumer: "escucha al cerebro y redibuja si algo cambia".
      child: Consumer<AgregarMascotaViewModel>(
        // Ancho acotado: en tablet/escritorio el formulario queda centrado.
        builder: (context, vm, _) => ContenidoAdaptable(
          anchoMaximo: 600,
           // Dibuja el formulario y le pasa: el ESTADO (datos) y las ACCIONES.
          child: _AgregarMascotaContent(
            estado: vm.estado,
            // Cada vez que el usuario escribe, se avisa al cerebro.
            onNombreChange: vm.onNombreChange,
            onEspecieChange: vm.onEspecieChange,
            onRazaChange: vm.onRazaChange,
            onAniosChange: vm.onAniosChange,
            onMesesChange: vm.onMesesChange,
            onPesoChange: vm.onPesoChange,
            // Al tocar el cuadro de la foto, abre la galería.
            onElegirFoto: () => _elegirFoto(vm),
            onGuardar: () async {
              final guardada = await vm.onGuardar();
              if (!context.mounted) return;
              if (guardada) {
                mostrarAviso(
                  context,
                  vm.estado.esEdicion
                      ? 'Mascota actualizada correctamente.'
                      : 'Mascota guardada correctamente.',
                );
                // Vuelve atrás. "respaldo" = si no hay pantalla anterior a
                // la cual volver, va a la lista de Mascotas.
                volverAtras(context, respaldo: Rutas.mascotas);
              } else {
                // Si falló, muestra este error. El "??" significa
                // "si no hay mensaje de error, usa este otro".
                mostrarAviso(
                  context,
                  vm.estado.error ?? 'No se pudo guardar la mascota.',
                );
              }
            },
          ),
        ),
      ),
    );
  }
}

/// Abre la galería, copia la foto elegida al almacenamiento interno y borra
/// la anterior (si había).
Future<void> _elegirFoto(AgregarMascotaViewModel vm) async {
  // Abre la galería y espera a que el usuario elija.
  final elegida = await ImagePicker().pickImage(source: ImageSource.gallery);
  if (elegida == null) return;

  // En Chrome no hay carpetas internas de la app: se usa la ruta tal cual.
  if (kIsWeb) {
    vm.onFotoChange(elegida.path);
    return;
  }

  // La foto vieja, para borrarla después
  final anterior = vm.estado.fotoPath;
  try {
    final destino = await FotoStore.copiarFoto(elegida.path);
    await FotoStore.borrarFoto(anterior);
    vm.onFotoChange(destino);
  } catch (_) {
    // Si no se pudo copiar, se usa la ruta original para no perder la foto.
    vm.onFotoChange(elegida.path);
  }
}

/// Vista del formulario. Mantiene controladores y el `Form` para que el botón
/// "Listo" solo se habilite cuando todos los `validator` pasan.
class _AgregarMascotaContent extends StatefulWidget {
  const _AgregarMascotaContent({
    required this.estado,
    required this.onNombreChange,
    required this.onEspecieChange,
    required this.onRazaChange,
    required this.onAniosChange,
    required this.onMesesChange,
    required this.onPesoChange,
    required this.onElegirFoto,
    required this.onGuardar,
  });

  final AgregarMascotaUiState estado;
  final ValueChanged<String> onNombreChange;
  final ValueChanged<String> onEspecieChange;
  final ValueChanged<String> onRazaChange;
  final ValueChanged<String> onAniosChange;
  final ValueChanged<String> onMesesChange;
  final ValueChanged<String> onPesoChange;
  final VoidCallback onElegirFoto;
  final VoidCallback onGuardar;

  @override
  State<_AgregarMascotaContent> createState() => _AgregarMascotaContentState();
}

// LA MEMORIA Y EL DIBUJO DEL FORMULARIO
class _AgregarMascotaContentState extends State<_AgregarMascotaContent> {
  // La llave del formulario: sirve para decirle "revisa todos los campos".
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombre;
  late final TextEditingController _especie;
  late final TextEditingController _raza;
  late final TextEditingController _anios;
  late final TextEditingController _meses;
  late final TextEditingController _peso;
  late bool _valido;

   // initState: se ejecuta UNA sola vez, cuando nace la pantalla.
  @override
  void initState() {
    super.initState();
    final estado = widget.estado;
    // Cada caja nace con el texto que ya tenga el estado.
    // En mascota nueva están vacías; en editar vienen llenas.
    _nombre = TextEditingController(text: estado.nombre);
    _especie = TextEditingController(text: estado.especie);
    _raza = TextEditingController(text: estado.raza);
    _anios = TextEditingController(text: estado.edadAnios);
    _meses = TextEditingController(text: estado.edadMeses);
    _peso = TextEditingController(text: estado.pesoKg);
    _valido = _esValido();
  }

  @override
  // dispose: se ejecuta cuando la pantalla se cierra. Hay que "apagar" los
  // controladores, como cerrar la llave del agua, para no gastar memoria.
  void dispose() {
    _nombre.dispose();
    _especie.dispose();
    _raza.dispose();
    _anios.dispose();
    _meses.dispose();
    _peso.dispose();
    super.dispose();
  }

  // Revisa TODAS las reglas a la vez. Cada validarXxx devuelve null si
  // está bien, o un texto de error si está mal. Por eso se compara con null.
  // Solo si TODAS están bien, devuelve true.
  bool _esValido() =>
      validarNombre(_nombre.text) == null &&
      validarEspecie(_especie.text) == null &&
      validarAnios(_anios.text) == null &&
      validarMeses(_meses.text) == null &&
      edadTotalMeses(_anios.text, _meses.text) != null &&
      validarPeso(_peso.text) == null;

  // Se llama cada vez que se escribe algo. Recalcula si todo es válido
  // y, SOLO si cambió, redibuja (setState). Así no redibuja de más.
  // setState = "mi memoria cambió, vuelve a dibujarme".
  void _actualizarValidez() {
    final valido = _esValido();
    if (valido != _valido) setState(() => _valido = valido);
  }

  /// El error de edad total se muestra también en "Años" cuando corresponde.
  String? _validarAnios(String? valor) =>
      validarAnios(valor) ?? validarEdadTotal(valor ?? '', _meses.text);

  String? _validarMeses(String? valor) =>
      validarMeses(valor) ?? validarEdadTotal(_anios.text, valor ?? '');

  void _enviar() {
    // validate() revisa todos los campos y pinta de rojo los que estén mal.
    if (_formKey.currentState?.validate() != true) {
      _actualizarValidez();
      return; // Si algo está mal, NO guarda
    }
    widget.onGuardar();
  }

  // El dibujo del formulario
  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context); // Colores y estilos de la app
    final estado = widget.estado;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      // Form: agrupa todos los campos para poder revisarlos juntos.
      child: Form(
        key: _formKey, 
        // Los errores en rojo aparecen cuando el usuario ya tocó el campo,
        // no antes (para no asustar con rojo desde el inicio).
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Center(
              child: Semantics(
                button: true,
                label: 'Elegir foto de la mascota',
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: widget.onElegirFoto,
                  child: FotoMascota(
                    fotoPath: estado.fotoPath,
                    size: 76,
                    radio: 14,
                    icono: Icons.image_outlined,
                    tamanoIcono: 38,
                  ),
                ),
              ),
            ),
            Center(
              child: Text(
                'FOTO DE LA MASCOTA',
                style: tema.textTheme.labelMedium?.copyWith(
                  color: verdePetCard,
                  letterSpacing: 1,
                ),
              ),
            ),
            
            // ── CAMPOS ──
            // Cada campo recibe ahora 3 cosas nuevas:
            //   controller → su "control remoto"
            //   validator  → su regla (qué error mostrar si está mal)
            //   onChanged  → hace 2 cosas: avisa al cerebro Y recalcula
            //                si el formulario está válido
            _CampoTexto(
              etiqueta: 'Nombre',
              placeholder: 'Ej. Max, Luna, Bobby',
              controller: _nombre,
              validator: validarNombre,
              onChanged: (valor) {
                widget.onNombreChange(valor);
                _actualizarValidez();
              },
            ),
            _CampoTexto(
              etiqueta: 'Especie / Tipo',
              placeholder: 'Ej. Perro, Gato, Ave, etc.',
              controller: _especie,
              validator: validarEspecie,
              onChanged: (valor) {
                widget.onEspecieChange(valor);
                _actualizarValidez();
              },
            ),
            _CampoTexto(
              etiqueta: 'Raza',
              placeholder: 'Ej. Golden Retriever, Criollo',
              controller: _raza,
              onChanged: widget.onRazaChange,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Expanded(
                  child: _CampoTexto(
                    etiqueta: 'Años',
                    placeholder: 'Ej. 3',
                    controller: _anios,
                    validator: _validarAnios,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    onChanged: (valor) {
                      widget.onAniosChange(valor);
                      _actualizarValidez();
                    },
                  ),
                ),
                Expanded(
                  child: _CampoTexto(
                    etiqueta: 'Meses',
                    placeholder: '0 a 11',
                    controller: _meses,
                    validator: _validarMeses,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    onChanged: (valor) {
                      widget.onMesesChange(valor);
                      _actualizarValidez();
                    },
                  ),
                ),
              ],
            ),
            _CampoTexto(
              etiqueta: 'Peso (kg)',
              placeholder: 'Ej. 4.5',
              controller: _peso,
              validator: validarPeso,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [PesoInputFormatter()],
              onChanged: (valor) {
                widget.onPesoChange(valor);
                _actualizarValidez();
              },
            ),
            
            // ── MENSAJE DE ERROR ──
            // Solo aparece si el cerebro tiene un error (por ejemplo, falló
            // el guardado en internet).
            if (estado.error != null)
              Text(
                estado.error!,
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: tema.colorScheme.error,
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: FilledButton(
                onPressed: (_valido && !estado.guardando) ? _enviar : null,
                style: FilledButton.styleFrom(
                  backgroundColor: verdeBoton,
                  foregroundColor: tema.colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(estado.guardando ? 'Guardando...' : 'Listo ✓'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Campo del formulario: etiqueta arriba + recuadro con placeholder.
class _CampoTexto extends StatelessWidget {
  const _CampoTexto({
    required this.etiqueta,
    required this.placeholder,
    required this.controller,
    required this.onChanged,
    this.validator,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
  });

  final String etiqueta;
  final String placeholder;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final FormFieldValidator<String>? validator;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Text(etiqueta, style: Theme.of(context).textTheme.bodyMedium),
        TextFormField(
          controller: controller,
          validator: validator,
          onChanged: onChanged,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          decoration: InputDecoration(
            hintText: placeholder,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
      ],
    );
  }
}
