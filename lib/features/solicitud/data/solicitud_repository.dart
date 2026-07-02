import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../domain/solicitud_model.dart';

/// Repositorio del módulo Solicitud (M5 - Créditos ProEmpresa).
///
/// Gestiona la creación de expedientes de crédito en campo (RF-70) y
/// el flujo de notas de evaluación interna (RF-72).
class SolicitudRepository {
  final ApiClient _api;
  SolicitudRepository(this._api);

  /// Envía un nuevo expediente/solicitud de crédito al core financiero.
  Future<SolicitudCreada> crear(Map<String, dynamic> datos) async {
    try {
      final data = await _api.post('/solicitudes', datos);
      if (data == null) {
        throw Exception('El servidor no devolvió datos de la solicitud creada.');
      }
      return SolicitudCreada.fromJson(data as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Error al registrar la solicitud de crédito: $e');
    }
  }

  /// Recupera el historial de solicitudes tramitadas por el asesor.
  Future<List<SolicitudResumen>> listar() async {
    try {
      final data = await _api.get('/solicitudes');
      if (data == null) return [];

      return (data as List)
          .map((e) => SolicitudResumen.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Error al recuperar el listado de solicitudes: $e');
    }
  }

  /// Recupera las notas de evaluación interna de una solicitud específica (RF-72).
  Future<List<String>> listarNotas(String solicitudId) async {
    try {
      final data = await _api.get('/solicitudes/$solicitudId/notas');
      if (data == null) return [];

      return (data as List).map((e) {
        if (e is Map<String, dynamic>) {
          return e['contenido'] as String? ?? '';
        }
        return '';
      }).where((nota) => nota.isNotEmpty).toList();
    } catch (e) {
      throw Exception('Error al cargar las notas del expediente: $e');
    }
  }

  /// Añade una nota u observación comercial/riesgo al expediente (RF-72).
  Future<void> agregarNota(String solicitudId, String contenido) async {
    if (contenido.trim().isEmpty) return;

    try {
      await _api.post('/solicitudes/$solicitudId/notas', {
        'contenido': contenido.trim(),
      });
    } catch (e) {
      throw Exception('No se pudo adjuntar la nota al expediente: $e');
    }
  }
}

/// Proveedor global para el ciclo de vida del repositorio de solicitudes.
final solicitudRepositoryProvider = Provider<SolicitudRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return SolicitudRepository(apiClient);
});