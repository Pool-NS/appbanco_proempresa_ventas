/// Modelo de dominio para la gestión y control de la cartera en mora (M10)
/// de Financiera ProEmpresa.
class MoraItem {
  final String id;
  final String codCuentaCredito;
  final String clienteId;
  final String clienteNombre;
  final String documento;
  final String? telefono;
  final int diasMora;
  final double montoVencido;

  const MoraItem({
    required this.id,
    required this.codCuentaCredito,
    required this.clienteId,
    required this.clienteNombre,
    required this.documento,
    this.telefono,
    required this.diasMora,
    required this.montoVencido,
  });

  /// Constructor factory de tipado defensivo para serialización segura de JSON.
  factory MoraItem.fromJson(Map<String, dynamic> json) => MoraItem(
    id: json['id'] as String? ?? '',
    codCuentaCredito: json['cod_cuenta_credito'] as String? ?? '',
    clienteId: json['cliente_id'] as String? ?? '',
    clienteNombre: json['cliente_nombre'] as String? ?? '',
    documento: json['documento'] as String? ?? '',
    telefono: json['telefono'] as String?,
    diasMora: (json['dias_mora'] as num?)?.toInt() ?? 0,
    montoVencido: (json['monto_vencido'] as num?)?.toDouble() ?? 0.0,
  );

  /// Helper opcional útil para clonar instancias en estructuras mutables de UI.
  MoraItem copyWith({
    String? id,
    String? codCuentaCredito,
    String? clienteId,
    String? clienteNombre,
    String? documento,
    String? telefono,
    int? diasMora,
    double? montoVencido,
  }) =>
      MoraItem(
        id: id ?? this.id,
        codCuentaCredito: codCuentaCredito ?? this.codCuentaCredito,
        clienteId: clienteId ?? this.clienteId,
        clienteNombre: clienteNombre ?? this.clienteNombre,
        documento: documento ?? this.documento,
        telefono: telefono ?? this.telefono,
        diasMora: diasMora ?? this.diasMora,
        montoVencido: montoVencido ?? this.montoVencido,
      );
}