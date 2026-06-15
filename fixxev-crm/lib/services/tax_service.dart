class TaxCalculation {
  final double cgstAmount;
  final double sgstAmount;
  final double igstAmount;
  final double totalTax;
  final double subtotal;
  final double grandTotal;
  final double taxRate;
  final String taxType;

  TaxCalculation({
    required this.cgstAmount,
    required this.sgstAmount,
    required this.igstAmount,
    required this.totalTax,
    required this.subtotal,
    required this.grandTotal,
    required this.taxRate,
    required this.taxType,
  });

  factory TaxCalculation.calculate({
    required double price,
    required int quantity,
    required double taxRate,
    required String taxType,
    bool isInclusive = false,
  }) {
    double subtotal;
    double totalTax;

    if (isInclusive) {
      final double totalValue = price * quantity;
      subtotal = totalValue / (1 + (taxRate / 100));
      totalTax = totalValue - subtotal;
    } else {
      subtotal = price * quantity;
      totalTax = (subtotal * taxRate) / 100;
    }
    
    double cgst = 0;
    double sgst = 0;
    double igst = 0;

    if (taxType.toUpperCase() == 'IGST') {
      igst = totalTax;
    } else {
      // Default to GST (CGST + SGST)
      cgst = totalTax / 2;
      sgst = totalTax / 2;
    }

    return TaxCalculation(
      cgstAmount: _round(cgst),
      sgstAmount: _round(sgst),
      igstAmount: _round(igst),
      totalTax: _round(totalTax),
      subtotal: _round(subtotal),
      grandTotal: _round(subtotal + totalTax),
      taxRate: taxRate,
      taxType: taxType.toUpperCase(),
    );
  }

  static double _round(double val) {
    return double.parse(val.toStringAsFixed(2));
  }
  
  Map<String, dynamic> toMap() {
    return {
      'cgstAmount': cgstAmount,
      'sgstAmount': sgstAmount,
      'igstAmount': igstAmount,
      'totalTax': totalTax,
      'subtotal': subtotal,
      'grandTotal': grandTotal,
      'taxRate': taxRate,
      'taxType': taxType,
    };
  }

  String get taxBreakdown {
    if (taxType == 'IGST') {
      return 'IGST (${taxRate.toStringAsFixed(0)}%): Rs ${igstAmount.toStringAsFixed(2)}';
    } else {
      return 'CGST (${(taxRate / 2).toStringAsFixed(1)}%): Rs ${cgstAmount.toStringAsFixed(2)}\n'
             'SGST (${(taxRate / 2).toStringAsFixed(1)}%): Rs ${sgstAmount.toStringAsFixed(2)}';
    }
  }
}
