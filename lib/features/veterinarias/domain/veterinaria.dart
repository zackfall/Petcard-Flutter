import 'package:flutter/foundation.dart';

/// Veterinaria o clínica donde se atiende una mascota (segunda entidad
/// maestra del proyecto, relacionada con la entidad transaccional `eventos`).
@immutable
class Veterinaria {
  const Veterinaria({
    this.id = 0,
    required this.nombre,
    this.telefono,
    this.direccion,
    this.notas,
  });

  /// 0 = aún sin guardar; el repositorio asigna el id real.
  final int id;
  final String nombre;
  final String? telefono;
  final String? direccion;
  final String? notas;

  Veterinaria copyWith({int? id}) => Veterinaria(
    id: id ?? this.id,
    nombre: nombre,
    telefono: telefono,
    direccion: direccion,
    notas: notas,
  );

  /// Subtítulo de la lista: "Av. Principal • 0987654321".
  String get lineaLista {
    final partes = [direccion, telefono].where(
      (t) => t != null && t.trim().isNotEmpty,
    );
    return partes.join(' • ');
  }
}
