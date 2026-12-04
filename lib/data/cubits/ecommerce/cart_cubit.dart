import 'package:eClassify/data/model/ecommerce/cart_model.dart';
import 'package:eClassify/settings.dart';
import 'package:eClassify/utils/api.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

abstract class CartState {}

class CartInitial extends CartState {}

class CartInProgress extends CartState {}

class CartSuccess extends CartState {
  final EcommerceCartModel cart;
  final String? noticeMessage;

  CartSuccess(this.cart, {this.noticeMessage});
}

class CartFailure extends CartState {
  final String errorMessage;
  CartFailure(this.errorMessage);
}

class CartCubit extends Cubit<CartState> {
  CartCubit() : super(CartInitial());

  bool _isApiSuccess(Map<String, dynamic> response) {
    if (response['success'] != null) {
      return response['success'] == true;
    }
    return response['error'] == false;
  }

  String _sanitizeGiftCardMessage(String message) {
    return message
        .replaceAll(RegExp(r'\bCoupons\b'), 'Gift Cards')
        .replaceAll(RegExp(r'\bcoupons\b'), 'gift cards')
        .replaceAll(RegExp(r'\bCoupon\b'), 'Gift Card')
        .replaceAll(RegExp(r'\bcoupon\b'), 'gift card');
  }

  String? _extractCouponNotice(Map<String, dynamic> response, {EcommerceCartModel? previousCart, EcommerceCartModel? newCart}) {
    final data = response['data'];
    final String? directNotice = response['coupon_notice']?.toString() ??
        (data is Map ? data['coupon_notice']?.toString() : null);
    if (directNotice != null && directNotice.trim().isNotEmpty && directNotice.trim().toLowerCase() != 'null') {
      return _sanitizeGiftCardMessage(directNotice.trim());
    }

    // If a gift card was active before and got auto-detached while items remain selected, surface notice
    if (previousCart?.coupon != null &&
        newCart != null &&
        newCart.coupon == null &&
        newCart.items.isNotEmpty &&
        newCart.selectedItemsCount > 0) {
      final msg = response['message']?.toString().trim();
      if (msg != null &&
          msg.isNotEmpty &&
          (msg.toLowerCase().contains('coupon') ||
              msg.toLowerCase().contains('gift card'))) {
        return _sanitizeGiftCardMessage(msg);
      }
      return "Gift Card '${previousCart!.coupon!.code}' was removed because the order no longer meets the minimum requirement or the gift card was already redeemed.";
    }
    return null;
  }

  void clearNotice() {
    if (state is CartSuccess) {
      final current = state as CartSuccess;
      if (current.noticeMessage != null) {
        emit(CartSuccess(current.cart));
      }
    }
  }

  Future<bool> fetchCart({bool isSilent = false, String? noticeMessage}) async {
    final EcommerceCartModel? previousCart =
        state is CartSuccess ? (state as CartSuccess).cart : null;
    try {
      if (!isSilent) {
        emit(CartInProgress());
      }

      final response = await Api.get(
        url: '${AppSettings.ecommerceHostUrl}/api/${Api.cartApi}',
        useBaseUrl: false,
      );

      if (_isApiSuccess(response) && response['data'] is Map) {
        final dataMap = Map<String, dynamic>.from(response['data']);
        final cart = EcommerceCartModel.fromJson(dataMap);
        final notice = noticeMessage ??
            _extractCouponNotice(
              response,
              previousCart: isSilent ? previousCart : null,
              newCart: isSilent ? cart : null,
            );
        emit(CartSuccess(cart, noticeMessage: notice));
        return true;
      } else {
        if (!isSilent) {
          emit(CartFailure(
              response['message']?.toString() ?? "Failed to fetch cart"));
        }
        return false;
      }
    } catch (e) {
      if (!isSilent) {
        emit(CartFailure(e.toString()));
      }
      return false;
    }
  }

