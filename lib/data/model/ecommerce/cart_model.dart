import 'package:eClassify/data/model/ecommerce/ecommerce_product_model.dart';
import 'package:eClassify/settings.dart';

double _parseDouble(dynamic value, [double fallback = 0.0]) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? fallback;
}

int _parseInt(dynamic value, [int fallback = 0]) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString()) ?? fallback;
}

bool _parseBool(dynamic value, {String? checkoutProduct, bool fallback = true}) {
  if (value != null) {
    if (value is bool) return value;
    if (value is num) return value == 1;
    final str = value.toString().toLowerCase().trim();
    return str == 'true' || str == '1' || str == 'y';
  }
  if (checkoutProduct != null) {
    return checkoutProduct.toUpperCase().trim() == 'Y';
  }
  return fallback;
}

class EcommerceCartItemBreakdownModel {
  final int cartItemId;
  final String title;
  final String platform;
  final String sourceUrl;
  final String placedOn;
  final String image;
  final int quantity;
  final String currency;
  final String? variants;
  final bool isSelected;
  final String? checkoutProduct;
  final double itemTotal;
  final double serviceCharges;
  final double deliveryCharges;
  final double shipmentChargeTillJaigaon;
  final double gst5Percent;
  final double totalPrice;

  EcommerceCartItemBreakdownModel({
    required this.cartItemId,
    required this.title,
    required this.platform,
    required this.sourceUrl,
    required this.placedOn,
    required this.image,
    required this.quantity,
    required this.currency,
    this.variants,
    this.isSelected = true,
    this.checkoutProduct,
    required this.itemTotal,
    required this.serviceCharges,
    required this.deliveryCharges,
    required this.shipmentChargeTillJaigaon,
    required this.gst5Percent,
    required this.totalPrice,
  });

  factory EcommerceCartItemBreakdownModel.fromJson(Map<String, dynamic> json) {
    final payment = json['payment_detail'] is Map
        ? Map<String, dynamic>.from(json['payment_detail'])
        : <String, dynamic>{};
    final checkoutProd = json['checkout_product']?.toString();
    return EcommerceCartItemBreakdownModel(
      cartItemId: _parseInt(json['cart_item_id']),
      title: json['title']?.toString() ?? '',
      platform: json['platform']?.toString() ?? '',
      sourceUrl: json['source_url']?.toString() ?? '',
      placedOn: json['placed_on']?.toString() ?? '',
      image: json['image']?.toString() ?? '',
      quantity: _parseInt(json['quantity'], 1),
      currency: json['currency']?.toString() ?? 'Nu. ',
      variants: json['variants']?.toString() ?? json['variant_details']?.toString(),
      isSelected: _parseBool(json['is_selected'], checkoutProduct: checkoutProd),
      checkoutProduct: checkoutProd,
      itemTotal: _parseDouble(payment['item_total']),
      serviceCharges: _parseDouble(payment['service_charges']),
      deliveryCharges: _parseDouble(payment['delivery_charges']),
      shipmentChargeTillJaigaon: _parseDouble(payment['shipment_charge_till_jaigaon']),
      gst5Percent: _parseDouble(payment['gst_5_percent']),
      totalPrice: _parseDouble(payment['total_price']),
    );
  }
}

class EcommerceCartSummaryModel {
  final int selectedItemsCount;
  final double itemsSubtotal;
  final double totalServiceCharge;
  final double totalDeliveryCharge;
  final double totalShipmentCharge;
  final double totalGstAmount;
  final double totalCharges;
  final double totalBeforeDiscount;
  final String? couponCode;
  final double couponDiscount;
  final double grandTotal;

  const EcommerceCartSummaryModel({
    this.selectedItemsCount = 0,
    this.itemsSubtotal = 0.0,
    this.totalServiceCharge = 0.0,
    this.totalDeliveryCharge = 0.0,
    this.totalShipmentCharge = 0.0,
    this.totalGstAmount = 0.0,
    this.totalCharges = 0.0,
    this.totalBeforeDiscount = 0.0,
    this.couponCode,
    this.couponDiscount = 0.0,
    this.grandTotal = 0.0,
  });

  bool get hasCoupon => couponCode != null && couponCode!.trim().isNotEmpty;

