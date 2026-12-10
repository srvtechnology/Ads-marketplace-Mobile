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

/// Interactive gift card section allowing users to enter a gift card code or
/// remove an already applied gift card.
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
