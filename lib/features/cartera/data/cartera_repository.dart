import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/network_monitor.dart';
import '../../../core/sync/sync_nocturna.dart';
import '../domain/cartera_model.dart';
import 'cartera_local_datasource.dart';
import 'cartera_remote_datasource.dart';

/// Resultado encapsulado de la cartera con indicador de origen para banners de sincronización offline.
class ResultadoCartera {
  final List<CarteraItem> items;
  final bool desdeCache;
  const ResultadoCartera(this.items, {this.desdeCache = false});
}

/// Repositorio Offline-First encargado de arbitrar y sincronizar la Cartera Comercial (HU-05 / RF-17/18).
class CarteraRepository {
  final CarteraRemoteDataSource _remote;
  final CarteraLocalDataSource _local;
  final NetworkMonitor _network;

  CarteraRepository(this._remote, this._local, this._network);

  /// Sincroniza de forma secuencial la cola de visitas pendientes guardadas en contingencia local (RF-18).
  /// Retorna el conteo neto de registros impactados con éxito en el servidor.
  Future<int> sincronizarPendientes() async {
    if (!await _network.isOnline) return 0;

    final pendientes = await _local.visitasPendientes();
    if (pendientes.isEmpty) return 0;

    var registrosSincronizados = 0;

    for (final visita in pendientes) {
      try {
        final idPendiente = visita['id'] as String? ?? '';
        final carteraId = visita['cartera_id'] as String? ?? '';

        if (carteraId.isEmpty || idPendiente.isEmpty) continue;

        await _remote.registrarVisita(
          carteraId: carteraId,
          resultado: visita['resultado'] as String? ?? 'visitado',
          observacion: visita['observacion'] as String? ?? '',
          lat: (visita['lat'] as num?)?.toDouble(),
          lng: (visita['lng'] as num?)?.toDouble(),
        );

        // Removemos de la cola SQLite únicamente tras recibir confirmación HTTP 200/201
        await _local.eliminarPendiente(idPendiente);
        registrosSincronizados++;
      } catch (_) {
        // En caso de fallo de red intermitente, se preserva en la cola para el próximo ciclo
      }
    }
    return registrosSincronizados;
  }

  /// Registra el orden de ruteo manual preferente del asesor en el almacenamiento local (RF-16).
  Future<void> guardarOrden(List<CarteraItem> items) async {
    try {
      await _local.actualizarOrden(items);
    } catch (_) {
      // El fallo de ordenamiento local es no-bloqueante para la experiencia de usuario
    }
  }

  /// Obtiene la cartera vigente del asesor procesando de forma transparente contingencias offline.
  Future<ResultadoCartera> obtenerCartera({
    required String asesorId,
    required DateTime fecha,
  }) async {
    // Intenta purgar de manera preventiva transacciones en cola antes de la lectura
    await sincronizarPendientes();

    if (await _network.isOnline) {
      try {
        final items = await _remote.obtenerCartera(asesorId: asesorId, fecha: fecha);

        // Respaldo preventivo (Best-effort) en la base de datos interna para futuras pérdidas de señal
        try {
          await _local.guardarCache(asesorId, items);
          await SyncNocturna.guardarUltimaSync();
        } catch (_) {}

        return ResultadoCartera(items, desdeCache: false);
      } catch (_) {
        // Caída controlada a caché ante latencia extrema o errores de Gateway (502/504)
      }
    }

    final cache = await _local.leerCache(asesorId);
    return ResultadoCartera(cache, desdeCache: true);
  }

  /// Registra una visita comercial. Intenta impacto directo y desvía a la cola local ante falta de red.
  Future<void> registrarVisita({
    required String carteraId,
    required String resultado,
    required String observacion,
    double? lat,
    double? lng,
  }) async {
    // Sincronismo visual inmediato en UI local para evitar dobles registros por el asesor
    await _local.actualizarEstadoVisita(carteraId, 'visitado');

    if (await _network.isOnline) {
      try {
        await _remote.registrarVisita(
          carteraId: carteraId,
          resultado: resultado,
          observacion: observacion,
          lat: lat,
          lng: lng,
        );
        return;
      } catch (_) {
        // Caída por excepción de red durante el handshake; desvía a almacenamiento offline
      }
    }

    // Almacenamiento diferido persistente en SQLite
    await _local.encolarVisita(
      carteraId: carteraId,
      resultado: resultado,
      observacion: observacion,
      lat: lat,
      lng: lng,
    );
  }
}

/// Proveedor del Repositorio de Cartera inyectado de forma limpia con desacoplamiento de Riverpod.
final carteraRepositoryProvider = Provider<CarteraRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final network = ref.watch(networkMonitorProvider);

  return CarteraRepository(
    CarteraRemoteDataSource(apiClient),
    CarteraLocalDataSource(), // Puede sustituirse por un proveedor local localDb si se requiere mocking
    network,
  );
});