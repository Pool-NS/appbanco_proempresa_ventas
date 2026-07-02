/// Textos y etiquetas centralizados.
///
/// Mantener los literales aquí facilita el branding por entidad y futuras
/// traducciones. Agrupados por módulo.
class AppStrings {
  AppStrings._();

  // 🏛️ App / Marca Personalizada (Financiera ProEmpresa)
  static const String appName = 'ProEmpresa Móvil — Gestión de Ventas';
  static const String entidad = 'Financiera ProEmpresa';

  // 🔑 Auth (M0)
  static const String loginTitle = 'Portal de Ventas';
  static const String codigoEmpleado = 'Código de Asesor / Usuario';
  static const String password = 'Clave de Acceso';
  static const String ingresar = 'Iniciar Sesión';
  static const String problemasIngresar = '¿Necesitas ayuda con tu cuenta?';
  static const String cerrarSesion = 'Salir del Sistema';
  static const String bloqueoIntentos =
      'Acceso restringido temporalmente. Reintenta en';

  // 👥 Cartera de Clientes (M1)
  static const String carteraTitle = 'Mi Cartera Comercial';
  static const String actualizar = 'Sincronizar';
  static const String sinClientes = 'No registras clientes asignados para hoy.';
  static const String buscarCliente = 'Buscar cliente (Nombre, DNI o RUC)';
  static const String ultimaActualizacion = 'Último balance';

  // 📶 Estado de Conexión (Offline)
  static const String modoOffline = 'Operando en Modo Offline — Datos locales';
  static const String sinSincronizar = 'gestiones pendientes por subir';

  // 🛠️ Genéricos y Mensajes
  static const String reintentar = 'Reintentar';
  static const String cancelar = 'Volver';
  static const String aceptar = 'Confirmar';
  static const String errorGenerico = 'Conexión interrumpida. Verifica tu red o vuelve a intentar.';
}