  factory EcommerceCartSummaryModel.fromJson(Map<String, dynamic> json) {
    final double itemsSub = _parseDouble(json['items_subtotal']);
    final double service = _parseDouble(json['total_service_charge']);
    final double delivery = _parseDouble(json['total_delivery_charge']);
    final double shipment = _parseDouble(json['total_shipment_charge']);
    final double gst = _parseDouble(json['total_gst_amount']);
    final double charges = json['total_charges'] != null
        ? _parseDouble(json['total_charges'])
        : (service + delivery + shipment + gst);
    final double grand = _parseDouble(json['grand_total']);
    final double discount = _parseDouble(json['coupon_discount']);
    final double beforeDiscount = json['total_before_discount'] != null
        ? _parseDouble(json['total_before_discount'])
        : (itemsSub > 0 || charges > 0
            ? (itemsSub + charges)
            : (grand + discount));

    return EcommerceCartSummaryModel(
      selectedItemsCount: _parseInt(json['selected_items_count']),
      itemsSubtotal: itemsSub,
      totalServiceCharge: service,
      totalDeliveryCharge: delivery,
      totalShipmentCharge: shipment,
      totalGstAmount: gst,
      totalCharges: charges,
      totalBeforeDiscount: beforeDiscount,
      couponCode: json['coupon_code']?.toString(),
      couponDiscount: discount,
      grandTotal: grand,
    );
  }
}

class EcommerceAppliedCouponModel {
  final int id;
  final String name;
  final String code;
  final String? bannerImage;
  final double discountAmount;
  final double minimumOrderValue;
  final double itemsSubtotal;
  final double grandTotalBeforeDiscount;
  final double appliedDiscount;
  final bool minOrderMet;

  const EcommerceAppliedCouponModel({
    required this.id,
    required this.name,
    required this.code,
    this.bannerImage,
    this.discountAmount = 0.0,
    this.minimumOrderValue = 0.0,
    this.itemsSubtotal = 0.0,
    this.grandTotalBeforeDiscount = 0.0,
    this.appliedDiscount = 0.0,
    this.minOrderMet = true,
  });

  String? get fullBannerUrl {
    if (bannerImage == null || bannerImage!.trim().isEmpty) return null;
    if (bannerImage!.startsWith('http')) return bannerImage;
    final path = bannerImage!.startsWith('/') ? bannerImage! : '/$bannerImage';
    return '${AppSettings.ecommerceHostUrl}$path';
  }

  factory EcommerceAppliedCouponModel.fromJson(Map<String, dynamic> json) {
    return EcommerceAppliedCouponModel(
      id: _parseInt(json['id']),
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      bannerImage: json['banner_image']?.toString(),
      discountAmount: _parseDouble(json['discount_amount']),
      minimumOrderValue: _parseDouble(json['minimum_order_value']),
      itemsSubtotal: _parseDouble(json['items_subtotal']),
      grandTotalBeforeDiscount: _parseDouble(json['grand_total_before_discount']),
      appliedDiscount: json['applied_discount'] != null
          ? _parseDouble(json['applied_discount'])
          : _parseDouble(json['discount_amount']),
      minOrderMet: _parseBool(json['min_order_met'], fallback: true),
    );
  }
}

class EcommerceCouponCodeModel {
  final int id;
  final String name;
  final String code;
  final String? bannerImage;
  final double discountAmount;
  final double minimumOrderValue;
  final String? minOrderCondition;
  final String? startDate;
  final String? endDate;
  final String? description;
  final String? status;

  const EcommerceCouponCodeModel({
    required this.id,
    required this.name,
    required this.code,
    this.bannerImage,
    this.discountAmount = 0.0,
    this.minimumOrderValue = 0.0,
    this.minOrderCondition,
    this.startDate,
    this.endDate,
    this.description,
    this.status,
  });

  String? get fullBannerUrl {
    if (bannerImage == null || bannerImage!.trim().isEmpty) return null;
    if (bannerImage!.startsWith('http')) return bannerImage;
    final path = bannerImage!.startsWith('/') ? bannerImage! : '/$bannerImage';
    return '${AppSettings.ecommerceHostUrl}$path';
  }

  factory EcommerceCouponCodeModel.fromJson(Map<String, dynamic> json) {
    return EcommerceCouponCodeModel(
      id: _parseInt(json['id']),
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      bannerImage: json['banner_image']?.toString(),
      discountAmount: _parseDouble(json['discount_amount']),
      minimumOrderValue: _parseDouble(json['minimum_order_value']),
      minOrderCondition: json['min_order_condition']?.toString(),
      startDate: json['start_date']?.toString(),
      endDate: json['end_date']?.toString(),
      description: json['description']?.toString(),
      status: json['status']?.toString(),
    );
  }
}

