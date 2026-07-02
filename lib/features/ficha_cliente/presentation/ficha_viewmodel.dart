import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/ficha_repository.dart';
import '../domain/ficha_model.dart';

enum FichaStatus { loading, ready, error }

/// Estado inmutable para la Ficha Integral del Cliente.
class FichaState {
  final FichaStatus status;
  final FichaCliente? ficha;
  final String? error;

  const FichaState({
    this.status = FichaStatus.loading,
    this.ficha,
    this.error,
  });

  /// Copia el estado actual permitiendo modificar propiedades específicas de forma segura.
  FichaState copyWith({
    FichaStatus? status,
    FichaCliente? ficha,
    String? error,
  }) =>
      FichaState(
        status: status ?? this.status,
        ficha: ficha ?? this.ficha,
        error: error ?? this.error,
      );
}

/// ViewModel encargado de controlar el ciclo de vida y consultas de la ficha del cliente.
class FichaViewModel extends StateNotifier<FichaState> {
  final FichaRepository _repo;

  FichaViewModel(this._repo) : super(const FichaState());

  /// Solicita al repositorio el expediente consolidado del cliente.
  Future<void> cargar(String clienteId) async {
    state = const FichaState(status: FichaStatus.loading);
    try {
      final ficha = await _repo.obtenerFicha(clienteId);
      state = FichaState(status: FichaStatus.ready, ficha: ficha);
    } catch (e) {
      // Extraemos el mensaje real de la excepción para un mejor diagnóstico técnico en campo
      final mensajeError = e.toString().replaceAll('Exception:', '').trim();
      state = FichaState(
        status: FichaStatus.error,
        error: mensajeError.isNotEmpty ? mensajeError : 'No se pudo cargar la ficha integral.',
      );
    }
  }
}

/// Family por clienteId: Asigna y mantiene un estado aislado e independiente
/// para cada expediente consultado por el asesor.
final fichaViewModelProvider = StateNotifierProvider.family<FichaViewModel,
    FichaState, String>((ref, clienteId) {
  final repo = ref.watch(fichaRepositoryProvider);
  final vm = FichaViewModel(repo);
  // Inicializa la descarga de datos inmediatamente al instanciar el proveedor
  vm.cargar(clienteId);
  return vm;
});