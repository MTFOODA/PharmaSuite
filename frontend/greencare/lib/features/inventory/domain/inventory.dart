class InventoryLocation {
  const InventoryLocation({
    required this.id,
    required this.name,
    required this.locationType,
  });

  final String id;
  final String name;
  final String locationType;

  factory InventoryLocation.fromJson(Map<String, Object?> json) =>
      InventoryLocation(
        id: json['id']! as String,
        name: json['name']! as String,
        locationType: json['location_type']! as String,
      );
}

class InventoryItem {
  const InventoryItem({
    required this.productId,
    required this.nameEnglish,
    required this.productKind,
    required this.verificationStatus,
    required this.listingStatus,
    required this.sellingPrice,
    required this.locationId,
    required this.locationName,
    required this.locationType,
    required this.quantityOnHand,
    required this.quantityReserved,
    required this.availableQuantity,
    required this.minimumStock,
    this.nameArabic,
    this.categoryNameEnglish,
    this.categoryNameArabic,
    this.batchId,
    this.lotNumber,
    this.expiresOn,
    this.unitCost,
    this.storagePositionId,
    this.storagePositionCode,
    this.sku,
    this.demoScenario,
    this.balanceId,
  });

  final String productId;
  final String nameEnglish;
  final String? nameArabic;
  final String productKind;
  final String verificationStatus;
  final String listingStatus;
  final String? categoryNameEnglish;
  final String? categoryNameArabic;
  final String sellingPrice;
  final String? batchId;
  final String? lotNumber;
  final String? expiresOn;
  final String? unitCost;
  final String locationId;
  final String locationName;
  final String locationType;
  final String? storagePositionId;
  final String? storagePositionCode;
  final String? sku, demoScenario, balanceId;
  final int quantityOnHand;
  final int quantityReserved;
  final int availableQuantity;
  final int minimumStock;

  factory InventoryItem.fromJson(Map<String, Object?> json) => InventoryItem(
    productId: json['product_id']! as String,
    nameEnglish: json['name_en']! as String,
    nameArabic: json['name_ar'] as String?,
    productKind: json['product_kind']! as String,
    verificationStatus: json['verification_status']! as String,
    listingStatus: json['listing_status']! as String,
    categoryNameEnglish: json['category_name_en'] as String?,
    categoryNameArabic: json['category_name_ar'] as String?,
    sellingPrice: json['selling_price'].toString(),
    batchId: json['batch_id'] as String?,
    lotNumber: json['lot_number'] as String?,
    expiresOn: json['expires_on'] as String?,
    unitCost: json['unit_cost']?.toString(),
    locationId: json['location_id']! as String,
    locationName: json['location_name']! as String,
    locationType: json['location_type']! as String,
    storagePositionId: json['storage_position_id'] as String?,
    storagePositionCode: json['storage_position_code'] as String?,
    sku: json['sku'] as String?,
    demoScenario: json['demo_scenario'] as String?,
    balanceId: json['balance_id'] as String?,
    quantityOnHand: json['quantity_on_hand']! as int,
    quantityReserved: json['quantity_reserved']! as int,
    availableQuantity: json['available_quantity']! as int,
    minimumStock: json['minimum_stock']! as int,
  );
}