class EcommerceCartItemModel {
  final int id;
  final int productId;
  final int productVariantId;
  final double price;
  final int qty;
  final double subtotal;
  final double itemSubtotal;
  final double serviceCharge;
  final double deliveryCharge;
  final double shipmentCharge;
  final double gstAmount;
  final bool isSelected;
  final String? checkoutProduct;
  final EcommerceProductModel? product;
  final EcommerceVariantModel? variant;
  final String? variants;
  final String? platform;
  final String? url;
  final String? importedDate;

  EcommerceCartItemModel({
    required this.id,
    required this.productId,
    required this.productVariantId,
    required this.price,
    required this.qty,
    required this.subtotal,
    this.itemSubtotal = 0.0,
    this.serviceCharge = 0.0,
    this.deliveryCharge = 0.0,
    this.shipmentCharge = 0.0,
    this.gstAmount = 0.0,
    this.isSelected = true,
    this.checkoutProduct,
    this.product,
    this.variant,
    this.variants,
    this.platform,
    this.url,
    this.importedDate,
  });

  String get displayVariants {
    final String? v = variants ?? variant?.variantName;
    if (v != null && v.trim().isNotEmpty && v.trim().toLowerCase() != 'null') {
      return v.trim();
    }
    return '';
  }

  double get effectiveItemTotal => subtotal > 0 ? subtotal : (price * qty);

  EcommerceCartItemModel copyWith({
    int? id,
    int? productId,
    int? productVariantId,
    double? price,
    int? qty,
    double? subtotal,
    double? itemSubtotal,
    double? serviceCharge,
    double? deliveryCharge,
    double? shipmentCharge,
    double? gstAmount,
    bool? isSelected,
    String? checkoutProduct,
    EcommerceProductModel? product,
    EcommerceVariantModel? variant,
    String? variants,
    String? platform,
    String? url,
    String? importedDate,
  }) {
    return EcommerceCartItemModel(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      productVariantId: productVariantId ?? this.productVariantId,
      price: price ?? this.price,
      qty: qty ?? this.qty,
      subtotal: subtotal ?? this.subtotal,
      itemSubtotal: itemSubtotal ?? this.itemSubtotal,
      serviceCharge: serviceCharge ?? this.serviceCharge,
      deliveryCharge: deliveryCharge ?? this.deliveryCharge,
      shipmentCharge: shipmentCharge ?? this.shipmentCharge,
      gstAmount: gstAmount ?? this.gstAmount,
      isSelected: isSelected ?? this.isSelected,
      checkoutProduct: checkoutProduct ?? this.checkoutProduct,
      product: product ?? this.product,
      variant: variant ?? this.variant,
      variants: variants ?? this.variants,
      platform: platform ?? this.platform,
      url: url ?? this.url,
      importedDate: importedDate ?? this.importedDate,
    );
  }

  factory EcommerceCartItemModel.fromJson(Map<String, dynamic> json) {
    final checkoutProd = json['checkout_product']?.toString();
    final bool selected = _parseBool(json['is_selected'], checkoutProduct: checkoutProd);
    final double unitPrice = _parseDouble(json['unit_price'] ?? json['price']);
    final int quantity = _parseInt(json['quantity'] ?? json['qty'], 1);
    final double totalCalc = _parseDouble(json['total_calculated_price'] ?? json['subtotal']);
    final double rawItemSubtotal = json['item_subtotal'] != null
        ? _parseDouble(json['item_subtotal'])
        : (unitPrice * quantity);

    return EcommerceCartItemModel(
      id: _parseInt(json['cart_item_id'] ?? json['id']),
      productId: _parseInt(json['product_id']),
      productVariantId: _parseInt(json['product_varient_id'] ?? json['product_variant_id']),
      price: unitPrice,
      qty: quantity,
      subtotal: totalCalc,
      itemSubtotal: rawItemSubtotal,
      serviceCharge: _parseDouble(json['service_charge']),
      deliveryCharge: _parseDouble(json['delivery_charge']),
      shipmentCharge: _parseDouble(json['shipment_charge']),
      gstAmount: _parseDouble(json['gst_amount']),
      isSelected: selected,
      checkoutProduct: checkoutProd,
      product: json['product'] != null && json['product'] is Map
          ? EcommerceProductModel.fromJson(Map<String, dynamic>.from(json['product']))
          : (json['title'] != null || json['name'] != null
              ? EcommerceProductModel(
                  id: _parseInt(json['product_id']),
                  name: json['title']?.toString() ?? json['name']?.toString() ?? 'Unknown Product',
                  description: json['brand']?.toString() ?? json['platform']?.toString(),
                  ecommerceCategoryId: 0,
                  ecommerceSubcategoryId: 0,
                  platformId: 0,
                  images: [],
                  imageUrl: json['image']?.toString() ?? json['image_url']?.toString() ?? '',
                  variants: [],
                )
              : null),
      variant: json['variant'] != null && json['variant'] is Map
          ? EcommerceVariantModel.fromJson(Map<String, dynamic>.from(json['variant']))
          : (json['variants'] != null
              ? EcommerceVariantModel(
                  id: _parseInt(json['product_varient_id'] ?? json['product_variant_id']),
                  productId: _parseInt(json['product_id']),
                  price: unitPrice,
                  variantName: json['variants'].toString(),
                )
              : null),
      variants: json['variants']?.toString() ?? json['variant_details']?.toString(),
      platform: json['platform']?.toString() ?? json['brand']?.toString(),
      url: json['url']?.toString() ?? json['source_url']?.toString(),
      importedDate: json['imported_date']?.toString(),
    );
  }
}

