// Validaciones del formulario de mascotas.
//
// Viven fuera de la vista para poder probarlas como funciones puras y para
// que el botón "Listo" use exactamente las mismas reglas que los
// `TextFormField`.

/// El nombre es obligatorio y no puede quedar solo con espacios.
String? validarNombre(String? valor) {
  if (valor == null || valor.trim().isEmpty) {
    return 'El nombre es obligatorio.';
  }
  return null;
}

/// La especie es obligatoria (misma regla que ya usaba el ViewModel).
String? validarEspecie(String? valor) {
  if (valor == null || valor.trim().isEmpty) {
    return 'La especie es obligatoria.';
  }
  return null;
}

/// Años: vacío = 0 (válido si hay meses), debe ser un entero no negativo.
String? validarAnios(String? valor) {
  final texto = (valor ?? '').trim();
  if (texto.isEmpty) return null;

  final numero = int.tryParse(texto);
  if (numero == null) return 'Los años deben ser un número entero.';
  if (numero < 0) return 'Los años no pueden ser negativos.';
  return null;
}

/// Meses: vacío = 0, debe ser un entero entre 0 y 11.
String? validarMeses(String? valor) {
  final texto = (valor ?? '').trim();
  if (texto.isEmpty) return null;

  final numero = int.tryParse(texto);
  if (numero == null) return 'Los meses deben ser un número entero.';
  if (numero < 0 || numero > 11) {
    return 'Los meses deben estar entre 0 y 11.';
  }
  return null;
}

/// Suma años y meses. Devuelve null si la edad total es 0 o inválida.
int? edadTotalMeses(String anios, String meses) {
  final textoAnios = anios.trim();
  final textoMeses = meses.trim();
  final cantidadAnios = textoAnios.isEmpty ? 0 : int.tryParse(textoAnios);
  final cantidadMeses = textoMeses.isEmpty ? 0 : int.tryParse(textoMeses);
  if (cantidadAnios == null || cantidadMeses == null) return null;

  final total = cantidadAnios * 12 + cantidadMeses;
  return total > 0 ? total : null;
}

/// Error de la edad total (la mascota debe tener al menos 1 mes).
String? validarEdadTotal(String anios, String meses) {
  if (edadTotalMeses(anios, meses) == null) {
    return 'La edad debe ser al menos 1 mes.';
  }
  return null;
}

/// Peso: obligatorio y mayor que 0; acepta punto o coma decimal.
String? validarPeso(String? valor) {
  final texto = (valor ?? '').trim().replaceAll(',', '.');
  if (texto.isEmpty) return 'El peso es obligatorio.';

  final numero = double.tryParse(texto);
  if (numero == null) return 'Ingresa un peso válido (ej. 4.5).';
  if (numero <= 0) return 'El peso debe ser mayor que 0.';
  return null;
}
