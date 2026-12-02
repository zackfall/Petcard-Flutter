import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../shared/colores_petcard.dart';
import '../../../shell/rutas.dart';
import '../data/auth_repository.dart';
import 'registro_view_model.dart';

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

/// Vista SIN estado del registro. Recibe estado inmutable + callbacks;
/// jamás un ViewModel.
class _RegistroContent extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final borde = OutlineInputBorder(borderRadius: BorderRadius.circular(8));

    return Scaffold(
      appBar: AppBar(title: const Text('Crear Cuenta')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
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
                onChanged: onNombreChange,
                autofillHints: const [AutofillHints.name],
                decoration: InputDecoration(labelText: 'Nombre', border: borde),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: estado.email,
                onChanged: onEmailChange,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: InputDecoration(labelText: 'Email', border: borde),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: estado.password,
                onChanged: onPasswordChange,
                obscureText: true,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: 'Contraseña (mínimo 6 caracteres)',
                  border: borde,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: estado.confirmacion,
                onChanged: onConfirmacionChange,
                obscureText: true,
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
                onPressed: estado.puedeRegistrar ? onRegistrar : null,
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
                onPressed: estado.enviando ? null : onIniciarSesion,
                child: const Text('¿Ya tienes cuenta? Inicia sesión'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
