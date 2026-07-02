import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/semaforo_riesgo.dart';
import '../../cartera/presentation/cartera_viewmodel.dart';
import '../data/ficha_repository.dart';
import '../domain/ficha_model.dart';
import 'ficha_viewmodel.dart';

/// Ficha completa del cliente (M3 / HU-11) rediseñada para Financiera ProEmpresa.
class FichaScreen extends ConsumerWidget {
  final String clienteId;
  final String? carteraId; // Si viene de la cartera, permite registrar visita

  const FichaScreen({super.key, required this.clienteId, this.carteraId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(fichaViewModelProvider(clienteId));

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F5),
      appBar: AppBar(
        title: const Text(
          'Ficha Integral del Cliente',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF0F9B58),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      bottomNavigationBar: carteraId == null
          ? null
          : Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 10, offset: const Offset(0, -4))],
        ),
        child: SafeArea(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0F9B58),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.assignment_turned_in_rounded),
            label: const Text('REGISTRAR RESULTADO DE VISITA', style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () => _registrarVisita(context, ref),
          ),
        ),
      ),
      body: switch (state.status) {
        FichaStatus.loading => const Center(child: CircularProgressIndicator(color: Color(0xFF0F9B58))),
        FichaStatus.error => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline_rounded, size: 48, color: Colors.redAccent),
              const SizedBox(height: 12),
              Text(state.error ?? 'Error al cargar expediente', style: const TextStyle(color: Colors.grey)),
            ],
          ),
        ),
        FichaStatus.ready => _Contenido(ficha: state.ficha!),
      },
    );
  }

  void _registrarVisita(BuildContext context, WidgetRef ref) {
    const opciones = {
      'visitado': 'Visitado / Contactado',
      'no_encontrado': 'Ausente / No encontrado',
      'reagendado': 'Reagendar Visita',
      'negocio_cerrado': 'Negocio Cerrado Temporal/Definitivo',
    };
    final obsCtrl = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            left: 20,
            right: 20,
            top: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10))),
            ),
            const SizedBox(height: 16),
            const Text('Resultado de Gestión de Campo',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1A3B2B))),
            const SizedBox(height: 16),
            TextField(
              controller: obsCtrl,
              maxLength: 200,
              maxLines: 2,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Observación o bitácora de la visita',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF0F9B58))),
              ),
            ),
            const SizedBox(height: 8),
            ...opciones.entries.map((e) => Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              elevation: 0,
              color: const Color(0xFFF5F7F6),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: const Icon(Icons.radio_button_unchecked_rounded, color: Color(0xFF0F9B58)),
                title: Text(e.value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                onTap: () async {
                  final (lat, lng) = await ubicacionVisita();
                  await ref
                      .read(carteraViewModelProvider.notifier)
                      .marcarVisita(carteraId!,
                      resultado: e.key,
                      observacion: obsCtrl.text.trim(),
                      lat: lat,
                      lng: lng);
                  if (context.mounted) Navigator.pop(context);
                  if (context.mounted) context.pop();
                },
              ),
            )),
          ],
        ),
      ),
    );
  }
}

