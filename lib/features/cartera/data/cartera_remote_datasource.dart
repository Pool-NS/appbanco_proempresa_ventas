import '../../../core/network/api_client.dart';
import '../domain/cartera_model.dart';

/// Fuente de datos remota encargada de la comunicación con el backend FastAPI para el módulo de Cartera.
class CarteraRemoteDataSource {
  final ApiClient _api;
  CarteraRemoteDataSource(this._api);

  /// Obtiene los clientes y prospectos programados para la fecha seleccionada.
  Future<List<CarteraItem>> obtenerCartera({
    required String asesorId, // Mantenido por firma y trazabilidad del log local
    required DateTime fecha,
  }) async {
    try {
      final fechaStr = fecha.toIso8601String().substring(0, 10);
      final data = await _api.get('/cartera?fecha=$fechaStr');

      if (data == null) return [];

      return (data as List)
          .map((e) => CarteraItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Error al descargar la cartera remota desde el servidor: $e');
    }
  }

  /// Registra e impacta de forma inmediata el resultado de una visita comercial en el servidor.
  Future<void> registrarVisita({
    required String carteraId,
    required String resultado,
    required String observacion,
    double? lat,
    double? lng,
  }) async {
    try {
      await _api.post('/cartera/$carteraId/visita', {
        'resultado': resultado,
        'observacion': observacion.trim(),
        'lat': lat,
        'lng': lng,
      });
    } catch (e) {
      throw Exception('No se pudo sincronizar el resultado de la visita en tiempo real: $e');
    }
  }
}