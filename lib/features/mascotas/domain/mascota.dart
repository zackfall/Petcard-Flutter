import 'package:flutter/foundation.dart';

import '../../../shared/fechas.dart';

/// Una mascota del usuario (equivale a `MascotaEntity` en Android).
// @immutable = "una vez creada, esta mascota NO se modifica".
// Para cambiar algo se crea otra mascota con copyWith (más abajo).
@immutable
class Mascota {
  const Mascota({
    this.id = 0,
    required this.nombre,
    required this.especie,
    required this.raza,
    required this.ageMonths,
    this.fotoPath,
    this.pesoKg,
  });

  /// 0 = aún sin guardar; el repositorio asigna el id real.
  // Una mascota que acabas de llenar en el formulario todavía no tiene id.
  // Supabase se lo inventa al guardarla. Por eso vale 0 hasta entonces.
  final int id;
  final String nombre;
  final String especie;
  final String raza;

  /// Edad interna en meses (columna `age_months` en Supabase).
  // La edad se guarda en UN solo número: meses.
  // Ejemplo: 2 años y 3 meses = 27. Es más fácil de guardar y comparar
  // que dos números separados.
  final int ageMonths;
  final String? fotoPath;
  final double? pesoKg;

  // copyWith: "hazme una COPIA de esta mascota, cambiando solo lo que te diga"
  // Es el copy() de las data class de Kotlin.
  Mascota copyWith({
    int? id,
    String? nombre,
    String? especie,
    String? raza,
    int? ageMonths,
    String? Function()? fotoPath,
    double? Function()? pesoKg,
  }) => Mascota(
    // "dato ?? this.dato" = "si me pasaron uno nuevo úsalo;
    // si no, deja el que ya tenía"
    id: id ?? this.id,
    nombre: nombre ?? this.nombre,
    especie: especie ?? this.especie,
    raza: raza ?? this.raza,
    ageMonths: ageMonths ?? this.ageMonths,
    fotoPath: fotoPath != null ? fotoPath() : this.fotoPath,
    pesoKg: pesoKg != null ? pesoKg() : this.pesoKg,
  );

  /// Subtítulo del perfil: "Golden Retriever • 3 años".
  String get lineaPerfil {
    return [raza.trim(), formatAge(ageMonths)]
        .where((t) => t.isNotEmpty)
        .join(' • ');
  }
}
