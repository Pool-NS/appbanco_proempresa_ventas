import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/notificaciones/notificacion_service.dart';
import '../../../shared/utils/formatters.dart';
import '../domain/mora_model.dart';
import 'cobranza_viewmodel.dart';

/// Captura la ubicación actual del asesor bajo estrategia "best-effort".
Future<(double?, double?)> _ubicacionActual() async {
  try {
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      return (null, null);
    }
    final p = await Geolocator.getCurrentPosition();
    return (p.latitude, p.longitude);
  } catch (_) {
    return (null, null);
  }
}

/// M10 — Pantalla de Recuperación de Cartera Vencida para Financiera ProEmpresa.
class CobranzaScreen extends ConsumerWidget {
  const CobranzaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cobranzaViewModelProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F5),
      appBar: AppBar(
        title: const Text('Cobranza y Mora', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18)),
        centerTitle: true,
        backgroundColor: const Color(0xFF0F9B58),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: switch (state.status) {
        CobranzaStatus.loading => const Center(child: CircularProgressIndicator(color: Color(0xFF0F9B58))),
        CobranzaStatus.error => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline_rounded, size: 40, color: Colors.grey),
              const SizedBox(height: 8),
              Text(state.error ?? 'Error al cargar cartera.', style: const TextStyle(color: Colors.grey, fontSize: 13)),
            ],
          ),
        ),
        CobranzaStatus.ready => Column(
          children: [
            // Dashboard Ejecutivo de Cartera en Riesgo
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(14),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withAlpha(8), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('TOTAL VENCIDO EN RIESGO', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 0.5)),
                  const SizedBox(height: 4),
                  Text(
                    Formatters.soles(state.totalVencido),
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFFC62828)), // <-- CORREGIDO: w900 soluciona el fallo en consola
                  ),
                  const SizedBox(height: 2),
                  Text('${state.items.length} Clientes asignados en mora', style: const TextStyle(fontSize: 12, color: Color(0xFF1A3B2B), fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            Expanded(
              child: state.items.isEmpty
                  ? const Center(child: Text('Felicitaciones, sin clientes en mora.', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)))
                  : ListView.builder(
                padding: const EdgeInsets.only(left: 14, right: 14, bottom: 16),
                itemCount: state.items.length,
                itemBuilder: (_, i) => _MoraTile(item: state.items[i]),
              ),
            ),
          ],
        ),
      },
    );
  }
}

/// Helper de semaforización de tramos de mora según criticidad institucional (RF-76).
Color _colorMora(int dias) {
  if (dias <= 30) return const Color(0xFFEF6C00); // Mora temprana (Naranja)
  if (dias <= 60) return const Color(0xFFD84315); // Mora intermedia (Rojo claro)
  return const Color(0xFFB71C1C);                 // Mora crítica (Rojo oscuro)
}

class _MoraTile extends ConsumerWidget {
  final MoraItem item;
  const _MoraTile({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorRiesgo = _colorMora(item.diasMora);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 5,
          height: 40,
          decoration: BoxDecoration(color: colorRiesgo, borderRadius: BorderRadius.circular(10)),
        ),
        title: Text(item.clienteNombre, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1A3B2B))),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text('DNI ${item.documento}  ·  ${item.diasMora} días de atraso', style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ),
        trailing: Text(
          Formatters.soles(item.montoVencido),
          style: TextStyle(color: colorRiesgo, fontWeight: FontWeight.bold, fontSize: 14),
        ),
        onTap: () => _formAccion(context, ref),
      ),
    );
  }

  void _formAccion(BuildContext context, WidgetRef ref) {
    String tipo = 'visita';
    String resultado = 'compromiso_pago';
    DateTime? fechaCompromiso;
    final montoCtrl = TextEditingController();
    final obsCtrl = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            left: 20,
            right: 20,
            top: 16),
        child: StatefulBuilder(
          builder: (context, setSt) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10))),
                ),
                const SizedBox(height: 16),
                const Text('Registrar Gestión de Cobro', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A3B2B))),
                Text(item.clienteNombre, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12.0),
                  child: Divider(color: Color(0xFFEEEEEE)),
                ),

                DropdownButtonFormField<String>(
                  value: tipo,
                  decoration: const InputDecoration(labelText: 'Canal / Tipo de Gestión', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'visita', child: Text('Visita en Terreno')),
                    DropdownMenuItem(value: 'llamada', child: Text('Contacto Telefónico')),
                    DropdownMenuItem(value: 'mensaje', child: Text('Notificación / Mensaje')),
                  ],
                  onChanged: (v) {
                    if (v != null) setSt(() => tipo = v);
                  },
                ),
                const SizedBox(height: 12),

                DropdownButtonFormField<String>(
                  value: resultado,
                  decoration: const InputDecoration(labelText: 'Resultado de la Gestión', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'compromiso_pago', child: Text('Compromiso de Pago')),
                    DropdownMenuItem(value: 'pago_parcial', child: Text('Amortización / Pago Parcial')),
                    DropdownMenuItem(value: 'sin_contacto', child: Text('Inubicable / Sin Contacto')),
                    DropdownMenuItem(value: 'se_niega', child: Text('Reacio / Se Niega al Pago')),
                  ],
                  onChanged: (v) {
                    if (v != null) setSt(() => resultado = v);
                  },
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: montoCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Monto Acordado / Comprometido (S/)', border: OutlineInputBorder(), prefixText: 'S/ '),
                ),
                const SizedBox(height: 12),

                // Programación de Alertas de Compromiso (RF-77)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F9B58),
                    side: const BorderSide(color: Color(0xFF0F9B58)),
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.calendar_month_rounded, size: 18),
                  label: Text(fechaCompromiso == null
                      ? 'Agendar Fecha de Compromiso'
                      : 'Fecha límite: ${Formatters.fecha(fechaCompromiso!)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  onPressed: () async {
                    final hoy = DateTime.now();
                    final elegido = await showDatePicker(
                      context: context,
                      initialDate: hoy.add(const Duration(days: 2)),
                      firstDate: hoy,
                      lastDate: hoy.add(const Duration(days: 180)),
                    );
                    if (elegido != null) setSt(() => fechaCompromiso = elegido);
                  },
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: obsCtrl,
                  maxLength: 200,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Detalles y Observaciones de Campo', border: OutlineInputBorder(), counterText: ''),
                ),
                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F9B58),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () async {
                      final (lat, lng) = await _ubicacionActual(); // GPS Traza (RF-77)
                      final fechaStr = fechaCompromiso?.toIso8601String().substring(0, 10);

                      await ref.read(cobranzaViewModelProvider.notifier).registrarAccion(
                        clienteId: item.clienteId,
                        codCuentaCredito: item.codCuentaCredito,
                        tipoGestion: tipo,
                        resultado: resultado,
                        montoCompromiso: double.tryParse(montoCtrl.text),
                        fechaCompromiso: fechaStr,
                        observaciones: obsCtrl.text,
                        lat: lat,
                        lng: lng,
                      );

                      // Alertas de Cobranza (RF-78)
                      if (resultado == 'compromiso_pago') {
                        final monto = double.tryParse(montoCtrl.text) ?? 0;
                        if (fechaCompromiso != null) {
                          await NotificacionService.programarCompromiso(
                            id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
                            cliente: item.clienteNombre,
                            monto: monto,
                            fecha: fechaCompromiso!,
                          );
                        } else {
                          await NotificacionService.alertaCompromiso(
                            cliente: item.clienteNombre,
                            monto: monto,
                            fecha: fechaStr,
                          );
                        }
                      }
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: const Text('GUARDAR GESTIÓN', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.3)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}