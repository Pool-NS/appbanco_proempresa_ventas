import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../domain/ficha_model.dart';

/// Repositorio encargado de la gestión de datos detallados del cliente.
///
/// Administra la consulta de la Ficha Integral del Cliente y la georreferenciación
/// o actualización de coordenadas GPS del negocio en campo (HU-10 / RF-25/26).
class FichaRepository {
  final ApiClient _api;
  FichaRepository(this._api);

  /// Recupera la ficha comercial e historial crediticio consolidado de un cliente.
  Future<FichaCliente> obtenerFicha(String clienteId) async {
    try {
      final data = await _api.get('/clientes/$clienteId/ficha');
      if (data == null) {
        throw Exception('El servidor retornó un cuerpo vacío para la ficha solicitada.');
      }
      return FichaCliente.fromJson(data as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Error al obtener el expediente/ficha del cliente: $e');
    }
  }

  /// Actualiza las coordenadas geográficas del negocio del cliente (HU-10 / RF-25/26).
  ///
  /// Estrategia: "Best-effort". Si el dispositivo se encuentra en una zona de baja
  /// conectividad o el endpoint temporalmente no responde, retorna [false] limpiamente
  /// en lugar de romper el flujo transaccional de la aplicación.
  Future<bool> actualizarUbicacion({
    required String clienteId,
    required double lat,
    required double lng,
    String? direccion,
  }) async {
    try {
      final direccionLimpia = direccion?.trim();
      await _api.post('/clientes/$clienteId/ubicacion', {
        'lat': lat,
        'lng': lng,
        'direccion': direccionLimpia?.isEmpty == true ? null : direccionLimpia,
      });
      return true;
    } catch (_) {
      // Catch defensivo silencioso para evitar interrupciones visuales en pantallas consultivas
      return false;
    }
  }
}

/// Proveedor global e inmutable para el repositorio de Fichas de Clientes.
final fichaRepositoryProvider = Provider<FichaRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return FichaRepository(apiClient);
});