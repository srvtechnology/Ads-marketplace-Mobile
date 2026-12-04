import 'package:eClassify/data/cubits/ecommerce/cart_cubit.dart';
import 'package:eClassify/data/model/ecommerce/cart_model.dart';
import 'package:eClassify/ui/theme/theme.dart';
import 'package:eClassify/utils/extensions/extensions.dart';
import 'package:eClassify/utils/helper_utils.dart';
import 'package:eClassify/utils/ui_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Displays the itemized cart summary breakdown (Items Subtotal, Coupon Discount,
/// Service/Delivery/Shipment Charges, GST, and optional Grand Total).
class CartPriceSummaryRows extends StatelessWidget {
  final EcommerceCartSummaryModel summary;
  final String currency;
  final bool showGrandTotal;

  const CartPriceSummaryRows({
    super.key,
    required this.summary,
    required this.currency,
    this.showGrandTotal = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildRow(
          context,
          'Items Subtotal (${summary.selectedItemsCount} ${summary.selectedItemsCount == 1 ? "item" : "items"})',
          '$currency${summary.itemsSubtotal.toStringAsFixed(2)}',
        ),
        _buildRow(
          context,
          'Service Charge',
          '$currency${summary.totalServiceCharge.toStringAsFixed(2)}',
        ),
        _buildRow(
          context,
          'Delivery Charge',
          '$currency${summary.totalDeliveryCharge.toStringAsFixed(2)}',
        ),
        _buildRow(
          context,
          'Shipment Charge',
          '$currency${summary.totalShipmentCharge.toStringAsFixed(2)}',
        ),
        _buildRow(
          context,
          'GST',
          '$currency${summary.totalGstAmount.toStringAsFixed(2)}',
        ),
        if (summary.couponDiscount > 0) ...[
          _buildRow(
            context,
            'Grand Total',
            '$currency${summary.totalBeforeDiscount.toStringAsFixed(2)}',
          ),
          _buildRow(
            context,
            'Gift Card Discount${summary.couponCode != null ? " (${summary.couponCode})" : ""}',
            '-$currency${summary.couponDiscount.toStringAsFixed(2)}',
            valueColor: Colors.green.shade700,
          ),
        ],
        if (showGrandTotal) ...[
          const Divider(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                summary.couponDiscount > 0 ? 'Payable Total' : 'Grand Total',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: context.color.textDefaultColor,
                ),
              ),
              Text(
                '$currency${summary.grandTotal.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: context.color.territoryColor,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildRow(
    BuildContext context,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                color: context.color.textLightColor,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: valueColor ?? context.color.textDefaultColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive coupon card allowing users to enter a coupon code, browse active
/// coupons, or remove an already applied coupon.
class CartCouponSection extends StatefulWidget {
  final EcommerceCartModel cart;

  const CartCouponSection({super.key, required this.cart});

  @override
  State<CartCouponSection> createState() => _CartCouponSectionState();
}

class _CartCouponSectionState extends State<CartCouponSection> {
  final TextEditingController _codeController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _handleApplyCode(String code) async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);
    final result = await context.read<CartCubit>().applyCoupon(code);
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result.success) {
      _codeController.clear();
      HelperUtils.showSnackBarMessage(context, result.message,
          type: MessageType.success);
    } else {
      HelperUtils.showSnackBarMessage(context, result.message,
          type: MessageType.error);
    }
  }

  Future<void> _handleRemoveCoupon() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    final result = await context.read<CartCubit>().removeCoupon();
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    HelperUtils.showSnackBarMessage(
      context,
      result.message,
      type: result.success ? MessageType.success : MessageType.error,
    );
  }

  void _openCouponPicker() {
    showCouponPickerBottomSheet(
      context,
      itemsSubtotal: widget.cart.selectedItemsSubtotal,
      currency: widget.cart.displayCurrency,
    );
  }