  Future<void> addToCart(int productId, int productVariantId, int qty) async {
    try {
      emit(CartInProgress());
      final response = await Api.post(
        url: '${AppSettings.ecommerceHostUrl}/api/${Api.cartAddApi}',
        useBaseUrl: false,
        useJson: true,
        parameter: {
          'product_id': productId,
          'product_varient_id': productVariantId,
          'qty': qty,
        },
      );

      if (_isApiSuccess(response)) {
        await fetchCart();
      } else {
        emit(CartFailure(
            response['message']?.toString() ?? "Failed to add to cart"));
      }
    } catch (e) {
      emit(CartFailure(e.toString()));
    }
  }

  Future<bool> addScrapedProductToCart(Map<String, dynamic> productData,
      {int quantity = 1}) async {
    try {
      emit(CartInProgress());

      dynamic rawPrice = productData['price'];
      double parsedPrice = 0.0;
      if (rawPrice is num) {
        parsedPrice = rawPrice.toDouble();
      } else if (rawPrice != null) {
        String cleanStr =
            rawPrice.toString().replaceAll(RegExp(r'[^0-9.]'), '');
        parsedPrice = double.tryParse(cleanStr) ?? 0.0;
      }

      String title = (productData['title'] ?? '').toString().trim();
      if (title.isEmpty) title = 'Imported Product';

      String brand = (productData['brand'] ?? '').toString().trim();
      if (brand.isEmpty) brand = 'Amazon';

      String image = (productData['image'] ?? '').toString().trim();
      String url = (productData['url'] ?? '').toString().trim();
      String variants = (productData['variants'] ?? '').toString().trim();

      final response = await Api.post(
        url: '${AppSettings.ecommerceHostUrl}/api/${Api.cartAddApi}',
        useBaseUrl: false,
        useJson: true,
        parameter: {
          'title': title,
          'price': parsedPrice,
          'brand': brand,
          'image': image,
          'url': url,
          'variants': variants,
          'quantity': quantity,
        },
      );

      if (_isApiSuccess(response)) {
        await fetchCart();
        return true;
      } else {
        String msg =
            response['message']?.toString() ?? "Failed to add to cart";
        emit(CartFailure(msg));
        return false;
      }
    } catch (e) {
      emit(CartFailure(e.toString()));
      return false;
    }
  }

  Future<EcommerceCartItemBreakdownModel?> fetchCartItemDetails(
      int cartItemId) async {
    try {
      final response = await Api.get(
        url:
            '${AppSettings.ecommerceHostUrl}/api/${Api.cartItemsApi}/$cartItemId/details',
        useBaseUrl: false,
      );
      if (response['success'] == true && response['data'] is Map) {
        return EcommerceCartItemBreakdownModel.fromJson(
            Map<String, dynamic>.from(response['data']));
      }
    } catch (_) {}
    return null;
  }

  Future<void> updateSelection({required List<int> selectedIds}) async {
    EcommerceCartModel? previousCart;
    if (state is CartSuccess) {
      previousCart = (state as CartSuccess).cart;
      final updatedItems = previousCart.items.map((item) {
        final bool selected = selectedIds.contains(item.id);
        return item.copyWith(
          isSelected: selected,
          checkoutProduct: selected ? 'Y' : 'N',
        );
      }).toList();

      final double newGrandTotal = updatedItems
          .where((item) => item.isSelected)
          .fold(
              0.0,
              (sum, item) =>
                  sum +
                  (item.subtotal > 0 ? item.subtotal : (item.price * item.qty)));

      final int selectedCount =
          updatedItems.where((item) => item.isSelected).length;
      final bool isAllSelected =
          updatedItems.isNotEmpty && selectedCount == updatedItems.length;

      emit(CartSuccess(previousCart.copyWith(
        items: updatedItems,
        grandTotal: newGrandTotal,
        selectedItemsCount: selectedCount,
        isAllSelected: isAllSelected,
      )));
    }

    try {
      final response = await Api.post(
        url:
            '${AppSettings.ecommerceHostUrl}/api/${Api.cartUpdateSelectionApi}',
        useBaseUrl: false,
        useJson: true,
        parameter: {
          'selected_ids': selectedIds,
        },
      );

      if (response['success'] == true && response['data'] is Map) {
        final cart = EcommerceCartModel.fromJson(
            Map<String, dynamic>.from(response['data']));
        final notice = _extractCouponNotice(
          response,
          previousCart: previousCart,
          newCart: cart,
        );
        emit(CartSuccess(cart, noticeMessage: notice));
      } else {
        await fetchCart(isSilent: true);
      }
    } catch (_) {
      if (previousCart != null) {
        emit(CartSuccess(previousCart));
      } else {
        await fetchCart(isSilent: true);
      }
    }
  }

