import 'package:eClassify/app/routes.dart';
import 'package:eClassify/data/cubits/ecommerce/cart_cubit.dart';
import 'package:eClassify/data/model/ecommerce/cart_model.dart';
import 'package:eClassify/ui/screens/ecommerce/widgets/cart_coupon_widgets.dart';
import 'package:eClassify/ui/theme/theme.dart';
import 'package:eClassify/utils/custom_text.dart';
import 'package:eClassify/utils/extensions/extensions.dart';
import 'package:eClassify/utils/helper_utils.dart';
import 'package:eClassify/utils/ui_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  static Route route(RouteSettings routeSettings) {
    return MaterialPageRoute(builder: (_) => const CartScreen());
  }

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _isSummaryExpanded = false;

  @override
  void initState() {
    super.initState();
    context.read<CartCubit>().fetchCart();
  }

  void _toggleSelectAll(EcommerceCartModel cart) {
    context.read<CartCubit>().toggleSelectAll(!cart.isAllSelected);
  }

  void _onItemSelectionToggled(EcommerceCartModel cart, EcommerceCartItemModel item) {
    final List<int> selectedIds = cart.selectedIds.toList();
    if (item.isSelected) {
      selectedIds.remove(item.id);
    } else {
      selectedIds.add(item.id);
    }
    context.read<CartCubit>().updateSelection(selectedIds: selectedIds);
  }

  void _onDeletePressed(EcommerceCartModel cart) {
    final selectedIds = cart.selectedIds;
    if (selectedIds.isEmpty) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Items'),
        content: Text(
          'Are you sure you want to remove ${selectedIds.length} item${selectedIds.length > 1 ? "s" : ""} from your cart?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(color: context.color.textLightColor),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.read<CartCubit>().deleteCartItems(selectedIds);
            },
            child: Text(
              'Delete',
              style: TextStyle(color: context.color.error),
            ),
          ),
        ],
      ),
    );
  }

  void _onDecrementQuantity(EcommerceCartItemModel item) {
    if (item.qty > 1) {
      context.read<CartCubit>().updateCartItem(item.id, item.qty - 1);
    } else {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Remove Item'),
          content: const Text('Do you want to remove this item from your cart?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Cancel', style: TextStyle(color: context.color.textLightColor)),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                context.read<CartCubit>().removeCartItem(item.id);
              },
              child: Text('Remove', style: TextStyle(color: context.color.error)),
            ),
          ],
        ),
      );
    }
  }

  void _showProductDetailsBottomSheet(BuildContext context, EcommerceCartItemModel item, EcommerceCartModel cart) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return FutureBuilder<EcommerceCartItemBreakdownModel?>(
          future: context.read<CartCubit>().fetchCartItemDetails(item.id),
          builder: (context, snapshot) {
            final isWaiting =
                snapshot.connectionState == ConnectionState.waiting;
            final breakdown = snapshot.data;

            final double itemPrice = breakdown?.itemTotal ??
                (item.itemSubtotal > 0
                    ? item.itemSubtotal
                    : item.price * item.qty);
            final double serviceCharges =
                breakdown?.serviceCharges ?? item.serviceCharge;
            final double deliveryCharges =
                breakdown?.deliveryCharges ?? item.deliveryCharge;
            final double shipmentCharges =
                breakdown?.shipmentChargeTillJaigaon ?? item.shipmentCharge;
            final double gstCharges =
                breakdown?.gst5Percent ?? item.gstAmount;
            final double calculatedTotal = breakdown?.totalPrice ??
                (item.subtotal > 0 ? item.subtotal : itemPrice);

            final String currency = cart.displayCurrency;
            final String sourceUrl = breakdown?.sourceUrl ?? item.url ?? '';
            final String itemIdLabel =
                (breakdown != null && breakdown.cartItemId != 0)
                    ? breakdown.cartItemId.toString()
                    : item.id.toString();
            final String placedOn =
                (breakdown?.placedOn.isNotEmpty == true)
                    ? breakdown!.placedOn
                    : (item.importedDate ?? '');
            final String platform =
                (breakdown?.platform.isNotEmpty == true)
                    ? breakdown!.platform
                    : (item.platform ?? item.product?.description ?? '');
            final String variantsStr = (breakdown?.variants != null &&
                    breakdown!.variants!.isNotEmpty)
                ? breakdown.variants!
                : item.displayVariants;

            return Container(
              decoration: BoxDecoration(
                color: context.color.secondaryColor,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header with title & close icon
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'PRODUCT DETAILS',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: context.color.textDefaultColor,
                            letterSpacing: 0.5,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close,
                              color: context.color.textDefaultColor, size: 24),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Info Rows
                    if (sourceUrl.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Text('Source URL: ',
                                style: TextStyle(
                                    fontSize: 14,
                                    color: context.color.textLightColor)),
                            InkWell(
                              onTap: () async {
                                final Uri uri = Uri.parse(sourceUrl);
                                if (await canLaunchUrl(uri)) {
                                  await launchUrl(uri,
                                      mode: LaunchMode.externalApplication);
                                }
                              },
                              child: Text(
                                'Visit Product Source',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: context.color.territoryColor,
                                  fontWeight: FontWeight.bold,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    Row(
                      children: [
                        Text('Cart Item ID ',
                            style: TextStyle(
                                fontSize: 14,
                                color: context.color.textLightColor)),
                        Text(
                          '#$itemIdLabel',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: context.color.territoryColor),
                        ),
                      ],
                    ),
                    if (placedOn.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text('Added on ',
                              style: TextStyle(
                                  fontSize: 14,
                                  color: context.color.textLightColor)),
                          Text(
                            placedOn,
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: context.color.textDefaultColor),
                          ),
                        ],
                      ),
                    ],
                    if (platform.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text('Platform ',
                              style: TextStyle(
                                  fontSize: 14,
                                  color: context.color.textLightColor)),
                          Text(
                            platform,
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: context.color.textDefaultColor),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Product Card Preview
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: context.color.backgroundColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: context.color.borderColor
                                .withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              width: 60,
                              height: 60,
                              child: UiUtils.imageType(
                                breakdown?.image ??
                                    item.product?.imageUrl ??
                                    '',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  breakdown?.title ??
                                      item.product?.name ??
                                      '',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: context.color.textDefaultColor,
                                  ),
                                ),
                                if (variantsStr.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    variantsStr,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: context.color.textLightColor,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 4),
                                Text(
                                  'Qty: ${breakdown?.quantity ?? item.qty}',
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: context.color.textLightColor),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$currency${calculatedTotal.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: context.color.territoryColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Payment Detail section
                    Text(
                      'Payment Detail',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: context.color.textDefaultColor,
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (isWaiting)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Center(child: UiUtils.progress()),
                      )
                    else ...[
                      _buildPaymentRow('Item Total',
                          '$currency${itemPrice.toStringAsFixed(2)}', context),
                      _buildPaymentRow(
                          'Service Charges',
                          '$currency${serviceCharges.toStringAsFixed(2)}',
                          context),
                      _buildPaymentRow(
                          'Delivery Charges',
                          '$currency${deliveryCharges.toStringAsFixed(2)}',
                          context),
                      _buildPaymentRow(
                          'Shipment Charge till Jaigaon',
                          '$currency${shipmentCharges.toStringAsFixed(2)}',
                          context),
                      _buildPaymentRow(
                          '5% GST (including DDP)',
                          '$currency${gstCharges.toStringAsFixed(2)}',
                          context),
                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 12),

                      // Bottom total price row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total Price',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: context.color.textDefaultColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$currency${calculatedTotal.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: context.color.territoryColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPaymentRow(String title, String amount, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: context.color.textLightColor,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            amount,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.color.textDefaultColor,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.color.backgroundColor,
      appBar: UiUtils.buildAppBar(context, showBackButton: true, title: 'My Cart'),
      body: BlocConsumer<CartCubit, CartState>(
        listener: (context, state) {
          if (state is CartFailure) {
            HelperUtils.showSnackBarMessage(context, state.errorMessage,
                type: MessageType.error);
          } else if (state is CartSuccess &&
              state.noticeMessage != null &&
              state.noticeMessage!.isNotEmpty &&
              (ModalRoute.of(context)?.isCurrent ?? true)) {
            HelperUtils.showSnackBarMessage(context, state.noticeMessage!,
                type: MessageType.warning);
            context.read<CartCubit>().clearNotice();
          }
        },
        builder: (context, state) {
          if (state is CartInProgress) {
            return Center(child: UiUtils.progress());
          }
          if (state is CartFailure) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CustomText(state.errorMessage),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => context.read<CartCubit>().fetchCart(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }
          if (state is CartSuccess) {
            final cart = state.cart;
            if (cart.items.isEmpty) {
              return Center(
                child: CustomText('Your cart is empty', fontSize: context.font.large),
              );
            }

            return Column(
              children: [
                // Top Action Bar (Select All & Delete Items)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        onTap: () => _toggleSelectAll(cart),
                        borderRadius: BorderRadius.circular(6),
                        child: Row(
                          children: [
                            Checkbox(
                              value: cart.isAllSelected,
                              onChanged: (_) => _toggleSelectAll(cart),
                              activeColor: context.color.territoryColor,
                              checkColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                              side: BorderSide(
                                color: context.color.textLightColor.withValues(alpha: 0.5),
                                width: 1.5,
                              ),
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Select All',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: context.color.textDefaultColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          side: BorderSide(color: context.color.borderColor.withValues(alpha: 0.8)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          backgroundColor: Colors.transparent,
                        ),
                        onPressed: cart.selectedIds.isEmpty ? null : () => _onDeletePressed(cart),
                        icon: Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: cart.selectedIds.isEmpty
                              ? context.color.textLightColor.withValues(alpha: 0.3)
                              : context.color.textLightColor,
                        ),
                        label: Text(
                          'Delete Items',
                          style: TextStyle(
                            fontSize: 13,
                            color: cart.selectedIds.isEmpty
                                ? context.color.textLightColor.withValues(alpha: 0.3)
                                : context.color.textLightColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Cart List + Coupon Section
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => context.read<CartCubit>().fetchCart(isSilent: true),
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: cart.items.length + 1,
                      separatorBuilder: (context, index) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        if (index == cart.items.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 4, bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                CartCouponSection(cart: cart),
                                if (cart.summary != null) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: context.color.secondaryColor,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: context.color.borderColor
                                            .withValues(alpha: 0.6),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Cart Summary',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color:
                                                context.color.textDefaultColor,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        CartPriceSummaryRows(
                                          summary: cart.summary!,
                                          currency: cart.displayCurrency,
                                          showGrandTotal: true,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }
                        final item = cart.items[index];
                        final double itemPrice = item.subtotal > 0 ? item.subtotal : (item.price * item.qty);

                        return GestureDetector(
                          onTap: () => _showProductDetailsBottomSheet(context, item, cart),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: context.color.secondaryColor,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                // Selection Checkbox
                                Checkbox(
                                  value: item.isSelected,
                                  onChanged: (val) => _onItemSelectionToggled(cart, item),
                                  activeColor: context.color.territoryColor,
                                  checkColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                  side: BorderSide(
                                    color: context.color.textLightColor.withValues(alpha: 0.5),
                                    width: 1.5,
                                  ),
                                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  visualDensity: VisualDensity.compact,
                                ),
                                const SizedBox(width: 4),

                                // Item Thumbnail
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: SizedBox(
                                    width: 70,
                                    height: 70,
                                    child: UiUtils.imageType(
                                      item.product?.imageUrl ?? '',
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),

                                // Title, Item ID, Price
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.platform != null && item.platform!.isNotEmpty
                                            ? '${item.platform} • #${item.id}'
                                            : 'Item #${item.id}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: context.color.textLightColor,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.product?.name ?? 'Unknown Product',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: context.color.textDefaultColor,
                                        ),
                                      ),
                                      if (item.displayVariants.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          item.displayVariants,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: context.color.textLightColor,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 2),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          '${cart.displayCurrency}${itemPrice.toStringAsFixed(2)}',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: context.color.territoryColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // Quantity Controls (- 1 +)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: context.color.territoryColor,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    children: [
                                      InkWell(
                                        onTap: () => _onDecrementQuantity(item),
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: const BoxDecoration(
                                            color: Colors.white24,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(Icons.remove, size: 14, color: context.color.buttonColor),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 8),
                                        child: Text(
                                          '${item.qty}',
                                          style: TextStyle(
                                            color: context.color.buttonColor,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () {
                                          context.read<CartCubit>().updateCartItem(item.id, item.qty + 1);
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: const BoxDecoration(
                                            color: Colors.white24,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(Icons.add, size: 14, color: context.color.buttonColor),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),

                // Bottom Grand Total Bar with Expandable Price Summary
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.color.secondaryColor,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isSummaryExpanded && cart.summary != null) ...[
                          CartPriceSummaryRows(
                            summary: cart.summary!,
                            currency: cart.displayCurrency,
                          ),
                          const Divider(height: 16),
                        ],
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: cart.summary == null
                                    ? null
                                    : () {
                                        setState(() {
                                          _isSummaryExpanded = !_isSummaryExpanded;
                                        });
                                      },
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          (cart.summary != null && cart.summary!.couponDiscount > 0)
                                              ? 'Payable Total'
                                              : 'Grand Total',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: context.color.textLightColor,
                                          ),
                                        ),
                                        if (cart.summary != null) ...[
                                          const SizedBox(width: 4),
                                          Text(
                                            _isSummaryExpanded
                                                ? '(Hide details)'
                                                : '(Details)',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color:
                                                  context.color.territoryColor,
                                            ),
                                          ),
                                          Icon(
                                            _isSummaryExpanded
                                                ? Icons.keyboard_arrow_down
                                                : Icons.keyboard_arrow_up,
                                            size: 18,
                                            color: context.color.territoryColor,
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        '${cart.displayCurrency}${cart.grandTotal.toStringAsFixed(2)}',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: context.color.territoryColor,
                                        ),
                                      ),
                                    ),
                                    if (cart.summary != null && cart.summary!.couponDiscount > 0)
                                      Text(
                                        'Includes ${cart.displayCurrency}${cart.summary!.couponDiscount.toStringAsFixed(2)} gift card savings',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.green.shade700,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: context.color.territoryColor,
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                elevation: 0,
                              ),
                              onPressed: () {
                                if (!cart.hasSelectedItems) {
                                  HelperUtils.showSnackBarMessage(
                                    context,
                                    'No items selected for checkout. Please select at least one item.',
                                    type: MessageType.warning,
                                  );
                                  return;
                                }
                                Navigator.pushNamed(context, Routes.ecommerceCheckout);
                              },
                              child: Text(
                                'Proceed to Checkout',
                                style: TextStyle(
                                  color: context.color.buttonColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