  @override
  Widget build(BuildContext context) {
    final applied = widget.cart.coupon;
    final String? summaryCode = widget.cart.summary?.couponCode;
    final double discountAmount =
        applied?.appliedDiscount ?? widget.cart.summary?.couponDiscount ?? 0.0;
    final String currency = widget.cart.displayCurrency;

    if (applied != null || (summaryCode != null && summaryCode.isNotEmpty)) {
      final code = applied?.code ?? summaryCode ?? '';
      final name = applied?.name ?? 'Gift Card Applied';
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.green.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.green.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            if (applied?.fullBannerUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: UiUtils.imageType(
                    applied!.fullBannerUrl!,
                    fit: BoxFit.cover,
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.local_offer_rounded,
                    color: Colors.green.shade700, size: 20),
              ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          code,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade800,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Saved $currency${discountAmount.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.green.shade700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: context.color.textLightColor,
                    ),
                  ),
                  if (applied != null && !applied.minOrderMet) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Min order ${currency}${applied.minimumOrderValue.toStringAsFixed(2)} not met',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.orange.shade800,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            TextButton(
              onPressed: _isSubmitting ? null : _handleRemoveCoupon,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      'Remove',
                      style: TextStyle(
                        color: context.color.error,
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                      ),
                    ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.color.secondaryColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: context.color.borderColor.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.confirmation_number_outlined,
                      size: 18, color: context.color.territoryColor),
                  const SizedBox(width: 6),
                  Text(
                    'Have a Gift Card?',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: context.color.textDefaultColor,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: _openCouponPicker,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    'View Gift Cards',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: context.color.territoryColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _codeController,
                  textCapitalization: TextCapitalization.characters,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: context.color.textDefaultColor,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter gift card code',
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: context.color.textLightColor,
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    filled: true,
                    fillColor: context.color.backgroundColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                          color: context.color.borderColor
                              .withValues(alpha: 0.6)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                          color: context.color.borderColor
                              .withValues(alpha: 0.6)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          BorderSide(color: context.color.territoryColor),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.color.territoryColor,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                onPressed: _isSubmitting
                    ? null
                    : () => _handleApplyCode(_codeController.text),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Apply',
                        style: TextStyle(
                          color: context.color.buttonColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Opens a bottom sheet listing active coupons fetched from `/api/get-coupon-codes`.
Future<void> showCouponPickerBottomSheet(
  BuildContext context, {
  required double itemsSubtotal,
  required String currency,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => _CouponPickerBottomSheet(
      parentContext: context,
      itemsSubtotal: itemsSubtotal,
      currency: currency,
    ),
  );
}

class _CouponPickerBottomSheet extends StatefulWidget {
  final BuildContext parentContext;
  final double itemsSubtotal;
  final String currency;

  const _CouponPickerBottomSheet({
    required this.parentContext,
    required this.itemsSubtotal,
    required this.currency,
  });

  @override
  State<_CouponPickerBottomSheet> createState() =>
      _CouponPickerBottomSheetState();
}

class _CouponPickerBottomSheetState extends State<_CouponPickerBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;
  String? _error;
  String? _applyError;
  List<EcommerceCouponCodeModel> _coupons = [];
  String? _applyingCode;

  @override
  void initState() {
    super.initState();
    _loadCoupons();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCoupons({String? search}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final list = await widget.parentContext
          .read<CartCubit>()
          .fetchAvailableCoupons(search: search);
      if (mounted) {
        setState(() {
          _coupons = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _applyCoupon(EcommerceCouponCodeModel coupon) async {
    if (_applyingCode != null) return;
    setState(() {
      _applyingCode = coupon.code;
      _applyError = null;
    });
    final result =
        await widget.parentContext.read<CartCubit>().applyCoupon(coupon.code);
    if (!mounted) return;
    setState(() => _applyingCode = null);

    if (result.success) {
      Navigator.of(context).pop();
      HelperUtils.showSnackBarMessage(widget.parentContext, result.message,
          type: MessageType.success);
    } else {
      setState(() => _applyError = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      decoration: BoxDecoration(
        color: context.color.secondaryColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Available Gift Cards & Offers',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: context.color.textDefaultColor,
                ),
              ),
              IconButton(
                icon: Icon(Icons.close, color: context.color.textDefaultColor),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            onSubmitted: (val) => _loadCoupons(search: val),
            style: TextStyle(color: context.color.textDefaultColor),
            decoration: InputDecoration(
              hintText: 'Search gift card code or offer...',
              hintStyle: TextStyle(color: context.color.textLightColor),
              prefixIcon:
                  Icon(Icons.search, color: context.color.textLightColor),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_searchController.text.isNotEmpty)
                    IconButton(
                      icon: Icon(Icons.clear,
                          size: 18, color: context.color.textLightColor),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                        _loadCoupons();
                      },
                    ),
                  IconButton(
                    icon: Icon(Icons.arrow_forward,
                        color: context.color.territoryColor),
                    onPressed: () =>
                        _loadCoupons(search: _searchController.text),
                  ),
                ],
              ),
              isDense: true,
              filled: true,
              fillColor: context.color.backgroundColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: context.color.borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                    color: context.color.borderColor.withValues(alpha: 0.5)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_applyError != null) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: context.color.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: context.color.error.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline,
                      size: 18, color: context.color.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _applyError!,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: context.color.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => setState(() => _applyError = null),
                    child: Icon(Icons.close,
                        size: 16, color: context.color.error),
                  ),
                ],
              ),
            ),
          ],
          Flexible(
            child: _isLoading
                ? Padding(
                    padding: const EdgeInsets.all(32),
                    child: UiUtils.progress(),
                  )
                : _error != null
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: context.color.textLightColor),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () => _loadCoupons(
                                  search: _searchController.text),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _coupons.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(32),
                            child: Text(
                              'No active gift cards available right now.',
                              style: TextStyle(
                                  color: context.color.textLightColor),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: _coupons.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (ctx, index) {
                              final coupon = _coupons[index];
                              final bool meetsMin = widget.itemsSubtotal >=
                                  coupon.minimumOrderValue;
                              final bool isApplying =
                                  _applyingCode == coupon.code;

                              return Container(
                                decoration: BoxDecoration(
                                  color: context.color.backgroundColor,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: context.color.borderColor
                                        .withValues(alpha: 0.6),
                                  ),
                                ),
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (coupon.fullBannerUrl != null) ...[
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: SizedBox(
                                          height: 90,
                                          width: double.infinity,
                                          child: UiUtils.imageType(
                                            coupon.fullBannerUrl!,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                    ],
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: context
                                                      .color.territoryColor
                                                      .withValues(alpha: 0.12),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                  border: Border.all(
                                                    color: context
                                                        .color.territoryColor
                                                        .withValues(alpha: 0.4),
                                                  ),
                                                ),
                                                child: Text(
                                                  coupon.code,
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.bold,
                                                    color: context
                                                        .color.territoryColor,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                coupon.name,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                  color: context
                                                      .color.textDefaultColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: meetsMin
                                                ? context.color.territoryColor
                                                : Colors.grey.shade400,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 8),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            elevation: 0,
                                          ),
                                          onPressed: isApplying
                                              ? null
                                              : () => _applyCoupon(coupon),
                                          child: isApplying
                                              ? const SizedBox(
                                                  width: 14,
                                                  height: 14,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: Colors.white,
                                                  ),
                                                )
                                              : Text(
                                                  'Apply',
                                                  style: TextStyle(
                                                    color: context
                                                        .color.buttonColor,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12.5,
                                                  ),
                                                ),
                                        ),
                                      ],
                                    ),
                                    if (coupon.description != null &&
                                        coupon.description!.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        coupon.description!,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: context.color.textLightColor,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 4,
                                      children: [
                                        Text(
                                          'Save ${widget.currency}${coupon.discountAmount.toStringAsFixed(2)}',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.green.shade700,
                                          ),
                                        ),
                                        if (coupon.minimumOrderValue > 0)
                                          Text(
                                            (coupon.minOrderCondition != null &&
                                                    coupon.minOrderCondition!
                                                        .trim()
                                                        .isNotEmpty)
                                                ? 'Min order: ${coupon.minOrderCondition}'
                                                : 'Min order: ${widget.currency}${coupon.minimumOrderValue.toStringAsFixed(2)}',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w500,
                                              color: meetsMin
                                                  ? context.color.textLightColor
                                                  : Colors.orange.shade800,
                                            ),
                                          ),
                                        if (coupon.endDate != null &&
                                            coupon.endDate!.isNotEmpty)
                                          Text(
                                            (coupon.startDate != null &&
                                                    coupon.startDate!.isNotEmpty)
                                                ? 'Valid: ${coupon.startDate} to ${coupon.endDate}'
                                                : 'Valid till ${coupon.endDate}',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color:
                                                  context.color.textLightColor,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
