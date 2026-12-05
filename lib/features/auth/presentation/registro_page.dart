import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../shared/colores_petcard.dart';
import '../../../shell/rutas.dart';
import '../data/auth_repository.dart';
import 'registro_view_model.dart';
import 'validaciones_auth.dart';

/// Contenedor CON estado de Crear Cuenta: crea su ViewModel con el
/// repositorio de auth y navega a Iniciar Sesión. A la vista solo le pasa
/// estado + acciones.
class RegistroPage extends StatelessWidget {
  const RegistroPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => RegistroViewModel(auth: ctx.read<AuthRepository>()),
      child: Consumer<RegistroViewModel>(
        builder: (context, vm, _) => _RegistroContent(
          estado: vm.estado,
          onNombreChange: vm.onNombreChange,
          onEmailChange: vm.onEmailChange,
          onPasswordChange: vm.onPasswordChange,
          onConfirmacionChange: vm.onConfirmacionChange,
          onRegistrar: vm.onRegistrar,
          onIniciarSesion: () => context.go(Rutas.ingreso),
        ),
      ),
    );
  }
}

/// Vista SIN estado de negocio del registro. Recibe estado inmutable +
/// callbacks; conserva un `Form` local para validar y mostrar errores inline.
class _RegistroContent extends StatefulWidget {
  const _RegistroContent({
    required this.estado,
    required this.onNombreChange,
    required this.onEmailChange,
    required this.onPasswordChange,
    required this.onConfirmacionChange,
    required this.onRegistrar,
    required this.onIniciarSesion,
  });

  final RegistroUiState estado;
  final ValueChanged<String> onNombreChange;
  final ValueChanged<String> onEmailChange;
  final ValueChanged<String> onPasswordChange;
  final ValueChanged<String> onConfirmacionChange;
  final VoidCallback onRegistrar;
  final VoidCallback onIniciarSesion;

  @override
  State<_RegistroContent> createState() => _RegistroContentState();
}

class _RegistroContentState extends State<_RegistroContent> {
  final _formKey = GlobalKey<FormState>();

  void _registrar() {
    if (_formKey.currentState?.validate() ?? false) {
      widget.onRegistrar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final borde = OutlineInputBorder(borderRadius: BorderRadius.circular(8));
    final estado = widget.estado;

    return Scaffold(
      appBar: AppBar(title: const Text('Crear Cuenta')),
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
                  'Crea tu cuenta en PetCard',
                  textAlign: TextAlign.center,
                  style: tema.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  initialValue: estado.nombre,
                  onChanged: widget.onNombreChange,
                  autofillHints: const [AutofillHints.name],
                  validator: validarNombreCuenta,
                  decoration: InputDecoration(
                    labelText: 'Nombre',
                    border: borde,
                  ),
                ),
                const SizedBox(height: 12),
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
                  autofillHints: const [AutofillHints.newPassword],
                  validator: validarPassword,
                  decoration: InputDecoration(
                    labelText: 'Contraseña (mínimo 6 caracteres)',
                    border: borde,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: estado.confirmacion,
                  onChanged: widget.onConfirmacionChange,
                  obscureText: true,
                  validator: (valor) =>
                      validarConfirmacion(valor, estado.password),
                  decoration: InputDecoration(
                    labelText: 'Repite la contraseña',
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
                  onPressed: estado.puedeRegistrar ? _registrar : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: verdeBoton,
                    foregroundColor: tema.colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(estado.enviando ? 'Creando...' : 'Crear Cuenta'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: estado.enviando ? null : widget.onIniciarSesion,
                  child: const Text('¿Ya tienes cuenta? Inicia sesión'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
