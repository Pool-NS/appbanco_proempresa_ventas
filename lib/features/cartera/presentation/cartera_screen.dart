import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/network/network_monitor.dart';
import '../../../core/storage/local_db.dart';
import '../../../core/sync/sync_nocturna.dart';
import '../../alertas/data/alertas_repository.dart';
import '../../auth/domain/asesor_model.dart';
import '../../auth/presentation/login_viewmodel.dart';
import '../../solicitud/data/solicitud_local_datasource.dart';
import '../../../shared/widgets/cliente_card.dart';
import '../domain/cartera_model.dart';
import 'cartera_viewmodel.dart';

/// Pantalla de cartera diaria (M1) - Rediseño Total Material 3 ProEmpresa.
class CarteraScreen extends ConsumerStatefulWidget {
  const CarteraScreen({super.key});

  @override
  ConsumerState<CarteraScreen> createState() => _CarteraScreenState();
}

class _CarteraScreenState extends ConsumerState<CarteraScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final asesor = ref.read(loginViewModelProvider).asesor;
      if (asesor != null) {
        ref.read(carteraViewModelProvider.notifier).cargar(asesor.id);
        SyncNocturna.programar();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final asesor = ref.watch(loginViewModelProvider).asesor;
    final state = ref.watch(carteraViewModelProvider);
    final vm = ref.read(carteraViewModelProvider.notifier);

    ref.listen(connectivityStreamProvider, (prev, next) {
      final volvio = (prev?.value ?? true) == false && next.value == true;
      if (volvio) {
        vm.refrescar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Conexión recuperada — Sincronizando datos...'),
          ),
        );
      }
    });

    ref.listen(carteraViewModelProvider, (prev, next) {
      if (prev?.status != next.status &&
          next.status == CarteraStatus.ready &&
          !next.desdeCache) {
        ref.invalidate(ultimaSyncProvider);
      }
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: Text(
          AppStrings.carteraTitle,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF0F9B58),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          Consumer(builder: (context, ref, _) {
            final n = ref.watch(alertasNoLeidasProvider).valueOrNull ?? 0;
            return IconButton(
              tooltip: 'Alertas',
              onPressed: () => context.push('/alertas'),
              icon: Badge(
                isLabelVisible: n > 0,
                backgroundColor: const Color(0xFFE53935),
                label: Text('$n', style: const TextStyle(color: Colors.white)),
                child: const Icon(Icons.notifications_none_rounded, size: 26),
              ),
            );
          }),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 26),
            tooltip: AppStrings.actualizar,
            onPressed: vm.refrescar,
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: _Drawer(asesor: asesor),
      body: Column(
        children: [
          if (state.desdeCache) const _OfflineBanner(),
          _EncabezadoRedisenado(state: state),
          _FiltrosRedisenados(state: state, onChanged: vm.cambiarFiltro),
          _BuscadorRedisenado(onChanged: vm.buscar),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: _Lista(state: state),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFB74D), width: 1),
      ),
      child: const Row(
        children: [
          Icon(Icons.cloud_off_rounded, size: 20, color: Color(0xFFE65100)),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              AppStrings.modoOffline,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFFE65100)),
            ),
          ),
        ],
      ),
    );
  }
}

class _EncabezadoRedisenado extends StatelessWidget {
  final CarteraState state;
  const _EncabezadoRedisenado({required this.state});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(12),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Resumen de Cartera',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black54),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${state.total} Clientes Totales',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F9B58).withAlpha(30),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${(state.progreso * 100).toStringAsFixed(0)}% Completado',
                  style: const TextStyle(color: Color(0xFF0F9B58), fontWeight: FontWeight.bold, fontSize: 12),
                ),
              )
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _ItemMetrica(label: 'Visitados', total: state.visitados, color: const Color(0xFF0F9B58)),
              const SizedBox(width: 12),
              _ItemMetrica(label: 'Pendientes', total: state.pendientes, color: const Color(0xFFF57C00)),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: state.progreso,
              minHeight: 10,
              backgroundColor: const Color(0xFFEEEEEE),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF0F9B58)),
            ),
          ),
          Consumer(builder: (context, ref, _) {
            final dt = ref.watch(ultimaSyncProvider).valueOrNull;
            if (dt == null) return const SizedBox.shrink();
            final ahora = DateTime.now();
            final esHoy = dt.year == ahora.year && dt.month == ahora.month && dt.day == ahora.day;
            final hh = dt.hour.toString().padLeft(2, '0');
            final mm = dt.minute.toString().padLeft(2, '0');
            final cuando = esHoy ? 'hoy a las $hh:$mm' : '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} $hh:$mm';
            return Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  const Icon(Icons.sync_rounded, size: 14, color: Colors.black38),
                  const SizedBox(width: 4),
                  Text(
                    '${AppStrings.ultimaActualizacion}: $cuando',
                    style: const TextStyle(fontSize: 11, color: Colors.black45, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ItemMetrica extends StatelessWidget {
  final String label;
  final int total;
  final Color color;
  const _ItemMetrica({required this.label, required this.total, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFECEFF1)),
        ),
        child: Row(
          children: [
            Container(width: 6, height: 24, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: Colors.black45, fontWeight: FontWeight.w600)),
                Text('$total', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
              ],
            )
          ],
        ),
      ),
    );
  }
}

