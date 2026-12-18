class Supplier {
  const Supplier({
    required this.id,
    required this.companyName,
    required this.isActive,
    this.contactName,
    this.phone,
    this.email,
  });

  final String id;
  final String companyName;
  final bool isActive;
  final String? contactName;
  final String? phone;
  final String? email;

  factory Supplier.fromJson(Map<String, Object?> json) => Supplier(
    id: json['id']! as String,
    companyName: json['company_name']! as String,
    isActive: json['is_active']! as bool,
    contactName: json['contact_name'] as String?,
    phone: json['phone'] as String?,
    email: json['email'] as String?,
  );

  Map<String, Object?> toJson() => {
    'company_name': companyName,
    'contact_name': contactName,
    'phone': phone,
    'email': email,
  };
}

class PurchaseSummary {
  const PurchaseSummary({
    required this.invoiceNumber,
    required this.purchaseDate,
    required this.subtotal,
  });

  final String invoiceNumber;
  final String purchaseDate;
  final String subtotal;

  factory PurchaseSummary.fromJson(Map<String, Object?> json) =>
      PurchaseSummary(
        invoiceNumber: json['supplier_invoice_number']! as String,
        purchaseDate: json['purchase_date']! as String,
        subtotal: json['subtotal'].toString(),
      );
}

class StockLocation {
  const StockLocation({required this.id, required this.name});

  final String id;
  final String name;

  factory StockLocation.fromJson(Map<String, Object?> json) =>
      StockLocation(id: json['id']! as String, name: json['name']! as String);
}
