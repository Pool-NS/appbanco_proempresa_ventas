import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/cobranza_repository.dart';
import '../domain/mora_model.dart';

enum CobranzaStatus { loading, ready, error }

/// Estado inmutable de la cartera de cobranza asignada al asesor.
class CobranzaState {
  final CobranzaStatus status;
  final List<MoraItem> items;
  final String? error;

  const CobranzaState({
    this.status = CobranzaStatus.loading,
    this.items = const [],
    this.error,
  });

  /// Calcula dinámicamente la suma del saldo vencido de toda la cartera en riesgo.
  double get totalVencido => items.fold(0.0, (suma, item) => suma + item.montoVencido);

  /// Copia el estado actual permitiendo modificaciones parciales seguras.
  CobranzaState copyWith({
    CobranzaStatus? status,
    List<MoraItem>? items,
    String? error,
  }) =>
      CobranzaState(
        status: status ?? this.status,
        items: items ?? this.items,
        error: error ?? this.error,
      );
}

/// ViewModel encargado de coordinar la lectura y actualización de la mora diaria del asesor.
class CobranzaViewModel extends StateNotifier<CobranzaState> {
  final CobranzaRepository _repo;

  CobranzaViewModel(this._repo) : super(const CobranzaState()) {
    cargar();
  }

  /// Descarga el listado consolidado de clientes en mora.
  Future<void> cargar() async {
    state = state.copyWith(status: CobranzaStatus.loading);
    try {
      final items = await _repo.obtenerMora();
      state = state.copyWith(status: CobranzaStatus.ready, items: items);
    } catch (e) {
      final mensajeError = e.toString().replaceAll('Exception:', '').trim();
      state = state.copyWith(
        status: CobranzaStatus.error,
        error: mensajeError.isNotEmpty ? mensajeError : 'No se pudo cargar la cartera de mora.',
      );
    }
  }

  /// Registra una nueva acción correctiva en el servidor y refresca el listado de inmediato.
  Future<void> registrarAccion({
    required String clienteId,
    String? codCuentaCredito,
    required String tipoGestion,
    required String resultado,
    double? montoCompromiso,
    String? fechaCompromiso,
    String observaciones = '',
    double? lat,
    double? lng,
  }) async {
    try {
      await _repo.registrarAccion(
        clienteId: clienteId,
        codCuentaCredito: codCuentaCredito,
        tipoGestion: tipoGestion,
        resultado: resultado,
        montoCompromiso: montoCompromiso,
        fechaCompromiso: fechaCompromiso,
        observaciones: observaciones,
        lat: lat,
        lng: lng,
      );
      // Sincroniza el estado local de la mora con los cambios impactados
      await cargar();
    } catch (e) {
      final mensajeError = e.toString().replaceAll('Exception:', '').trim();
      state = state.copyWith(
        status: CobranzaStatus.error,
        error: mensajeError.isNotEmpty ? mensajeError : 'Error al registrar la acción de cobranza.',
      );
    }
  }
}

/// Proveedor global autoejecutable para la gestión operativa de recuperaciones.
final cobranzaViewModelProvider =
StateNotifierProvider<CobranzaViewModel, CobranzaState>((ref) {
  return CobranzaViewModel(ref.watch(cobranzaRepositoryProvider));
});