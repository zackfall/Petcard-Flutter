import 'package:flutter/foundation.dart';

import '../data/mascotas_repository.dart';
import '../domain/mascota.dart';
import 'formato_peso.dart';
import 'validaciones_mascota.dart';

/// Estado único de Agregar/Editar Mascota. Todo lo escrito se guarda como
/// texto; la edad y el peso se convierten a número solo para validar y guardar.
@immutable
class AgregarMascotaUiState {
  // Valores iniciales: todo vacío. Así nace el formulario de una mascota nueva.
  const AgregarMascotaUiState({
    this.mascotaId = 0,
    this.nombre = '',
    this.especie = '',
    this.raza = '',
    this.edadAnios = '',
    this.edadMeses = '',
    this.pesoKg = '',
    this.fotoPath,
    this.guardando = false,
    this.error,
  });

  /// 0 = mascota nueva; otro valor = edición de esa mascota.
  //  Así el formulario sabe en qué modo está:
  //   0      → estoy AGREGANDO
  //   otro   → estoy EDITANDO la mascota con ese id
  final int mascotaId;
  final String nombre;
  final String especie;
  final String raza;
  final String edadAnios;
  final String edadMeses;
  final String pesoKg;
  final String? fotoPath; // "?" = puede ser null (no hay foto)
  final bool guardando;
  final String? error;

  // Atajo: true si estamos editando. La pantalla lo usa para decir
  // "Mascota actualizada" o "Mascota guardada".
  bool get esEdicion => mascotaId != 0;

  /// null si está vacío, no es número o es negativo.
  int? get edadAniosInt {
    final n = int.tryParse(edadAnios.trim());
    return (n != null && n >= 0) ? n : null;
  }

  /// null si está vacío, no es número o no está entre 0 y 11.
  int? get edadMesesInt {
    final texto = edadMeses.trim();
    if (texto.isEmpty) return 0;
    final n = int.tryParse(texto);
    return (n != null && n >= 0 && n <= 11) ? n : null;
  }

  /// Edad total en meses (años * 12 + meses); null si es 0 o inválida.
  int? get edadMesesTotal {
    final anios = edadAniosInt ?? (edadAnios.trim().isEmpty ? 0 : null);
    final meses = edadMesesInt;
    if (anios == null || meses == null) return null;
    final total = anios * 12 + meses;
    return total > 0 ? total : null;
  }

  /// null si no hay peso o no es positivo; admite coma decimal.
  double? get pesoKgDouble {
    var texto = pesoKg.trim().replaceAll(',', '.');
    if (texto.endsWith('.')) texto = texto.substring(0, texto.length - 1);
    final n = double.tryParse(texto);
    return (n != null && n > 0) ? n : null;
  }

  /// Habilita el botón "Listo ✓" (la foto es opcional).
  // Ahora usa las reglas de validaciones_mascota.dart. Cada validarXxx
  // devuelve null si está bien. Solo si TODAS están bien (y no se está
  // guardando ya), devuelve true.
  bool get puedeGuardar =>
      validarNombre(nombre) == null &&
      validarEspecie(especie) == null &&
      validarAnios(edadAnios) == null &&
      validarMeses(edadMeses) == null &&
      edadMesesTotal != null &&
      validarPeso(pesoKg) == null &&
      !guardando;

  /// `fotoPath` y `error` van como función para poder poner null a propósito:
  /// `copyWith(error: () => null)` borra el error; omitirlo lo deja igual.
  AgregarMascotaUiState copyWith({
    int? mascotaId,
    String? nombre,
    String? especie,
    String? raza,
    String? edadAnios,
    String? edadMeses,
    String? pesoKg,
    String? Function()? fotoPath,
    bool? guardando,
    String? Function()? error,
  }) {
    return AgregarMascotaUiState(
      // "dato ?? this.dato" = "si me pasaron uno nuevo úsalo, si no, deja el que había"
      mascotaId: mascotaId ?? this.mascotaId,
      nombre: nombre ?? this.nombre,
      especie: especie ?? this.especie,
      raza: raza ?? this.raza,
      edadAnios: edadAnios ?? this.edadAnios,
      edadMeses: edadMeses ?? this.edadMeses,
      pesoKg: pesoKg ?? this.pesoKg,
      fotoPath: fotoPath != null ? fotoPath() : this.fotoPath,
      guardando: guardando ?? this.guardando,
      error: error != null ? error() : this.error,
    );
  }
}