  Future<void> toggleSelectAll(bool selectAll) async {
    if (state is CartSuccess) {
      final currentCart = (state as CartSuccess).cart;
      final List<int> selectedIds =
          selectAll ? currentCart.items.map((e) => e.id).toList() : [];
      await updateSelection(selectedIds: selectedIds);
    }
  }

  Future<void> updateCartItem(int cartItemId, int qty,
      {bool? isSelected}) async {
    final EcommerceCartModel? previousCart =
        state is CartSuccess ? (state as CartSuccess).cart : null;

    if (previousCart != null) {
      final updatedItems = previousCart.items.map((item) {
        if (item.id == cartItemId) {
          final double newSubtotal = item.price * qty;
          return item.copyWith(
            qty: qty,
            subtotal: newSubtotal,
            itemSubtotal: newSubtotal,
            isSelected: isSelected ?? item.isSelected,
            checkoutProduct: (isSelected ?? item.isSelected) ? 'Y' : 'N',
          );
        }
        return item;
      }).toList();

      final double newGrandTotal = updatedItems
          .where((item) => item.isSelected)
          .fold(
              0.0,
              (sum, item) =>
                  sum +
                  (item.subtotal > 0 ? item.subtotal : (item.price * item.qty)));

      emit(CartSuccess(previousCart.copyWith(
        items: updatedItems,
        grandTotal: newGrandTotal,
      )));
    }

    bool success = false;
    String? notice;

    // 1. PUT /api/cart/items/{cart_item_id}
    try {
      final response = await Api.put(
        url:
            '${AppSettings.ecommerceHostUrl}/api/${Api.cartItemsApi}/$cartItemId',
        useBaseUrl: false,
        useJson: true,
        parameter: {
          'quantity': qty,
          if (isSelected != null) 'checkout_product': isSelected ? 'Y' : 'N',
          if (isSelected != null) 'is_selected': isSelected,
        },
      );
      if (_isApiSuccess(response)) {
        success = true;
        notice = _extractCouponNotice(response);
      }
    } catch (_) {}

    // 2. Fallback POST /api/cart/update/$cartItemId
    if (!success) {
      try {
        final response = await Api.post(
          url: '${AppSettings.ecommerceHostUrl}/api/cart/update/$cartItemId',
          useBaseUrl: false,
          useJson: true,
          parameter: {
            'cart_item_id': cartItemId,
            'quantity': qty,
            'qty': qty,
            if (isSelected != null) 'checkout_product': isSelected ? 'Y' : 'N',
            if (isSelected != null) 'is_selected': isSelected,
          },
        );
        if (_isApiSuccess(response)) {
          success = true;
          notice = _extractCouponNotice(response);
        }
      } catch (_) {}
    }

    final synced = await fetchCart(isSilent: true, noticeMessage: notice);
    if (!success && !synced && previousCart != null) {
      emit(CartSuccess(previousCart, noticeMessage: 'Failed to update cart item. Please try again.'));
    }
  }

  Future<void> removeCartItem(int cartItemId) async {
    await deleteCartItems([cartItemId]);
  }

