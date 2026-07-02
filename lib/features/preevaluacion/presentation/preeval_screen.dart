import 'package:flutter/material.dart';

class PreevalResult {
  final String puntaje;
  final String estado;
  PreevalResult(this.puntaje, this.estado);
}

class PreevalScreen extends StatefulWidget {
  const PreevalScreen({super.key});

  @override
  State<PreevalScreen> createState() => _PreevalScreenState();
}

class _PreevalScreenState extends State<PreevalScreen> {
  final _dniController = TextEditingController();
  final _nombreController = TextEditingController();
  final _ingresosController = TextEditingController();
  final _egresosController = TextEditingController();

  PreevalResult? _resultado;

  @override
  void dispose() {
    _dniController.dispose();
    _nombreController.dispose();
    _ingresosController.dispose();
    _egresosController.dispose();
    super.dispose();
  }

  void _evaluar() {
    setState(() {
      _resultado = PreevalResult('840', 'APTO (Riesgo Bajo)');
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = _resultado;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F5),
      appBar: AppBar(
        title: const Text('Pre-evaluación Express', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18)),
        centerTitle: true,
        backgroundColor: const Color(0xFF0F9B58),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('DATOS DEL PROSPECTO', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0A5C36))),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _dniController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black54),
                    decoration: const InputDecoration(labelText: 'Documento de Identidad (DNI)', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nombreController,
                    style: const TextStyle(color: Colors.black54, fontSize: 14),
                    decoration: const InputDecoration(labelText: 'Apellidos y Nombres', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _ingresosController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.black54, fontSize: 14),
                    decoration: const InputDecoration(labelText: 'Ingresos Mensuales Declarados (S/)', border: OutlineInputBorder(), prefixText: 'S/ '),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _egresosController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.black54, fontSize: 14),
                    decoration: const InputDecoration(labelText: 'Gastos / Obligaciones Financieras (S/)', border: OutlineInputBorder(), prefixText: 'S/ '),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0F9B58),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: _evaluar,
                      child: const Text('CALCULAR SCORE EN TIEMPO REAL', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (r != null) ...[
            const SizedBox(height: 14),
            Card(
              elevation: 0,
              color: const Color(0xFFE8F5E9),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFFA5D6A7), width: 1),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    const Icon(Icons.analytics_rounded, color: Color(0xFF2E7D32), size: 32),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Score: ${r.puntaje}',
                            style: const TextStyle(color: Colors.black87, fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Dictamen: ${r.estado}',
                            style: const TextStyle(color: Color(0xFF2E7D32), fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}