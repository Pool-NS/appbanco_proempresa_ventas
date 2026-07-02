import 'package:flutter/material.dart';

class DesertorScreen extends StatefulWidget {
  const DesertorScreen({super.key});

  @override
  State<DesertorScreen> createState() => _DesertorScreenState();
}

class _DesertorScreenState extends State<DesertorScreen> {
  final _motivoController = TextEditingController();
  final _obsController = TextEditingController();

  @override
  void dispose() {
    _motivoController.dispose();
    _obsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F5),
      appBar: AppBar(
        title: const Text('Clientes Desertores', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18)),
        centerTitle: true,
        backgroundColor: const Color(0xFF0F9B58),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(18.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sustento de Deserción',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A3B2B)),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Registre los factores determinantes por los cuales el cliente no desea continuar con la renovación del crédito.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12.0),
                  child: Divider(color: Color(0xFFEEEEEE)),
                ),
                const Text('Motivo Principal de Abandono', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _motivoController,
                  style: const TextStyle(color: Colors.black54, fontSize: 14),
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Ej. Tasa de interés de la competencia',
                    prefixIcon: Icon(Icons.warning_amber_outlined, color: Color(0xFF0F9B58)),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Observaciones de Campo', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _obsController,
                  maxLines: 3,
                  style: const TextStyle(color: Colors.black54, fontSize: 14),
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Detalle la situación comercial del cliente...',
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F9B58),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Sustento guardado localmente.'), behavior: SnackBarBehavior.floating),
                      );
                    },
                    child: const Text('REGISTRAR DESERCIÓN', style: TextStyle(fontWeight: FontWeight.bold)),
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