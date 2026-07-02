import 'package:sqflite/sqflite.dart';

import '../../../core/storage/local_db.dart';
import '../domain/cartera_model.dart';

/// Fuente de datos local (SQLite) para la gestión offline de la cartera (RF-09).
/// Handles cache management, manual route ordering, and outbound transaction queuing.
class CarteraLocalDataSource {
  final LocalDb _db;
  CarteraLocalDataSource([LocalDb? db]) : _db = db ?? LocalDb.instance;

  /// Recupera los prospectos y clientes cacheados del asesor ordenados por prioridad.
  Future<List<CarteraItem>> leerCache(String asesorId) async {
    final db = await _db.database;
    final rows = await db.query(
      'cartera_cache',
      where: 'asesor_id = ?',
      whereArgs: [asesorId],
      orderBy: 'score_prioridad DESC',
    );
    return rows.map(CarteraItem.fromMap).toList();
  }

  /// Reemplaza la caché del asesor con datos remotos dentro de una transacción atómica.
  Future<void> guardarCache(String asesorId, List<CarteraItem> items) async {
    final db = await _db.database;

    await db.transaction((txn) async {
      final batch = txn.batch();

      // Limpiamos la caché previa asignada a este asesor de manera selectiva
      batch.delete('cartera_cache', where: 'asesor_id = ?', whereArgs: [asesorId]);

      for (final item in items) {
        final Map<String, dynamic> map = Map<String, dynamic>.from(item.toMap());
        map['asesor_id'] = asesorId; // Inyectamos el dueño para aislamiento multi-usuario offline

        batch.insert(
          'cartera_cache',
          map,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  /// Persiste de forma masiva el orden de ruteo manual configurado por el asesor (RF-16).
  Future<void> actualizarOrden(List<CarteraItem> items) async {
    final db = await _db.database;

    await db.transaction((txn) async {
      final batch = txn.batch();
      for (var i = 0; i < items.length; i++) {
        batch.update(
          'cartera_cache',
          {'orden_manual': i},
          where: 'id = ?',
          whereArgs: [items[i].id],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  /// Sincroniza visualmente el estado de la visita en la caché local para soporte offline instantáneo.
  Future<void> actualizarEstadoVisita(String id, String estado) async {
    final db = await _db.database;
    await db.update(
      'cartera_cache',
      {'estado_visita': estado},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Registra una visita en la cola de salida diferida para sincronización posterior (RF-17).
  Future<void> encolarVisita({
    required String carteraId,
    required String resultado,
    required String observacion,
    double? lat,
    double? lng,
  }) async {
    final db = await _db.database;
    await db.insert('visitas_pendientes', {
      'id': '$carteraId-${DateTime.now().millisecondsSinceEpoch}',
      'cartera_id': carteraId,
      'resultado': resultado,
      'observacion': observacion.trim(),
      'timestamp_visita': DateTime.now().toIso8601String(),
      'lat': lat,
      'lng': lng,
      'pendiente_sync': 1,
    });
  }

  /// Descarga el listado de visitas pendientes que se encuentran listas para sincronizar (RF-18).
  Future<List<Map<String, Object?>>> visitasPendientes() async {
    final db = await _db.database;
    return db.query(
      'visitas_pendientes',
      where: 'pendiente_sync = 1',
      orderBy: 'timestamp_visita ASC',
    );
  }

  /// Remueve una visita de la cola de salida tras un impacto exitoso en el core transaccional.
  Future<void> eliminarPendiente(String id) async {
    final db = await _db.database;
    await db.delete('visitas_pendientes', where: 'id = ?', whereArgs: [id]);
  }

  /// Retorna la cantidad total de transacciones asíncronas en espera de red.
  Future<int> contarPendientes() async {
    final db = await _db.database;
    final r = await db.rawQuery(
      'SELECT COUNT(*) as total FROM visitas_pendientes WHERE pendiente_sync = 1',
    );
    return (r.first['total'] as int?) ?? 0;
  }

  /// Método utilitario para aprovisionamiento inicial controlado.
  Future<void> seedDemo(String asesorId) => _db.seedDemoSiVacio(asesorId);
}