// EL ViewModel = el cerebro
// Guarda el estado, recibe lo que escribe el usuario y manda a guardar.
// "extends ChangeNotifier" = puede gritar "¡cambió algo!" (notifyListeners).
class AgregarMascotaViewModel extends ChangeNotifier {
  /// Con [mascota] el formulario arranca en modo edición y precargado.
  AgregarMascotaViewModel({required this._repositorio, Mascota? mascota})
    : _estado = mascota == null
          // No hay mascota → formulario vacío (agregar)
          ? const AgregarMascotaUiState()
          // Sí hay mascota → se copian sus datos al formulario (editar)
          : AgregarMascotaUiState(
              mascotaId: mascota.id,
              nombre: mascota.nombre,
              especie: mascota.especie,
              raza: mascota.raza,
              edadAnios: '${mascota.ageMonths ~/ 12}',
              edadMeses: '${mascota.ageMonths % 12}',
              pesoKg: mascota.pesoKg?.toString() ?? '',
              fotoPath: mascota.fotoPath,
            );

  final MascotasRepository _repositorio;
  AgregarMascotaUiState _estado;
  bool _liberado = false;

  // Para que la pantalla pueda LEER el estado (pero no cambiarlo directamente).
  AgregarMascotaUiState get estado => _estado;

  // Grita "¡cambió algo!" pero SOLO si la pantalla sigue viva.
  // Si ya se cerró, gritar daría error.
  void _notificar() {
    if (!_liberado) notifyListeners();
  }

  /// Aplica el cambio y borra el error en cuanto el usuario toca un campo.
  void _cambiar(AgregarMascotaUiState Function(AgregarMascotaUiState) cambio) {
    _estado = cambio(_estado).copyWith(error: () => null);
    _notificar();
  }

  // Cada una dice: "cambia solo ESTE dato en el estado".
  // (Estas son las que la pantalla recibe como onNombreChange, etc.)
  void onNombreChange(String valor) =>
      _cambiar((e) => e.copyWith(nombre: valor));

  void onEspecieChange(String valor) =>
      _cambiar((e) => e.copyWith(especie: valor));

  void onRazaChange(String valor) => _cambiar((e) => e.copyWith(raza: valor));

  // Años: quita todo lo que NO sea número ([^0-9] = "cualquier cosa que
  // no sea un dígito") por si alguien pega texto con letras.
  void onAniosChange(String valor) => _cambiar(
    (e) => e.copyWith(edadAnios: valor.replaceAll(RegExp(r'[^0-9]'), '')),
  );

  void onMesesChange(String valor) => _cambiar(
    (e) => e.copyWith(edadMeses: valor.replaceAll(RegExp(r'[^0-9]'), '')),
  );

  void onPesoChange(String valor) =>
      _cambiar((e) => e.copyWith(pesoKg: formatearPeso(valor)));

  void onFotoChange(String? ruta) =>
      _cambiar((e) => e.copyWith(fotoPath: () => ruta));

  /// Devuelve true si la mascota quedó guardada (la página entonces vuelve
  /// atrás). En edición actualiza la fila existente y refresca el repositorio.
  Future<bool> onGuardar() async {
    final actual = _estado;
    // // Seguro extra: si por alguna razón no se puede guardar, no hacemos nada.
    if (!actual.puedeGuardar) return false;

    // 1. Mostramos "Guardando..." y borramos errores viejos.
    _estado = actual.copyWith(guardando: true, error: () => null);
    _notificar();
    // "try / catch" = intenta esto; si algo falla, pasa al catch.
    try {
      // 2. Armamos la Mascota con los datos del formulario.
      // Los textos se convierten a lo que necesita cada campo.
      // El "!" en edadMesesTotal! significa "ya sé que no es null",
      // porque puedeGuardar ya lo comprobó.
      final mascota = Mascota(
        id: actual.mascotaId,
        nombre: actual.nombre.trim(),
        especie: actual.especie.trim(),
        raza: actual.raza.trim(),
        ageMonths: actual.edadMesesTotal!,
        fotoPath: actual.fotoPath,
        pesoKg: actual.pesoKgDouble,
      );

      if (actual.esEdicion) {
        await _repositorio.updatePet(mascota);
      } else {
        await _repositorio.guardarMascota(mascota);
      }

      // Si salió bien: quitamos "Guardando..." y avisamos con true.
      _estado = _estado.copyWith(guardando: false);
      _notificar();
      return true;
    } catch (_) {
      // Algo falló (sin internet, por ejemplo): guardamos un mensaje de
      // error, que la pantalla mostrará, y avisamos con false.
      _estado = _estado.copyWith(
        guardando: false,
        error: () => actual.esEdicion
            ? 'No se pudo actualizar la mascota. Inténtalo de nuevo.'
            : 'No se pudo guardar la mascota. Inténtalo de nuevo.',
      );
      _notificar();
      return false;
    }
  }

  // dispose: se ejecuta cuando la pantalla se cierra. Marcamos que ya no hay
  // nadie escuchando, para que _notificar() no grite en vano.
  @override
  void dispose() {
    _liberado = true;
    super.dispose();
  }
}
