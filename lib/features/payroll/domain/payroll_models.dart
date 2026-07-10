/// Estados posibles de una transacción de pago de nómina.
enum PayrollStatus {
  /// Pago recibido y completado.
  paid,

  /// Pago pendiente por procesar/recibir.
  pending,

  /// Pago cuyo plazo de vencimiento ha expirado.
  overdue,
}

/// Modelo que representa una transacción de pago de nómina.
class PayrollTransaction {
  const PayrollTransaction({
    required this.id,
    required this.contractId,
    required this.contractName,
    required this.reference,
    required this.amount,
    required this.dueDate,
    this.paymentDate,
    required this.status,
  });

  /// Identificador único del pago.
  final String id;

  /// Identificador del contrato asociado.
  final String contractId;

  /// Nombre del contrato/proyecto.
  final String contractName;

  /// Código de referencia de la transacción/factura.
  final String reference;

  /// Monto del pago.
  final double amount;

  /// Fecha máxima para realizar el pago.
  final DateTime dueDate;

  /// Fecha en la que efectivamente se realizó el pago (nulo si no está pagado).
  final DateTime? paymentDate;

  /// Estado actual del pago.
  final PayrollStatus status;

  /// Crea una copia de esta transacción permitiendo sobreescribir campos.
  PayrollTransaction copyWith({
    String? id,
    String? contractId,
    String? contractName,
    String? reference,
    double? amount,
    DateTime? dueDate,
    DateTime? paymentDate,
    PayrollStatus? status,
  }) {
    return PayrollTransaction(
      id: id ?? this.id,
      contractId: contractId ?? this.contractId,
      contractName: contractName ?? this.contractName,
      reference: reference ?? this.reference,
      amount: amount ?? this.amount,
      dueDate: dueDate ?? this.dueDate,
      paymentDate: paymentDate ?? this.paymentDate,
      status: status ?? this.status,
    );
  }
}

/// Resumen financiero del vendor para la sección de nómina.
class PayrollSummary {
  const PayrollSummary({
    required this.totalPaid,
    required this.pendingAmount,
    this.nextPaymentDate,
    this.nextPaymentAmount = 0.0,
  });

  /// Total acumulado ya cobrado / pagado.
  final double totalPaid;

  /// Monto total que está pendiente.
  final double pendingAmount;

  /// Fecha del próximo pago programado.
  final DateTime? nextPaymentDate;

  /// Monto estimado del próximo pago programado.
  final double nextPaymentAmount;
}