class _FiltrosRedisenados extends StatelessWidget {
  final CarteraState state;
  final ValueChanged<FiltroCartera> onChanged;
  const _FiltrosRedisenados({required this.state, required this.onChanged});

  static const _labels = {
    FiltroCartera.todos: 'Todos',
    FiltroCartera.renovaciones: 'Renovaciones',
    FiltroCartera.nuevas: 'Nuevas',
    FiltroCartera.enMora: 'En mora',
    FiltroCartera.visitados: 'Visitados',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: _labels.entries.map((e) {
          final sel = state.filtro == e.key;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(e.value),
              selected: sel,
              labelStyle: TextStyle(
                color: sel ? Colors.white : const Color(0xFF333333),
                fontWeight: sel ? FontWeight.bold : FontWeight.w500,
                fontSize: 13,
              ),
              selectedColor: const Color(0xFF0F9B58),
              backgroundColor: Colors.white,
              checkmarkColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: sel ? Colors.transparent : const Color(0xFFDDDDDD)),
              ),
              onSelected: (_) => onChanged(e.key),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _BuscadorRedisenado extends StatelessWidget {
  final ValueChanged<String> onChanged;
  const _BuscadorRedisenado({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(8),
              blurRadius: 6,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: TextField(
          onChanged: onChanged,
          style: const TextStyle(color: Color(0xFF222222), fontSize: 14),
          decoration: InputDecoration(
            hintText: AppStrings.buscarCliente,
            hintStyle: const TextStyle(color: Colors.black38),
            prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF0F9B58)),
            isDense: true,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.transparent)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF0F9B58), width: 1.5)),
          ),
        ),
      ),
    );
  }
}

class _Lista extends ConsumerWidget {
  final CarteraState state;
  const _Lista({required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (state.status == CarteraStatus.loading) {
      return const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF0F9B58))));
    }
    if (state.status == CarteraStatus.error) {
      return Center(child: Text(state.error ?? AppStrings.errorGenerico, style: const TextStyle(color: Colors.redAccent)));
    }
    final visibles = state.visibles;
    if (visibles.isEmpty) {
      return const Center(child: Text(AppStrings.sinClientes, style: TextStyle(color: Colors.black45, fontWeight: FontWeight.w500)));
    }
    final vm = ref.read(carteraViewModelProvider.notifier);

    Widget tarjeta(CarteraItem item) => ClienteCard(
      nombre: item.clienteNombre,
      documentoCensurado: item.documento,
      tipoGestion: item.tipoGestion,
      montoCredito: item.montoCredito,
      prioridad: item.prioridad,
      visitado: item.visitado,
      onTap: () => context.push('/ficha/${item.clienteId}', extra: item.id),
    );

    if (state.puedeReordenar) {
      return ReorderableListView.builder(
        itemCount: visibles.length,
        onReorder: vm.reordenar,
        itemBuilder: (context, i) {
          final item = visibles[i];
          return ReorderableDragStartListener(
            key: ValueKey(item.id),
            index: i,
            child: tarjeta(item),
          );
        },
      );
    }

    return RefreshIndicator(
      color: const Color(0xFF0F9B58),
      onRefresh: () => vm.refrescar(),
      child: ListView.builder(
        itemCount: visibles.length,
        padding: const EdgeInsets.only(bottom: 20),
        itemBuilder: (context, i) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: tarjeta(visibles[i]),
        ),
      ),
    );
  }
}

