import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';
import '../domain/asesor_model.dart';

enum AuthStatus { idle, loading, authenticated, error }

/// Estado inmutable de la pantalla de login.
class AuthState {
  final AuthStatus status;
  final AsesorModel? asesor;
  final String? error;
  final int intentosFallidos;
  final DateTime? bloqueadoHasta;

  const AuthState({
    this.status = AuthStatus.idle,
    this.asesor,
    this.error,
    this.intentosFallidos = 0,
    this.bloqueadoHasta,
  });

  bool get estaBloqueado =>
      bloqueadoHasta != null && DateTime.now().isBefore(bloqueadoHasta!);

  Duration get tiempoRestante => bloqueadoHasta == null
      ? Duration.zero
      : bloqueadoHasta!.difference(DateTime.now());

  AuthState copyWith({
    AuthStatus? status,
    AsesorModel? asesor,
    String? error,
    int? intentosFallidos,
    DateTime? bloqueadoHasta,
    bool limpiarError = false,
    bool limpiarBloqueo = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      asesor: asesor ?? this.asesor,
      error: limpiarError ? null : (error ?? this.error),
      intentosFallidos: intentosFallidos ?? this.intentosFallidos,
      bloqueadoHasta:
      limpiarBloqueo ? null : (bloqueadoHasta ?? this.bloqueadoHasta),
    );
  }
}

/// ViewModel de autenticación (M0) adaptado para Financiera ProEmpresa.
class LoginViewModel extends StateNotifier<AuthState> {
  final AuthRepository _repo;
  LoginViewModel(this._repo) : super(const AuthState());

  // Parámetros de seguridad institucional (Políticas de acceso ProEmpresa)
  static const int _maxIntentos = 3;
  static const Duration _bloqueo = Duration(minutes: 1); // Cambiado a 1 minuto para un flujo de campo equilibrado

  /// Restaura sesión vigente al iniciar la app (RF-03).
  Future<void> restaurarSesion() async {
    final asesor = await _repo.sesionActual();
    if (asesor != null) {
      state = state.copyWith(
          status: AuthStatus.authenticated, asesor: asesor);
    }
  }

  /// Carga el estado de bloqueo persistido (RF-04). El bloqueo sigue vigente
  /// aunque se haya cerrado y reabierto la app.
  Future<void> cargarEstadoBloqueo() async {
    final (intentos, hasta) = await _repo.leerEstadoBloqueo();
    final ahora = DateTime.now();
    final vigente = hasta != null && ahora.isBefore(hasta);
    var hastaFinal = vigente ? hasta : null;

    if (hastaFinal != null && hastaFinal.difference(ahora) > _bloqueo) {
      hastaFinal = ahora.add(_bloqueo);
      await _repo.guardarEstadoBloqueo(intentos: intentos, hasta: hastaFinal);
    }
    state = state.copyWith(
      intentosFallidos: vigente ? intentos : 0,
      bloqueadoHasta: hastaFinal,
      limpiarBloqueo: !vigente,
    );
    if (!vigente && (intentos != 0 || hasta != null)) {
      await _repo.guardarEstadoBloqueo(intentos: 0, hasta: null);
    }
  }

  /// Ejecuta el proceso de Login con manejo de errores corporativos.
  Future<void> login(String codigoEmpleado, String password) async {
    if (state.estaBloqueado) return;

    state = state.copyWith(status: AuthStatus.loading, limpiarError: true);
    try {
      final asesor = await _repo.login(
        codigoEmpleado: codigoEmpleado,
        password: password,
      );
      state = state.copyWith(
        status: AuthStatus.authenticated,
        asesor: asesor,
        intentosFallidos: 0,
        limpiarBloqueo: true,
      );
      await _repo.guardarEstadoBloqueo(intentos: 0, hasta: null);
    } catch (e) {
      final intentos = state.intentosFallidos + 1;
      final bloquear = intentos >= _maxIntentos;
      final hasta =
      bloquear ? DateTime.now().add(_bloqueo) : state.bloqueadoHasta;

      // Mensajes estilizados y profesionales en lugar de cadenas genéricas
      state = state.copyWith(
        status: AuthStatus.error,
        error: bloquear
            ? 'Acceso restringido por seguridad institucional.'
            : 'Código o contraseña incorrectos (Intento $intentos de $_maxIntentos)',
        intentosFallidos: intentos,
        bloqueadoHasta: hasta,
      );
      await _repo.guardarEstadoBloqueo(intentos: intentos, hasta: hasta);
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    state = const AuthState();
  }
}

final loginViewModelProvider =
StateNotifierProvider<LoginViewModel, AuthState>((ref) {
  return LoginViewModel(ref.watch(authRepositoryProvider));
});