Future<(double?, double?)> ubicacionVisita() async {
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

class _Contenido extends StatelessWidget {
  final FichaCliente ficha;
  const _Contenido({required this.ficha});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Encabezado(ficha: ficha),
        const SizedBox(height: 12),
        _BotonUbicacionNegocio(clienteId: ficha.id),
        const SizedBox(height: 12),
        _SeccionContacto(ficha: ficha),
        const SizedBox(height: 12),
        _SeccionPosicion(pos: ficha.posicion),
        const SizedBox(height: 12),
        if (ficha.comportamiento.isNotEmpty) ...[
          _SeccionComportamiento(datos: ficha.comportamiento, ind: ficha.indicadores),
          const SizedBox(height: 12),
        ],
        _SeccionHistorial(historial: ficha.historial),
        const SizedBox(height: 12),
        _SeccionOferta(ficha: ficha),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _Tarjeta extends StatelessWidget {
  final String titulo;
  final Widget child;
  final IconData? icono;

  const _Tarjeta({required this.titulo, required this.child, this.icono});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icono != null) ...[
                  Icon(icono, size: 18, color: const Color(0xFF0F9B58)),
                  const SizedBox(width: 8),
                ],
                Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1A3B2B))),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: Divider(height: 1, color: Color(0xFFEEEEEE)),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  final FichaCliente ficha;
  const _Encabezado({required this.ficha});

  String get _iniciales {
    final n = ficha.nombres.isNotEmpty ? ficha.nombres[0] : '';
    final a = ficha.apellidos.isNotEmpty ? ficha.apellidos[0] : '';
    return '$n$a'.toUpperCase();
  }

  Future<void> _llamar() async {
    final tel = ficha.telefono;
    if (tel == null || tel.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: tel);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: const Color(0xFF0F9B58).withAlpha(30),
                  child: Text(_iniciales, style: const TextStyle(color: Color(0xFF0F9B58), fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ficha.nombreCompleto, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A3B2B))),
                      const SizedBox(height: 2),
                      Text('DNI/RUC: ${ficha.numeroDocumento}', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12.0),
              child: Divider(height: 1, color: Color(0xFFEEEEEE)),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SemaforoRiesgo(calificacionSbs: ficha.calificacionSbs),
                if ((ficha.telefono ?? '').isNotEmpty)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F9B58),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    onPressed: _llamar,
                    icon: const Icon(Icons.call, size: 16),
                    label: const Text('Contactar', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BotonUbicacionNegocio extends ConsumerStatefulWidget {
  final String clienteId;
  const _BotonUbicacionNegocio({required this.clienteId});
  @override
  ConsumerState<_BotonUbicacionNegocio> createState() => _BotonUbicacionNegocioState();
}

class _BotonUbicacionNegocioState extends ConsumerState<_BotonUbicacionNegocio> {
  bool _cargando = false;

  Future<void> _actualizar() async {
    setState(() => _cargando = true);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        _msg('Permiso de ubicación denegado.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      String dir = '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}';
      try {
        final marks = await placemarkFromCoordinates(pos.latitude, pos.longitude);
        if (marks.isNotEmpty) {
          final m = marks.first;
          dir = [m.thoroughfare, m.subLocality, m.locality, m.administrativeArea]
              .where((e) => e != null && e.isNotEmpty)
              .join(', ');
        }
      } catch (_) {}

      if (!mounted) return;
      final ctrl = TextEditingController(text: dir);
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Georreferenciación de Negocio', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('GPS: ${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                maxLines: 2,
                style: const TextStyle(fontSize: 14),
                decoration: const InputDecoration(labelText: 'Dirección o referencia validada'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar', style: TextStyle(color: Colors.grey))),
            FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F9B58)),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Guardar Coordenadas')),
          ],
        ),
      );
      if (confirmar != true) return;

      final ok = await ref.read(fichaRepositoryProvider).actualizarUbicacion(
        clienteId: widget.clienteId,
        lat: pos.latitude,
        lng: pos.longitude,
        direccion: ctrl.text.trim(),
      );
      _msg(ok ? 'Georreferencia grabada con éxito.' : 'Ubicación retenida (sincronización diferida).');
    } catch (_) {
      _msg('Error en el sensor GPS del dispositivo.');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _msg(String m) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF0F9B58),
          side: const BorderSide(color: Color(0xFF0F9B58), width: 1.2),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: _cargando
            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0F9B58)))
            : const Icon(Icons.share_location_rounded, size: 18),
        label: const Text('ACTUALIZAR GEOLOCALIZACIÓN DEL NEGOCIO', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.3)),
        onPressed: _cargando ? null : _actualizar,
      ),
    );
  }
}

class _SeccionContacto extends StatelessWidget {
  final FichaCliente ficha;
  const _SeccionContacto({required this.ficha});