class _Drawer extends ConsumerWidget {
  final AsesorModel? asesor;
  const _Drawer({this.asesor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = asesor?.perfil ?? PerfilAsesor.operador;
    final nombreAsesor = asesor?.nombreCompleto ?? 'Asesor';

    // Extraemos la inicial del asesor de forma segura para usarla como Avatar personalizado
    final inicial = nombreAsesor.trim().isNotEmpty ? nombreAsesor.trim()[0].toUpperCase() : 'A';

    final items = <(IconData, String, String)>[
      (Icons.list_alt_rounded, 'Cartera', '/cartera'),
      (Icons.map_rounded, 'Ruta', '/ruta'),
      (Icons.person_outline_rounded, 'Ficha cliente', '/ficha'),
      (Icons.fact_check_outlined, 'Pre-evaluación', '/preevaluacion'),
      (Icons.person_off_outlined, 'Cliente desertor', '/desertor'),
      (Icons.assignment_outlined, 'Solicitud', '/solicitud'),
      (Icons.calculate_outlined, 'Simulador', '/simulador'),
      (Icons.history_toggle_off_rounded, 'Mis solicitudes', '/historial'),
      (Icons.campaign_outlined, 'Campañas', '/campanas'),
      (Icons.camera_alt_outlined, 'Documentos', '/documentos'),
      (Icons.credit_score_rounded, 'Consulta buró', '/buro'),
      (Icons.dashboard_customize_outlined, 'Estado solicitudes', '/estado'),
      (Icons.monetization_on_outlined, 'Cobranza', '/cobranza'),
      if (perfil.puedeSupervisar)
        (Icons.analytics_outlined, 'Reportes', '/reportes'),
    ];

    return Drawer(
      backgroundColor: Colors.white,
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(
              color: Color(0xFF0F9B58), // Verde Oficial Financiera ProEmpresa
            ),
            accountName: Text(
              nombreAsesor,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            accountEmail: Text(
              perfil.label,
              style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w500),
            ),
            // CORRECCIÓN TOTAL: Se eliminaron imágenes en caché.
            // Ahora se renderiza la inicial del asesor en una tipografía elegante,
            // acompañada de un sub-icono financiero de maletín de negocios de manera inequívoca.
            currentAccountPicture: Stack(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.white,
                  radius: 36,
                  child: Text(
                    inicial,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900, // <--- CAMBIADO AQUÍ (Grosor ultra-fuerte)
                      color: Color(0xFF0F9B58),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Color(0xFF023E17),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.business_center_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: items.map((it) {
                final esCartera = it.$3 == '/cartera';
                return ListTile(
                  horizontalTitleGap: 12,
                  leading: Icon(it.$1, color: esCartera ? const Color(0xFF0F9B58) : Colors.black54),
                  title: Text(
                    it.$2,
                    style: TextStyle(
                      color: esCartera ? const Color(0xFF0F9B58) : Colors.black87,
                      fontWeight: esCartera ? FontWeight.bold : FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                  selected: esCartera,
                  selectedTileColor: const Color(0xFF0F9B58).withAlpha(15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  onTap: () {
                    Navigator.pop(context);
                    if (!esCartera) context.push(it.$3);
                  },
                );
              }).toList(),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            horizontalTitleGap: 12,
            leading: const Icon(Icons.logout_rounded, color: AppColors.danger),
            title: const Text(
              AppStrings.cerrarSesion,
              style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold, fontSize: 14),
            ),
            onTap: () => _cerrarSesion(context, ref, asesor),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Future<void> _cerrarSesion(BuildContext context, WidgetRef ref, AsesorModel? asesor) async {
    var pendientes = 0;
    try {
      pendientes = await LocalDb.instance.contarPendientesSync();
      if (asesor != null) {
        final borradores = await SolicitudLocalDataSource().listar(asesor.id);
        pendientes += borradores.length;
      }
    } catch (_) {}

    if (!context.mounted) return;
    if (pendientes > 0) {
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Cerrar sesión'),
          content: Text('Tienes $pendientes elemento(s) sin sincronizar. ¿Cerrar de todas formas?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Cerrar de todas formas'),
            ),
          ],
        ),
      );
      if (confirmar != true) return;
    }

    await LocalDb.instance.limpiarCacheSesion();
    await ref.read(loginViewModelProvider.notifier).logout();
    if (context.mounted) context.go('/login');
  }
}