class EcommerceCartModel {
  final List<EcommerceCartItemModel> items;
  final double grandTotal;
  final String currency;
  final int totalItemsCount;
  final bool isAllSelected;
  final int selectedItemsCount;
  final EcommerceCartSummaryModel? summary;
  final EcommerceAppliedCouponModel? coupon;
  final String? couponNotice;

  EcommerceCartModel({
    required this.items,
    required this.grandTotal,
    this.currency = 'Nu. ',
    this.totalItemsCount = 0,
    this.isAllSelected = false,
    this.selectedItemsCount = 0,
    this.summary,
    this.coupon,
    this.couponNotice,
  });

  String get displayCurrency {
    final trimmed = currency.trim();
    if (trimmed.isEmpty) return 'Nu. ';
    return '$trimmed ';
  }

  List<int> get selectedIds =>
      items.where((e) => e.isSelected).map((e) => e.id).toList();

  bool get hasSelectedItems => items.any((e) => e.isSelected);

  double get selectedItemsSubtotal {
    if (summary != null && summary!.itemsSubtotal > 0) {
      return summary!.itemsSubtotal;
    }
    return items
        .where((e) => e.isSelected)
        .fold(0.0, (sum, e) => sum + (e.itemSubtotal > 0 ? e.itemSubtotal : e.price * e.qty));
  }

  EcommerceCartModel copyWith({
    List<EcommerceCartItemModel>? items,
    double? grandTotal,
    String? currency,
    int? totalItemsCount,
    bool? isAllSelected,
    int? selectedItemsCount,
    EcommerceCartSummaryModel? summary,
    bool clearSummary = false,
    EcommerceAppliedCouponModel? coupon,
    bool clearCoupon = false,
    String? couponNotice,
  }) {
    return EcommerceCartModel(
      items: items ?? this.items,
      grandTotal: grandTotal ?? this.grandTotal,
      currency: currency ?? this.currency,
      totalItemsCount: totalItemsCount ?? this.totalItemsCount,
      isAllSelected: isAllSelected ?? this.isAllSelected,
      selectedItemsCount: selectedItemsCount ?? this.selectedItemsCount,
      summary: clearSummary ? null : (summary ?? this.summary),
      coupon: clearCoupon ? null : (coupon ?? this.coupon),
      couponNotice: couponNotice,
    );
  }

  factory EcommerceCartModel.fromJson(
    Map<String, dynamic> json, {
    String? couponNotice,
  }) {
    final parsedItems = (json['items'] as List?)
            ?.map((e) => EcommerceCartItemModel.fromJson(Map<String, dynamic>.from(e)))
            .toList() ??
        [];

    final summaryObj = json['summary'] is Map
        ? EcommerceCartSummaryModel.fromJson(Map<String, dynamic>.from(json['summary']))
        : null;

    final couponObj = json['coupon'] is Map
        ? EcommerceAppliedCouponModel.fromJson(Map<String, dynamic>.from(json['coupon']))
        : null;

    final int selectedCount = summaryObj?.selectedItemsCount ??
        parsedItems.where((e) => e.isSelected).length;

    final bool allSelected = json['is_all_selected'] is bool
        ? json['is_all_selected']
        : (parsedItems.isNotEmpty && parsedItems.every((e) => e.isSelected));

    return EcommerceCartModel(
      items: parsedItems,
      grandTotal: _parseDouble(
        json['cart_grand_total'] ?? summaryObj?.grandTotal ?? json['grand_total'],
      ),
      currency: json['currency']?.toString() ?? 'Nu. ',
      totalItemsCount: _parseInt(json['total_items_count'], parsedItems.length),
      isAllSelected: allSelected,
      selectedItemsCount: selectedCount,
      summary: summaryObj,
      coupon: couponObj,
      couponNotice: couponNotice ?? json['coupon_notice']?.toString(),
    );
  }
}
