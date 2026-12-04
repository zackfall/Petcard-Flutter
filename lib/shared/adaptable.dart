import 'package:flutter/material.dart';

/// Ancho (en dp) a partir del cual se considera pantalla ancha: tablet,
/// escritorio o un teléfono en horizontal muy amplio. Por debajo de este
/// umbral se conserva el diseño de una columna para teléfono.
const double umbralAncho = 900;

/// true si el ancho disponible corresponde a una pantalla ancha.
bool pantallaAncha(double ancho) => ancho >= umbralAncho;

/// Envuelve el contenido limitando su ancho y centrándolo cuando la
/// pantalla es ancha: evita líneas de texto eternas y mantiene la misma
/// columna de teléfono, pero centrada (patrón Material adaptativo).
///
/// En pantallas estrechas (≤ [anchoMaximo]) el hijo ocupa todo el ancho
/// disponible, sin ningún cambio respecto al diseño original.
class ContenidoAdaptable extends StatelessWidget {
  const ContenidoAdaptable({
    super.key,
    required this.child,
    this.anchoMaximo = 840,
  });

  /// Contenido a acotar (casi siempre un scrollable).
  final Widget child;

  /// Ancho máximo del contenido en pantalla ancha.
  final double anchoMaximo;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, medidas) {
        if (medidas.maxWidth <= anchoMaximo) return child;
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: anchoMaximo),
            child: child,
          ),
        );
      },
    );
  }
}