  @override
  Widget build(BuildContext context) {
    return _Tarjeta(
      titulo: 'Datos Generales y de Localización',
      icono: Icons.home_work_outlined,
      child: Column(
        children: [
          _fila(Icons.phone_iphone_rounded, 'Celular', ficha.telefono ?? '—'),
          _fila(Icons.map_rounded, 'Domicilio', ficha.direccion ?? '—'),
          _fila(Icons.storefront_rounded, 'Establecimiento', '${ficha.nombreNegocio ?? '—'} (${ficha.tipoNegocio ?? '—'})'),
          _fila(Icons.date_range_rounded, 'Madurez de Empresa', '${ficha.antiguedadNegocioMeses ?? 0} meses en el giro'),
        ],
      ),
    );
  }

  Widget _fila(IconData icon, String label, String valor) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 10),
        Text('$label: ', style: const TextStyle(color: Colors.grey, fontSize: 13)),
        Expanded(child: Text(valor, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13, color: Color(0xFF2C3E50)))),
      ],
    ),
  );
}

class _SeccionPosicion extends StatelessWidget {
  final PosicionCliente pos;
  const _SeccionPosicion({required this.pos});

  @override
  Widget build(BuildContext context) {
    return _Tarjeta(
      titulo: 'Posición y Riesgo Consolidado',
      icono: Icons.account_balance_wallet_outlined,
      child: Column(
        children: [
          Row(
            children: [
              _kpi('Deuda Consolidada', Formatters.soles(pos.deudaTotal), const Color(0xFF0F9B58)),
              _kpi('Créditos Activos', '${pos.cuentasVigentes} vigentes', const Color(0xFF2C3E50)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _kpi('Créditos en Mora', '${pos.cuentasMora} cuentas', pos.cuentasMora > 0 ? Colors.redAccent : const Color(0xFF0F9B58)),
              _kpi('Mora Máxima SBS', '${pos.diasMayorMora} días', pos.diasMayorMora > 2 ? Colors.redAccent : const Color(0xFF0F9B58)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kpi(String label, String valor, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(10),
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: const Color(0xFFF8F9FA), borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 2),
          Text(valor, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    ),
  );
}

class _SeccionComportamiento extends StatelessWidget {
  final List<int> datos;
  final IndicadoresComportamiento? ind;

  const _SeccionComportamiento({required this.datos, this.ind});

  static const _meses = ['E', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];

  Color _color(int v) => switch (v) {
    1 => const Color(0xFF4CAF50),
    2 => const Color(0xFFE53935),
    _ => Colors.grey.shade300,
  };

  @override
  Widget build(BuildContext context) {
    return _Tarjeta(
      titulo: 'Vector de Maduración de Pagos (12M)',
      icono: Icons.bar_chart_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          SizedBox(
            height: 120,
            child: BarChart(
              BarChartData(
                maxY: 2,
                alignment: BarChartAlignment.spaceAround,
                gridData: const FlGridData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) {
                        final i = v.toInt();
                        if (i < 0 || i >= _meses.length) return const SizedBox();
                        return Text(_meses[i], style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold));
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(datos.length, (i) {
                  final v = datos[i];
                  return BarChartGroupData(x: i, barRods: [
                    BarChartRodData(
                      toY: v == 0 ? 0.3 : v.toDouble(),
                      color: _color(v),
                      width: 10,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                  ]);
                }),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Leyenda(color: Color(0xFF4CAF50), texto: 'Puntual'),
              SizedBox(width: 16),
              _Leyenda(color: Color(0xFFE53935), texto: 'Mora'),
              SizedBox(width: 16),
              _Leyenda(color: Color(0xFFE0E0E0), texto: 'Sin obligación'),
            ],
          ),
          if (ind != null) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: Divider(color: Color(0xFFEEEEEE)),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _ind('Puntualidad', '${ind!.pctPuntual}%'),
                _ind('Mora Media', '${ind!.diasPromMora} días'),
                _ind('Total Amortizado', Formatters.soles(ind!.montoPagado)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _ind(String label, String valor) => Column(
    children: [
      Text(valor, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F9B58), fontSize: 14)),
      const SizedBox(height: 2),
      Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
    ],
  );
}

class _Leyenda extends StatelessWidget {
  final Color color;
  final String texto;
  const _Leyenda({required this.color, required this.texto});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(texto, style: const TextStyle(fontSize: 11, color: Colors.grey)),
    ],
  );
}

class _SeccionHistorial extends StatelessWidget {
  final List<CreditoHistorial> historial;
  const _SeccionHistorial({required this.historial});

  @override
  Widget build(BuildContext context) {
    return _Tarjeta(
      titulo: 'Historial de Productos Internos (${historial.length})',
      icono: Icons.history_edu_rounded,
      child: historial.isEmpty
          ? const Padding(
        padding: EdgeInsets.symmetric(vertical: 8.0),
        child: Text('Sin operaciones previas registradas.', style: TextStyle(color: Colors.grey, fontSize: 13)),
      )
          : Column(
        children: historial.map((c) {
          final pct = c.cuotasTotal == 0 ? 0 : ((c.cuotasPagadas / c.cuotasTotal) * 100).round();
          final esVencido = c.estado == 'vencido';
          return Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFF8F9FA), borderRadius: BorderRadius.circular(10)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${c.producto} · ${Formatters.soles(c.montoDesembolsado)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1A3B2B))),
                      const SizedBox(height: 2),
                      Text('${c.plazoMeses} meses · TEA ${c.tea}% · $pct% pagado', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: esVencido ? Colors.red.withAlpha(20) : Colors.green.withAlpha(20),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    c.estado.toUpperCase(),
                    style: TextStyle(color: esVencido ? Colors.red : const Color(0xFF0F9B58), fontSize: 9, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _SeccionOferta extends StatelessWidget {
  final FichaCliente ficha;
  const _SeccionOferta({required this.ficha});

  @override
  Widget build(BuildContext context) {
    final oferta = ficha.oferta;
    if (oferta == null) {
      return _Tarjeta(
        titulo: 'Campaña o Oferta Comercial',
        icono: Icons.local_offer_outlined,
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 8.0),
          child: Text('Sin campañas preaprobadas asignadas vigentes.', style: TextStyle(color: Colors.grey, fontSize: 13)),
        ),
      );
    }
    final o = oferta;
    return Card(
      color: const Color(0xFFE8F5E9),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFF81C784), width: 1)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.verified_rounded, color: Color(0xFF2E7D32), size: 20),
                const SizedBox(width: 8),
                Text('LÍNEA PREAPROBADA DISPONIBLE', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2E7D32), fontSize: 13, letterSpacing: 0.3)),
              ],
            ),
            const SizedBox(height: 10),
            Text(Formatters.soles(o.montoMaximo), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20))),
            const SizedBox(height: 4),
            Text('Plazo Sugerido: ${o.plazoSugeridoMeses} meses  ·  TEA: ${o.teaReferencial}%  ·  Score: ${o.scoreConfianza}%',
                style: TextStyle(color: Colors.green.shade900, fontSize: 12, fontWeight: FontWeight.w500)),
            if (o.fechaVencimiento != null) ...[
              const SizedBox(height: 2),
              Text('Vencimiento de Campaña: ${o.fechaVencimiento}', style: TextStyle(fontSize: 11, color: Colors.green.shade800)),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.bolt_rounded, size: 18),
                label: const Text('PRELLENAR SOLICITUD CON OFERTA', style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () => context.push('/solicitud', extra: {
                  'monto': o.montoMaximo,
                  'plazo': o.plazoSugeridoMeses,
                  'datos': {
                    'numero_documento': ficha.numeroDocumento,
                    'nombres': ficha.nombres,
                    'apellidos': ficha.apellidos,
                    'telefono': ficha.telefono,
                    'tipo_negocio': ficha.tipoNegocio,
                    'nombre_negocio': ficha.nombreNegocio,
                    'monto_solicitado': o.montoMaximo,
                    'plazo_meses': o.plazoSugeridoMeses,
                  },
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}