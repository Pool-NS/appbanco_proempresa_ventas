import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/preeval_repository.dart';

/// Estado inmutable para el flujo de Pre-evaluación en campo.
class PreEvalState {
  final bool cargando;
  final ResultadoPreEval? resultado;
  final String? error;

  const PreEvalState({
    this.cargando = false,
    this.resultado,
    this.error,
  });

  /// Copia el estado actual permitiendo modificar propiedades específicas.
  PreEvalState copyWith({
    bool? cargando,
    ResultadoPreEval? resultado,
    String? error,
  }) {
    return PreEvalState(
      cargando: cargando ?? this.cargando,
      resultado: resultado ?? this.resultado,
      error: error, // Si se pasa explícito o es nulo, limpia el error anterior
    );
  }
}

/// ViewModel encargado de coordinar las solicitudes de scoring express en campo.
class PreEvalViewModel extends StateNotifier<PreEvalState> {
  final PreEvalRepository _repo;

  PreEvalViewModel(this._repo) : super(const PreEvalState());

  /// Ejecuta el análisis algorítmico del prospecto contra los servicios de riesgo de ProEmpresa.
  Future<void> evaluar({
    required String documento,
    required String nombres,
    String apellidos = '',
    String? fechaNacimiento,
    required String tipoNegocio,
    int antiguedadNegocioMeses = 0,
    required double ingresos,
    required double montoSolicitado,
    required String destino,
  }) async {
    // Activamos el estado de carga y limpiamos respuestas o errores previos
    state = const PreEvalState(cargando: true);

    try {
      final r = await _repo.preEvaluar(
        documento: documento,
        nombres: nombres,
        apellidos: apellidos,
        fechaNacimiento: fechaNacimiento,
        tipoNegocio: tipoNegocio,
        antiguedadNegocioMeses: antiguedadNegocioMeses,
        ingresos: ingresos,
        montoSolicitado: montoSolicitado,
        destino: destino,
      );

      // Registro exitoso del resultado del motor de créditos
      state = PreEvalState(resultado: r);
    } catch (e) {
      // Retornamos el mensaje descriptivo de la excepción para mejorar el diagnóstico en campo
      final mensajeError = e.toString().replaceAll('Exception:', '').trim();
      state = PreEvalState(
        error: mensajeError.isNotEmpty ? mensajeError : 'No se pudo procesar la pre-evaluación.',
      );
    }
  }

  /// Limpia manualmente el estado si el asesor desea evaluar a un nuevo cliente.
  void reiniciarFiltro() {
    state = const PreEvalState();
  }
}

/// Proveedor global del ciclo de vida de la pre-evaluación rápida.
final preEvalViewModelProvider =
StateNotifierProvider<PreEvalViewModel, PreEvalState>((ref) {
  final repo = ref.watch(preEvalRepositoryProvider);
  return PreEvalViewModel(repo);
});