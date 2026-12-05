import 'package:flutter/foundation.dart';

import '../../../shared/fechas.dart';

/// Una mascota del usuario (equivale a `MascotaEntity` en Android).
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
  final int id;
  final String nombre;
  final String especie;
  final String raza;

  /// Edad interna en meses (columna `age_months` en Supabase).
  final int ageMonths;
  final String? fotoPath;
  final double? pesoKg;

  Mascota copyWith({
    int? id,
    String? nombre,
    String? especie,
    String? raza,
    int? ageMonths,
    String? Function()? fotoPath,
    double? Function()? pesoKg,
  }) => Mascota(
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
