import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../shared/utils/formatters.dart';
import '../../solicitud/data/solicitud_repository.dart';
import '../../solicitud/domain/solicitud_model.dart';
import '../../solicitud/presentation/solicitud_viewmodel.dart';

/// M9 — Tablero de control y seguimiento de solicitudes (HU-27/28) para Financiera ProEmpresa.
class EstadoScreen extends ConsumerWidget {
  const EstadoScreen({super.key});

  static const _tabs = <String, List<String>>{
    'Enviadas': ['enviado'],
    'En Comité': ['recibido_comite', 'en_evaluacion'],
    'Aprobadas': ['aprobado', 'condicionado'],
    'Desembolsadas': ['desembolsado'],
    'Rechazadas': ['rechazado'],
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(solicitudesHistorialProvider);

    return async.when(
      loading: () => const Scaffold(
        backgroundColor: Color(0xFFF4F6F5),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF0F9B58))),
      ),
      error: (_, __) => const Scaffold(
        backgroundColor: Color(0xFFF4F6F5),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline_rounded, size: 40, color: Colors.grey),
              SizedBox(height: 8),
              Text('No se pudo sincronizar el tablero.', style: TextStyle(color: Colors.grey, fontSize: 13)),
            ],
          ),
        ),
      ),
      data: (lista) => DefaultTabController(
        length: _tabs.length,
        child: Scaffold(
          backgroundColor: const Color(0xFFF4F6F5),
          appBar: AppBar(
            backgroundColor: const Color(0xFF0F9B58),
            elevation: 0,
            title: const Text(
              'Estado de Solicitudes',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
            ),
            centerTitle: true,
            bottom: TabBar(
              isScrollable: true,
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white.withAlpha(160),
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
              tabs: _tabs.entries.map((e) {
                final n = lista.where((s) => e.value.contains(s.estado)).length;
                return Tab(
                  child: Row(
                    children: [
                      Text(e.key),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(n > 0 ? 50 : 25),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('$n', style: const TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          body: TabBarView(
            children: _tabs.values.map((estados) {
              final items = lista.where((s) => estados.contains(s.estado)).toList();
              if (items.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_open_outlined, size: 48, color: Colors.grey.shade300),
                      const SizedBox(height: 10),
                      const Text('Sin expedientes en esta etapa.', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    ],
                  ),
                );
              }
              return RefreshIndicator(
                color: const Color(0xFF0F9B58),
                onRefresh: () async => ref.invalidate(solicitudesHistorialProvider),
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                  itemCount: items.length,
                  itemBuilder: (_, i) => _SolicitudCard(s: items[i]),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

Color _colorEstado(String estado) {
  return switch (estado) {
    'aprobado' || 'desembolsado' => const Color(0xFF2E7D32),
    'rechazado' => const Color(0xFFC62828),
    'condicionado' => const Color(0xFFEF6C00),
    _ => const Color(0xFF1565C0),
  };
}

class _SolicitudCard extends StatelessWidget {
  final SolicitudResumen s;
  const _SolicitudCard({required this.s});

  @override
  Widget build(BuildContext context) {
    final color = _colorEstado(s.estado);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        title: Text(
          s.clienteNombre,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1A3B2B)),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(
            'Exp. ${s.numeroExpediente}  ·  ${Formatters.soles(s.montoSolicitado)}',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: color.withAlpha(12),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withAlpha(40), width: 1),
          ),
          child: Text(
            s.estado.toUpperCase().replaceAll('_', ' '),
            style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.3),
          ),
        ),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.white,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          builder: (_) => _DetalleSheet(s: s),
        ),
      ),
    );
  }
}

class _DetalleSheet extends ConsumerStatefulWidget {
  final SolicitudResumen s;
  const _DetalleSheet({required this.s});
  @override
  ConsumerState<_DetalleSheet> createState() => _DetalleSheetState();
}

class _DetalleSheetState extends ConsumerState<_DetalleSheet> {
  final _nota = TextEditingController();
  bool _guardando = false;

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  Future<void> _agregarNota() async {
    if (_nota.text.trim().isEmpty) return;
    setState(() => _guardando = true);
    await ref.read(solicitudRepositoryProvider).agregarNota(widget.s.id, _nota.text.trim());
    _nota.clear();
    ref.invalidate(notasProvider(widget.s.id));
    if (mounted) setState(() => _guardando = false);
  }

  Future<void> _compartirPdf() async {
    final s = widget.s;
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start, // <-- CORREGIDO: Sintaxis limpia
          children: [
            pw.Text('Financiera ProEmpresa — Reporte de Expediente',
                style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.Divider(),
            pw.SizedBox(height: 10),
            pw.Text('Cliente Titular: ${s.clienteNombre}'),
            pw.Text('Código de Expediente: ${s.numeroExpediente}'),
            pw.Text('Monto Evaluado: ${Formatters.soles(s.montoSolicitado)}'),
            pw.Text('Fase del Proceso: ${s.estado.toUpperCase().replaceAll('_', ' ')}'),
            if (s.createdAt != null) pw.Text('Fecha de Registro: ${s.createdAt}'),
            pw.SizedBox(height: 30),
            pw.Text('Documento emitido por el Asesor desde la App Móvil Oficial.',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey)),
          ],
        ),
      ),
    );
    await Printing.sharePdf(bytes: await doc.save(), filename: 'Expediente_${s.numeroExpediente}.pdf');
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    const etapas = ['enviado', 'recibido_comite', 'en_evaluacion', 'aprobado', 'desembolsado'];
    final idxActual = etapas.indexOf(s.estado);
    final notas = ref.watch(notasProvider(s.id));

    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          left: 20,
          right: 20,
          top: 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10))),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.clienteNombre, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A3B2B))),
                      const SizedBox(height: 2),
                      Text('Exp. ${s.numeroExpediente}  ·  ${Formatters.soles(s.montoSolicitado)}', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                    ],
                  ),
                ),
                IconButton(
                  style: IconButton.styleFrom(backgroundColor: const Color(0xFF0F9B58).withAlpha(20)),
                  icon: const Icon(Icons.share_outlined, color: Color(0xFF0F9B58), size: 20),
                  tooltip: 'Compartir Expediente',
                  onPressed: _compartirPdf,
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12.0),
              child: Divider(color: Color(0xFFEEEEEE)),
            ),
            const Text('LÍNEA DE TIEMPO DE CRÉDITO', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0A5C36), letterSpacing: 0.5)),
            const SizedBox(height: 12),

            ...List.generate(etapas.length, (i) {
              final completado = idxActual >= 0 && i <= idxActual;
              final esUltimo = i == etapas.length - 1;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Icon(
                        completado ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                        color: completado ? const Color(0xFF0F9B58) : Colors.grey.shade300,
                        size: 20,
                      ),
                      if (!esUltimo)
                        Container(
                          width: 2,
                          height: 22,
                          color: completado && idxActual > i ? const Color(0xFF0F9B58) : Colors.grey.shade200,
                        ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(
                      etapas[i].toUpperCase().replaceAll('_', ' '),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: completado ? FontWeight.bold : FontWeight.w500,
                        color: completado ? const Color(0xFF1A3B2B) : Colors.grey,
                      ),
                    ),
                  ),
                ],
              );
            }),

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12.0),
              child: Divider(color: Color(0xFFEEEEEE)),
            ),
            const Text('BITÁCORA Y NOTAS INTERNAS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0A5C36), letterSpacing: 0.5)),
            const SizedBox(height: 8),

            notas.when(
              loading: () => const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator(color: Color(0xFF0F9B58))),
              error: (_, __) => const Text('Error al refrescar bitácora.', style: TextStyle(color: Colors.grey, fontSize: 12)),
              data: (lista) => lista.isEmpty
                  ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  'No hay anotaciones registradas en este expediente.',
                  style: TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                      fontStyle: FontStyle.italic // <-- CORREGIDO: Parámetro nativo correcto
                  ),
                ),
              )
                  : Column(
                children: lista.map((n) => Container(
                  margin: const EdgeInsets.symmetric(vertical: 3),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFFF8F9FA), borderRadius: BorderRadius.circular(10)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.chat_bubble_outline_rounded, size: 14, color: Color(0xFF0F9B58)),
                      const SizedBox(width: 8),
                      Expanded(child: Text(n, style: const TextStyle(fontSize: 12, color: Color(0xFF2C3E50)))),
                    ],
                  ),
                )).toList(),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nota,
                    maxLength: 500,
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Añadir nota de seguimiento...',
                      counterText: '',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF0F9B58))),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  style: IconButton.styleFrom(backgroundColor: const Color(0xFF0F9B58), foregroundColor: Colors.white),
                  icon: _guardando
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.send_rounded, size: 18),
                  onPressed: _guardando ? null : _agregarNota,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}