import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../auth/presentation/login_viewmodel.dart';

/// Splash + pantalla de carga premium de Financiera ProEmpresa (Efecto Escáner/Revelación).
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _carga;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    // Controlador principal para la barra de carga y animaciones de entrada
    _carga = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..addStatusListener((s) {
      if (s == AnimationStatus.completed) _continuar();
    });

    // CORRECCIÓN: Usamos Curves.easeOutBack que sí existe en Flutter
    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _carga, curve: const Interval(0.0, 0.4, curve: Curves.easeOutBack)),
    );

    // Animación de opacidad para el texto
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _carga, curve: const Interval(0.2, 0.6, curve: Curves.easeIn)),
    );

    _carga.forward();
  }

  void _continuar() {
    if (!mounted) return;
    final autenticado =
        ref.read(loginViewModelProvider).status == AuthStatus.authenticated;
    context.go(autenticado ? '/cartera' : '/login');
  }

  @override
  void dispose() {
    _carga.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Fondo Corporativo con degradado premium
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0F9B58), Color(0xFF0A5C36)],
              ),
            ),
          ),

          // Elementos abstractos de diseño lineal cruzado de fondo
          Positioned(
            top: -50,
            right: -50,
            child: CircleAvatar(radius: 130, backgroundColor: Colors.white.withAlpha(12)),
          ),

          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // LOGO FIJO CON ESCALADO ELEGANTE
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(20),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(25),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        )
                      ],
                    ),
                    child: Image.asset(
                      'assets/images/logo_proempresa.png',
                      width: 110,
                      height: 110,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.business,
                          size: 70,
                          color: Colors.white,
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // Textos institucionales con Fade de entrada
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: const Column(
                    children: [
                      Text(
                        'Financiera ProEmpresa',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Gestión Comercial Móvil',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 48),

                // BARRA DE CARGA HORIZONTAL LINEAL
                AnimatedBuilder(
                  animation: _carga,
                  builder: (context, _) {
                    return ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 240),
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: _carga.value,
                              minHeight: 6,
                              backgroundColor: Colors.white.withAlpha(35),
                              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          ),
                          const SizedBox(height: 12),
                          // CORRECCIÓN: Color de texto a Colors.white puro y seguro
                          Text(
                            'Cargando sistema · ${(_carga.value * 100).toInt()}%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}