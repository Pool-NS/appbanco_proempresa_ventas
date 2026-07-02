import 'package:flutter/material.dart';

/// Paleta de marca personalizada — Financiera ProEmpresa.
/// Adaptada del logo verde corporativo y optimizada para un diseño limpio y moderno.
class AppColors {
  AppColors._();

  // 🎨 Marca principal (Verde Corporativo ProEmpresa - Ajustado para ser Premium)
  static const Color primary = Color(0xFF1E824C);      // Verde institucional vivo
  static const Color primaryDark = Color(0xFF145A32);  // Verde bosque profundo para elementos oscuros
  static const Color secondary = Color(0xFFF4D03F);    // Amarillo ProEmpresa para acentos y resaltados
  static const Color accent = Color(0xFF1ABC9C);       // Verde menta/turquesa sutil para dinamismo

  // Colores del logo y variaciones para mantener compatibilidad
  static const Color logoMagenta = Color(0xFF16A085);  // Cambiado a verde esmeralda
  static const Color logoRojo = Color(0xFF27AE60);     // Cambiado a verde hoja
  static const Color logoNaranja = Color(0xFFF39C12);  // Ámbar corporativo
  static const Color logoAmarillo = Color(0xFFFFD500); // Amarillo puro
  static const Color logoVerde = Color(0xFF2ECC71);    // Verde brillante
  static const Color logoRosa = Color(0xFFA9DFBF);     // Verde pastel suave

  /// 🌟 Degradado de marca renovado: Transición de verdes modernos a amarillo sutil.
  /// Se usa en splash, login y barras de menú, dando un look único frente al resto.
  static const List<Color> brandGradient = [
    Color(0xFF0E6251), // Verde azulado oscuro
    Color(0xFF1E824C), // Verde principal
    Color(0xFF28B463), // Verde claro
    Color(0xFFF4D03F), // Amarillo ProEmpresa
  ];

  // Superficies (Fondo sutilmente frío/limpio)
  static const Color background = Color(0xFFF4F6F6);
  static const Color surface = Colors.white;
  static const Color visitedTile = Color(0xFFE5E8E8);

  // Texto (Gris muy oscuro para máxima legibilidad sin ser negro plano)
  static const Color textPrimary = Color(0xFF2C3E50);
  static const Color textSecondary = Color(0xFF7F8C8D);
  static const Color onPrimary = Colors.white;

  // Estados / semáforo (Estilizados para encajar con la paleta)
  static const Color success = Color(0xFF27AE60);
  static const Color warning = Color(0xFFF39C12);
  static const Color danger = Color(0xFFC0392B);
  static const Color info = Color(0xFF2980B9);
  static const Color neutral = Color(0xFF95A5A6);

  // Tipos de gestión de cartera (RF-10) — Semánticos actualizados
  static const Color renovacion = Color(0xFF2980B9);     // Azul profesional
  static const Color ampliacion = Color(0xFF27AE60);     // Verde éxito
  static const Color nuevaSolicitud = Color(0xFFD35400); // Naranja ladrillo
  static const Color seguimiento = Color(0xFF7F8C8D);    // Gris neutro
  static const Color recuperacionMora = Color(0xFFC0392B); // Rojo alerta
  static const Color desertor = Color(0xFF8E44AD);       // Púrpura profundo

  // Prioridad
  static const Color prioridadAlta = recuperacionMora;
  static const Color prioridadMedia = warning;
  static const Color prioridadNormal = success;
}