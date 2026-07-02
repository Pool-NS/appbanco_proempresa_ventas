import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../shared/utils/validators.dart';
import '../data/auth_repository.dart';
import 'login_viewmodel.dart';

/// Formulario de login del asesor (RF-01) rediseñado para Financiera ProEmpresa con efectos de Rayos lineales.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codigoCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _verPassword = false;
  bool _recordar = false;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _cargarUsuarioRecordado();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(loginViewModelProvider.notifier).cargarEstadoBloqueo();
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _cargarUsuarioRecordado() async {
    final codigo = await ref.read(authRepositoryProvider).usuarioRecordado();
    if (codigo != null && mounted) {
      setState(() {
        _codigoCtrl.text = codigo;
        _recordar = true;
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _codigoCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final codigo = _codigoCtrl.text.trim();
    await ref
        .read(authRepositoryProvider)
        .recordarUsuario(_recordar ? codigo : null);
    await ref
        .read(loginViewModelProvider.notifier)
        .login(codigo, _passCtrl.text);
  }

  String _mmss(Duration d) {
    final total = d.isNegative ? Duration.zero : d;
    final m = total.inMinutes.toString().padLeft(2, '0');
    final s = (total.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _olvidoPassword() {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('¿Olvidó su contraseña?'),
        content: const Text(
          'Las cuentas son administradas por tu agencia. Comunícate con el '
              'Administrador de tu agencia para restablecer tu contraseña.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(AppStrings.aceptar, style: TextStyle(color: Colors.teal)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(loginViewModelProvider);

    ref.listen(loginViewModelProvider, (prev, next) {
      if (next.status == AuthStatus.authenticated) context.go('/cartera');
    });

    final cargando = state.status == AuthStatus.loading;
    final bloqueado = state.estaBloqueado;

    return Scaffold(
      body: Stack(
        children: [
          // Fondo Dinámico Corporativo (Verde a Teal profundo)
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0F9B58), Color(0xFF0A5C36)],
              ),
            ),
          ),
          // Líneas decorativas cruzadas angulares (Estilo Rayones de Diseño Moderno)
          Positioned(
            top: -40,
            left: -40,
            child: Transform.rotate(
              angle: math.pi / 4,
              child: Container(width: 300, height: 4, color: Colors.white.withAlpha(20)),
            ),
          ),
          Positioned(
            top: 20,
            left: -10,
            child: Transform.rotate(
              angle: math.pi / 4,
              child: Container(width: 400, height: 2, color: Colors.white.withAlpha(15)),
            ),
          ),

          // Contenido Principal
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // LOGO CON EFECTO RAYONES Y CORTES DE LUZ LINEALES ASIMÉTRICOS
                      LogoProEmpresaConRayos(isCargando: cargando),

                      const SizedBox(height: 20),
                      const Text(
                        'Financiera ProEmpresa',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const Text(
                        'Fuerza de Ventas Comercial',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Tarjeta de Formulario con diseño asimétrico moderno
                      _TarjetaModerna(
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                AppStrings.loginTitle,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1A3B2B),
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Ingresa tus credenciales de asesor',
                                style: TextStyle(color: Colors.grey, fontSize: 13),
                              ),
                              const SizedBox(height: 24),

                              TextFormField(
                                controller: _codigoCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                enabled: !cargando && !bloqueado,
                                decoration: InputDecoration(
                                  labelText: AppStrings.codigoEmpleado,
                                  hintText: 'Ej. 0001',
                                  prefixIcon: const Icon(Icons.person_pin_outlined, color: Colors.teal),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: Colors.teal, width: 2),
                                  ),
                                ),
                                validator: Validators.codigoEmpleado,
                              ),
                              const SizedBox(height: 18),
                              TextFormField(
                                controller: _passCtrl,
                                obscureText: !_verPassword,
                                enabled: !cargando && !bloqueado,
                                decoration: InputDecoration(
                                  labelText: AppStrings.password,
                                  prefixIcon: const Icon(Icons.lock_open_outlined, color: Colors.teal),
                                  suffixIcon: IconButton(
                                    icon: Icon(_verPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                                    onPressed: () => setState(() => _verPassword = !_verPassword),
                                  ),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: Colors.teal, width: 2),
                                  ),
                                ),
                                validator: Validators.password,
                                onFieldSubmitted: (_) => _submit(),
                              ),
                              const SizedBox(height: 8),

                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: Checkbox(
                                          value: _recordar,
                                          activeColor: Colors.teal,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                          onChanged: (v) => setState(() => _recordar = v ?? false),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Text('Recordarme', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                                    ],
                                  ),
                                  TextButton(
                                    onPressed: _olvidoPassword,
                                    child: const Text(
                                      '¿Olvidó contraseña?',
                                      style: TextStyle(fontSize: 13, color: Colors.teal, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),

                              if (state.error != null)
                                Container(
                                  margin: const EdgeInsets.symmetric(vertical: 8),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(color: Colors.red.withAlpha(20), borderRadius: BorderRadius.circular(8)),
                                  child: Text(state.error!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
                                ),
                              if (bloqueado)
                                Container(
                                  margin: const EdgeInsets.symmetric(vertical: 8),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(color: Colors.orange.withAlpha(20), borderRadius: BorderRadius.circular(8)),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.security_update_warning_outlined, color: AppColors.danger, size: 20),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${AppStrings.bloqueoIntentos} ${_mmss(state.tiempoRestante)}',
                                          style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold, fontSize: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              const SizedBox(height: 16),

                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F9B58),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  elevation: 2,
                                ),
                                onPressed: (cargando || bloqueado) ? null : _submit,
                                icon: cargando
                                    ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                                )
                                    : const Icon(Icons.arrow_forward_rounded, size: 20),
                                label: const Text('INGRESAR AL SISTEMA', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
                              ),
                            ],
                          ),
                        ),
                      ),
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

class _TarjetaModerna extends StatelessWidget {
  final Widget child;
  const _TarjetaModerna({required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(8),
          bottomLeft: Radius.circular(8),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(40),
            blurRadius: 25,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// --- NUEVO WIDGET CON EFECTO DE RAYOS LINEALES EN LUGAR DE GIROS CIRCULARES ---
class LogoProEmpresaConRayos extends StatefulWidget {
  final bool isCargando;
  const LogoProEmpresaConRayos({super.key, required this.isCargando});

  @override
  State<LogoProEmpresaConRayos> createState() => _LogoProEmpresaConRayosState();
}

class _LogoProEmpresaConRayosState extends State<LogoProEmpresaConRayos> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _laserPosition;

  @override
  void initState() {
    super.initState();
    // Animación continua que simula un "escaneo" o rayón vertical ultra tecnológico
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    _laserPosition = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(25),
            // Tarjeta contenedora romboidal/cuadrática para romper los círculos viejos
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Colors.white.withAlpha(widget.isCargando ? 80 : 30),
              width: 1.5,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // El logotipo estático de fondo (Ya no gira)
              Image.asset(
                'assets/images/logo_proempresa.png',
                height: 80,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                const Icon(Icons.business, size: 80, color: Colors.white),
              ),
              // El "Rayón Láser" Eléctrico Horizontal que cruza de arriba a abajo
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: FractionallySizedBox(
                    heightFactor: 0.15, // Espesor del rayo lineal
                    alignment: Alignment(0, _laserPosition.value - 0.5),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.white.withAlpha(widget.isCargando ? 230 : 110),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}