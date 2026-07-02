import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';

/// Umbral de nitidez institucional (varianza del operador Laplaciano).
/// Por debajo de este índice la imagen es considerada borrosa (RF-54).
const double _umbralNitidez = 80;

/// Calcula la varianza del Laplaciano como métrica matemática de nitidez (RF-54).
Future<double> _varianzaLaplaciano(String path) async {
  final bytes = await File(path).readAsBytes();
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return 0;

  // Redimensionamos temporalmente para optimizar el procesamiento en hilos móviles
  final gray = img.grayscale(img.copyResize(decoded, width: 400));
  final lap = img.convolution(gray, filter: const [0, 1, 0, 1, -4, 1, 0, 1, 0]);

  double sum = 0;
  double sumSq = 0;
  final n = lap.width * lap.height;

  for (var y = 0; y < lap.height; y++) {
    for (var x = 0; x < lap.width; x++) {
      final l = img.getLuminance(lap.getPixel(x, y)).toDouble();
      sum += l;
      sumSq += l * l;
    }
  }
  if (n == 0) return 0;
  final mean = sum / n;
  return (sumSq / n) - mean * mean;
}

/// M6 — Pantalla de digitalización y validación de expedientes en campo (HU-21/22).
class DocumentosScreen extends StatefulWidget {
  const DocumentosScreen({super.key});
  @override
  State<DocumentosScreen> createState() => _DocumentosScreenState();
}

class _DocumentosScreenState extends State<DocumentosScreen> {
  final _picker = ImagePicker();
  bool _procesandoFoto = false;

  // Estructura de control de expedientes: tipo -> (Etiqueta, Requerido)
  static const _docs = <String, (String, bool)>{
    'dni_anverso': ('DNI Titular (Anverso)', true),
    'dni_reverso': ('DNI Titular (Reverso)', true),
    'foto_negocio': ('Evidencia Local / Negocio', true),
    'foto_visita': ('Foto de Verificación (Asesor + Cliente)', true),
    'ruc': ('Ficha RUC (Opcional)', false),
    'recibo_servicios': ('Recibo de Servicios (Opcional)', false),
  };

  final Map<String, String> _capturas = {};
  final Map<String, double> _nitidez = {};
  final Map<String, int> _tamanios = {};

  Future<void> _capturar(String tipo) async {
    setState(() => _procesandoFoto = true);
    try {
      final XFile? foto = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 95,
        maxWidth: 1800,
      );
      if (foto == null) return;

      final scoreNitidez = await _varianzaLaplaciano(foto.path);

      if (scoreNitidez < _umbralNitidez) {
        if (mounted) {
          await showDialog<void>(
            context: context,
            builder: (_) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.orange),
                  SizedBox(width: 8),
                  Text('Captura Deficiente'),
                ],
              ),
              content: Text(
                  'La imagen detectada no cumple con los niveles mínimos de legibilidad exigidos (Score: ${scoreNitidez.toStringAsFixed(0)} / Umbral: $_umbralNitidez).\n\nPor favor, capture el documento nuevamente asegurando un buen enfoque e iluminación.'),
              actions: [
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F9B58)),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          );
        }
        return;
      }

      // Motor de compresión iterativo a bajo nivel para limitar peso máximo a 800 KB (RF-54)
      final (pathComprimido, kb) = await _comprimirAUmbral(foto.path);
      setState(() {
        _capturas[tipo] = pathComprimido;
        _nitidez[tipo] = scoreNitidez;
        _tamanios[tipo] = kb;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error de inicialización de la cámara física.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _procesandoFoto = false);
    }
  }

  Future<(String, int)> _comprimirAUmbral(String path) async {
    final bytes = await File(path).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return (path, (bytes.length / 1024).round());

    var q = 90;
    var out = img.encodeJpg(decoded, quality: q);
    while (out.length > 800 * 1024 && q > 30) {
      q -= 10;
      out = img.encodeJpg(decoded, quality: q);
    }
    final nuevoPath = '${path}_compressed.jpg';
    await File(nuevoPath).writeAsBytes(out);
    return (nuevoPath, (out.length / 1024).round());
  }

  void _verImagen(String tipo) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withAlpha(230),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0, // Cumple con zoom de pinza libre (RF-55)
                child: Center(child: Image.file(File(_capturas[tipo]!))),
              ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: CircleAvatar(
                backgroundColor: Colors.black.withAlpha(100),
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 24,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withAlpha(150),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Nitidez: ${_nitidez[tipo]?.toStringAsFixed(0)} pts',
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Peso: ${_tamanios[tipo]} KB',
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final llavesDocs = _docs.keys.toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F5),
      appBar: AppBar(
        title: const Text('Digitalización de Expediente', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18)),
        centerTitle: true,
        backgroundColor: const Color(0xFF0F9B58),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: llavesDocs.length,
            itemBuilder: (context, index) {
              final llave = llavesDocs[index];
              final docInfo = _docs[llave]!;
              final label = docInfo.$1;
              final esRequerido = docInfo.$2;
              final estaCapturado = _capturas.containsKey(llave);

              return Card(
                elevation: 0,
                margin: const EdgeInsets.symmetric(vertical: 5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        estaCapturado ? Icons.check_circle_rounded : Icons.camera_enhance_rounded,
                        color: estaCapturado ? const Color(0xFF0F9B58) : Colors.grey,
                        size: 32,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                if (esRequerido && !estaCapturado)
                                  const Text(' *', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            if (estaCapturado)
                              Text(
                                'Compreso: ${_tamanios[llave]} KB · Lap: ${_nitidez[llave]?.toStringAsFixed(0)}',
                                style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500),
                              )
                            else
                              const Text('Pendiente de captura física', style: TextStyle(fontSize: 11, color: Colors.grey)),
                          ],
                        ),
                      ),
                      if (estaCapturado) ...[
                        IconButton(
                          icon: const Icon(Icons.visibility_rounded, color: Color(0xFF1A3B2B)),
                          onPressed: () => _verImagen(llave),
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh_rounded, color: Colors.orange),
                          onPressed: () => _capturar(llave),
                        ),
                      ] else
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF0F9B58),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: () => _capturar(llave),
                          icon: const Icon(Icons.add_a_photo_rounded, size: 16),
                          label: const Text('FOTO', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          if (_procesandoFoto)
            Container(
              color: Colors.black.withAlpha(90),
              child: const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: Color(0xFF0F9B58)),
                        SizedBox(width: 16),
                        Text('Analizando nitidez...', style: TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}