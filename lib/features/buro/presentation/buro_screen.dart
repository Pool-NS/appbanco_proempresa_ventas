import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/gradient_app_bar.dart';
import '../../../shared/widgets/semaforo_riesgo.dart';
import '../../../shared/widgets/signature_pad.dart';
import '../data/buro_repository.dart';
import 'buro_viewmodel.dart';

/// M7 — Consulta de buró y validación de políticas (HU-23/24). Adaptado a Financiera ProEmpresa.
class BuroScreen extends ConsumerStatefulWidget {
  const BuroScreen({super.key});
  @override
  ConsumerState<BuroScreen> createState() => _BuroScreenState();
}

class _BuroScreenState extends ConsumerState<BuroScreen> {
  final _dni = TextEditingController();
  final _firma = SignatureController();
  bool _consiente = false;

  @override
  void initState() {
    super.initState();
    // La firma habilita el botón; al dibujar se refresca la pantalla.
    _firma.addListener(_onFirma);
  }

  void _onFirma() => setState(() {});

  @override
  void dispose() {
    _firma.removeListener(_onFirma);
    _firma.dispose();
    _dni.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(buroViewModelProvider);
    return Scaffold(
      appBar: const GradientAppBar(title: 'Evaluación de Riesgo Comercial'), // 📌 Título corporativo renovado
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _dni,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 8,
            decoration: const InputDecoration(
                labelText: 'Documento de Identidad (DNI)', counterText: ''), // 📌 Etiqueta formalizada
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          // Consentimiento (RF-57, Ley 29733)
          CheckboxListTile(
            value: _consiente,
            activeColor: AppColors.primary,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text(
              'El cliente otorga consentimiento expreso para la consulta en centrales de riesgo '
                  '(Cumplimiento de la Ley 29733 de Protección de Datos Personales).', // 📌 Texto mejor redactado
              style: TextStyle(fontSize: 13),
            ),
            onChanged: (v) => setState(() => _consiente = v ?? false),
          ),
          // Firma digital de consentimiento (RF-57, Ley 29733).
          if (_consiente) ...[
            const SizedBox(height: 12),
            const Text('Firma digitalizada de conformidad del titular:', // 📌 Título del pad estilizado
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            SignaturePad(controller: _firma, height: 150),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: (!_consiente ||
                _firma.isEmpty ||
                state.cargando ||
                _dni.text.trim().length != 8)
                ? null
                : () => ref
                .read(buroViewModelProvider.notifier)
                .consultar(_dni.text.trim()),
            icon: state.cargando
                ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.analytics_outlined), // 📌 Icono analítico moderno
            label: const Text('Consultar Historial'), // 📌 Texto del botón diferenciado
          ),
          if (!_consiente || _firma.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                  'Aviso: Es obligatorio registrar la autorización firmada del cliente '
                      'para proceder con la consulta en centrales (Ley 29733).',
                  style:
                  TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ),
          if (state.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(state.error!,
                  style: const TextStyle(color: AppColors.danger)),
            ),
          if (state.resultado != null) ...[
            const SizedBox(height: 16),
            _ResultadoBuroCard(r: state.resultado!),
          ],
        ],
      ),
    );
  }
}

class _ResultadoBuroCard extends StatelessWidget {
  final ResultadoBuro r;
  const _ResultadoBuroCard({required this.r});

  @override
  Widget build(BuildContext context) {
    if (r.enListaNegra) {
      return Card(
        color: AppColors.danger.withValues(alpha: 0.12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.danger),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.gpp_bad_outlined, color: AppColors.danger), // 📌 Icono de escudo de restricción
                  SizedBox(width: 8),
                  Text('Solicitante Restringido', // 📌 Texto personalizado
                      style: TextStyle(
                          color: AppColors.danger,
                          fontWeight: FontWeight.bold,
                          fontSize: 16)),
                ],
              ),
              const SizedBox(height: 8),
              Text(r.motivoBloqueo ?? 'El documento figura en las listas internas de restricción.'),
              const SizedBox(height: 6),
              const Text('Política Crediticia: No se permite iniciar procesos de venta con este cliente.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            ],
          ),
        ),
      );
    }

    return Card(
      elevation: 2, // 📌 Le da relieve para despegarlo del fondo gris limpio
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SemaforoRiesgo(calificacionSbs: r.calificacionSbs),
            const Divider(height: 20),
            _fila('Entidades con Deuda', '${r.entidadesConDeuda}'),
            _fila('Obligación Crediticia Total', Formatters.soles(r.deudaTotal)), // 📌 Nombres técnicos refinados
            _fila('Mayor Línea Asignada', Formatters.soles(r.mayorDeuda)),
            _fila('Días Máximos en Mora', '${r.diasMayorMora}'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(r.interpretacion,
                  style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fila(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(k, style: const TextStyle(color: AppColors.textSecondary)),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}