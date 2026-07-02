import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../domain/mora_model.dart';

/// Repositorio de cobranza (M10): Control de mora diaria y registro de gestiones de recuperaciones.
class CobranzaRepository {
  final ApiClient _api;
  CobranzaRepository(this._api);

  /// Recupera el listado consolidado de clientes en mora asignados al asesor.
  Future<List<MoraItem>> obtenerMora() async {
    try {
      final data = await _api.get('/cobranza/mora');
      if (data == null) return [];

      return (data as List)
          .map((e) => MoraItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Error al descargar el listado de mora de cobranza: $e');
    }
  }

  /// Registra una acción de gestión de campo o cobranza remota (Compromisos, Pagos, Visitas).
  Future<void> registrarAccion({
    required String clienteId,
    String? codCuentaCredito,
    required String tipoGestion,
    required String resultado,
    double? montoPagado,
    String? fechaCompromiso,
    double? montoCompromiso,
    String observaciones = '',
    double? lat,
    double? lng,
  }) async {
    try {
      await _api.post('/cobranza/accion', {
        'cliente_id': clienteId,
        'cod_cuenta_credito': codCuentaCredito,
        'tipo_gestion': tipoGestion,
        'resultado': resultado,
        'monto_pagado': montoPagado,
        'fecha_compromiso': fechaCompromiso,
        'monto_compromiso': montoCompromiso,
        'observaciones': observaciones.trim(),
        'lat': lat,
        'lng': lng,
      });
    } catch (e) {
      throw Exception('No se pudo guardar la gestión de cobranza en el servidor: $e');
    }
  }
}

/// Proveedor global e inmutable para el repositorio de Cobranza y Recuperaciones.
final cobranzaRepositoryProvider = Provider<CobranzaRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return CobranzaRepository(apiClient);
});