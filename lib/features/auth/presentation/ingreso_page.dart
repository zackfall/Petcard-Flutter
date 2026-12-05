import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../shared/colores_petcard.dart';
import '../../../shell/rutas.dart';
import '../data/auth_repository.dart';
import 'ingreso_view_model.dart';
import 'validaciones_auth.dart';

/// Contenedor CON estado de Iniciar Sesión: crea su ViewModel con el
/// repositorio de auth y navega a Crear Cuenta. A la vista solo le pasa
/// estado + acciones.
class IngresoPage extends StatelessWidget {
  const IngresoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => IngresoViewModel(auth: ctx.read<AuthRepository>()),
      child: Consumer<IngresoViewModel>(
        builder: (context, vm, _) => _IngresoContent(
          estado: vm.estado,
          onEmailChange: vm.onEmailChange,
          onPasswordChange: vm.onPasswordChange,
          onEntrar: vm.onEntrar,
          onCrearCuenta: () => context.push(Rutas.registro),
        ),
      ),
    );
  }
}

/// Vista SIN estado de negocio del acceso. Recibe estado inmutable +
/// callbacks; conserva un `Form` local para validar y mostrar errores inline.
class _IngresoContent extends StatefulWidget {
  const _IngresoContent({
    required this.estado,
    required this.onEmailChange,
    required this.onPasswordChange,
    required this.onEntrar,
    required this.onCrearCuenta,
  });

  final IngresoUiState estado;
  final ValueChanged<String> onEmailChange;
  final ValueChanged<String> onPasswordChange;
  final VoidCallback onEntrar;
  final VoidCallback onCrearCuenta;

  @override
  State<_IngresoContent> createState() => _IngresoContentState();
}

class _IngresoContentState extends State<_IngresoContent> {
  final _formKey = GlobalKey<FormState>();

  void _entrar() {
    if (_formKey.currentState?.validate() ?? false) {
      widget.onEntrar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final borde = OutlineInputBorder(borderRadius: BorderRadius.circular(8));
    final estado = widget.estado;

    return Scaffold(
      appBar: AppBar(title: const Text('Iniciar Sesión')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const CircleAvatar(
                  radius: 36,
                  backgroundColor: verdePetCard,
                  child: Icon(Icons.pets, size: 36, color: Colors.white),
                ),
                const SizedBox(height: 16),
                Text(
                  'Inicia sesión para continuar',
                  textAlign: TextAlign.center,
                  style: tema.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  initialValue: estado.email,
                  onChanged: widget.onEmailChange,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  validator: validarEmail,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    border: borde,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: estado.password,
                  onChanged: widget.onPasswordChange,
                  obscureText: true,
                  autofillHints: const [AutofillHints.password],
                  validator: validarPassword,
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    border: borde,
                  ),
                ),
                if (estado.error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    estado.error!,
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: tema.colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: estado.puedeEntrar ? _entrar : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: verdeBoton,
                    foregroundColor: tema.colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    estado.enviando ? 'Entrando...' : 'Iniciar Sesión',
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: estado.enviando ? null : widget.onCrearCuenta,
                  child: const Text('¿No tienes cuenta? Regístrate'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