  Future<void> deleteCartItems(List<int> cartItemIds) async {
    if (cartItemIds.isEmpty) return;

    final EcommerceCartModel? previousCart =
        state is CartSuccess ? (state as CartSuccess).cart : null;

    if (previousCart != null) {
      final updatedItems = previousCart.items
          .where((item) => !cartItemIds.contains(item.id))
          .toList();
      final double newGrandTotal = updatedItems
          .where((item) => item.isSelected)
          .fold(
              0.0,
              (sum, item) =>
                  sum +
                  (item.subtotal > 0 ? item.subtotal : (item.price * item.qty)));
      emit(CartSuccess(previousCart.copyWith(
        items: updatedItems,
        grandTotal: newGrandTotal,
        totalItemsCount: updatedItems.length,
        selectedItemsCount: updatedItems.where((e) => e.isSelected).length,
        isAllSelected:
            updatedItems.isNotEmpty && updatedItems.every((e) => e.isSelected),
      )));
    }

    bool success = false;
    String? notice;

    // 1. DELETE /api/cart/items with payload {"cart_item_ids": [...]}
    try {
      final response = await Api.delete(
        url: '${AppSettings.ecommerceHostUrl}/api/${Api.cartItemsApi}',
        useBaseUrl: false,
        useJson: true,
        parameter: {
          'cart_item_ids': cartItemIds,
        },
      );
      if (_isApiSuccess(response)) {
        success = true;
        notice = _extractCouponNotice(response);
      }
    } catch (_) {}

    // 2. Fallback single delete endpoint
    if (!success && cartItemIds.length == 1) {
      try {
        final response = await Api.delete(
          url:
              '${AppSettings.ecommerceHostUrl}/api/cart/remove/${cartItemIds.first}',
          useBaseUrl: false,
        );
        if (_isApiSuccess(response)) {
          success = true;
          notice = _extractCouponNotice(response);
        }
      } catch (_) {}
    }

    final synced = await fetchCart(isSilent: true, noticeMessage: notice);
    if (!success && !synced && previousCart != null) {
      emit(CartSuccess(previousCart, noticeMessage: 'Failed to remove cart items. Please try again.'));
    }
  }

  Future<List<EcommerceCouponCodeModel>> fetchAvailableCoupons({
    String? search,
    String? date,
    String? startDate,
    String? endDate,
  }) async {
    final Map<String, dynamic> queryParams = {};
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (date != null && date.trim().isNotEmpty) {
      queryParams['date'] = date.trim();
    }
    if (startDate != null && startDate.trim().isNotEmpty) {
      queryParams['start_date'] = startDate.trim();
    }
    if (endDate != null && endDate.trim().isNotEmpty) {
      queryParams['end_date'] = endDate.trim();
    }

    final response = await Api.get(
      url: '${AppSettings.ecommerceHostUrl}/api/${Api.getCouponCodesApi}',
      useBaseUrl: false,
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );

    final rawList = response['data'];
    if (rawList is List) {
      return rawList
          .map((e) =>
              EcommerceCouponCodeModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return [];
  }

  Future<({bool success, String message})> applyCoupon(String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) {
      return (success: false, message: 'Please enter a gift card code.');
    }

    try {
      final response = await Api.post(
        url: '${AppSettings.ecommerceHostUrl}/api/${Api.cartApplyCouponApi}',
        useBaseUrl: false,
        useJson: true,
        parameter: {'code': trimmed},
      );

      if (response['success'] == true && response['data'] is Map) {
        final cart = EcommerceCartModel.fromJson(
            Map<String, dynamic>.from(response['data']));
        emit(CartSuccess(cart));
        return (
          success: true,
          message: _sanitizeGiftCardMessage(
              response['message']?.toString() ??
                  "Gift Card '$trimmed' applied successfully!")
        );
      }

      return (
        success: false,
        message: _sanitizeGiftCardMessage(
            response['message']?.toString() ?? 'Failed to apply gift card.')
      );
    } catch (e) {
      return (success: false, message: _sanitizeGiftCardMessage(e.toString()));
    }
  }

  Future<({bool success, String message})> removeCoupon() async {
    try {
      final response = await Api.post(
        url: '${AppSettings.ecommerceHostUrl}/api/${Api.cartRemoveCouponApi}',
        useBaseUrl: false,
        useJson: true,
        parameter: <String, dynamic>{},
      );

      if (response['success'] == true && response['data'] is Map) {
        final cart = EcommerceCartModel.fromJson(
            Map<String, dynamic>.from(response['data']));
        emit(CartSuccess(cart));
        return (
          success: true,
          message: _sanitizeGiftCardMessage(
              response['message']?.toString() ??
                  'Gift Card removed successfully.')
        );
      }

      return (
        success: false,
        message: _sanitizeGiftCardMessage(
            response['message']?.toString() ?? 'Failed to remove gift card.')
      );
    } catch (e) {
      return (success: false, message: _sanitizeGiftCardMessage(e.toString()));
    }
  }
}
