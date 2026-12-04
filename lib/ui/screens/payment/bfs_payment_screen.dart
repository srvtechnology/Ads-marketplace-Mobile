import 'dart:async';
import 'package:eClassify/data/cubits/payment/bfs_payment_cubit.dart';
import 'package:eClassify/data/model/bfs_model.dart';
import 'package:eClassify/data/repositories/bfs_payment_repository.dart';
import 'package:eClassify/ui/theme/theme.dart';
import 'package:eClassify/utils/custom_text.dart';
import 'package:eClassify/utils/extensions/extensions.dart';
import 'package:eClassify/utils/helper_utils.dart';
import 'package:eClassify/utils/ui_utils.dart';
import 'package:eClassify/utils/hive_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:eClassify/ui/screens/widgets/blurred_dialog_box.dart';

import 'package:eClassify/app/routes.dart';
import 'package:eClassify/data/cubits/ecommerce/cart_cubit.dart';

class BfsPaymentScreen extends StatefulWidget {
  final BfsPaymentType paymentType;
  final String? itemId;
  final String? offerId;
  final double price;
  final String packageName;
  final Map<String, dynamic>? customerDetails;

  const BfsPaymentScreen({
    Key? key,
    this.paymentType = BfsPaymentType.featuredAd,
    this.itemId,
    this.offerId,
    required this.price,
    required this.packageName,
    this.customerDetails,
  }) : super(key: key);

  static Route route(RouteSettings routeSettings) {
    Map arguments = routeSettings.arguments as Map;
    return MaterialPageRoute(
      builder: (_) => BfsPaymentScreen(
        paymentType: arguments['paymentType'] ?? BfsPaymentType.featuredAd,
        itemId: arguments['itemId'],
        offerId: arguments['offerId'],
        price: arguments['price'] ?? 0.0,
        packageName: arguments['packageName'] ?? 'Cart Checkout',
        customerDetails: arguments['customerDetails'],
      ),
    );
  }

  @override
  State<BfsPaymentScreen> createState() => _BfsPaymentScreenState();
}

class _BfsPaymentScreenState extends State<BfsPaymentScreen> {
  int _currentStep = 0; // 0: Loading/AR, 1: Bank Selection, 2: OTP, 3: Success
  BfsArResponse? _arResponse;
  BfsDrResponse? _drResponse;
  String? _selectedBankId;
  final TextEditingController _accountController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  Timer? _otpTimer;
  int _otpSecondsRemaining = 50;

  @override
  void dispose() {
    _otpTimer?.cancel();
    _accountController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _startOtpTimer() {
    _otpSecondsRemaining = 50;
    _otpTimer?.cancel();
    _otpTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_otpSecondsRemaining > 0) {
        setState(() {
          _otpSecondsRemaining--;
        });
      } else {
        _otpTimer?.cancel();
      }
    });
  }

  void _finishSuccessFlow(BuildContext context) {
    if (widget.paymentType == BfsPaymentType.cartCheckout) {
      context.read<CartCubit>().fetchCart(isSilent: true);
      Navigator.pushNamedAndRemoveUntil(
        context,
        Routes.ecommerceOrderList,
        (route) => route.isFirst,
      );
    } else {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentStep != 3,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentStep == 3) {
          _finishSuccessFlow(context);
        }
      },
      child: BlocProvider(
        create: (context) => BfsPaymentCubit(BfsPaymentRepository())
          ..initiatePayment(
            paymentType: widget.paymentType,
            itemId: widget.itemId,
            offerId: widget.offerId,
            email: widget.customerDetails?['email'] ?? HiveUtils.getUserDetails().email ?? "customer@gmail.com",
            amount: widget.price,
            customerDetails: widget.customerDetails,
          ),
        child: Scaffold(
          appBar: AppBar(
            title: CustomText("Secure Payment",
                color: context.color.textDefaultColor),
            backgroundColor: context.color.backgroundColor,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: context.color.textDefaultColor),
              onPressed: () {
                if (_currentStep == 3) {
                  _finishSuccessFlow(context);
                } else {
                  Navigator.pop(context);
                }
              },
            ),
          ),
        backgroundColor: context.color.backgroundColor,
        body: BlocConsumer<BfsPaymentCubit, BfsPaymentState>(
          listener: (context, state) {
            if (state is BfsPaymentFailure) {
              if (widget.paymentType == BfsPaymentType.cartCheckout) {
                context.read<CartCubit>().fetchCart(isSilent: true);
              }
              HelperUtils.showSnackBarMessage(context, state.errorMessage,
                  type: MessageType.error);
            } else if (state is BfsPaymentArSuccess) {
              setState(() {
                _arResponse = state.response;
                _currentStep = 1;
              });
            } else if (state is BfsPaymentAeSuccess) {
              HelperUtils.showSnackBarMessage(context, state.response.message,
                  type: MessageType.success);
              setState(() {
                _currentStep = 2;
                if (state.response.otp != null &&
                    state.response.otp!.isNotEmpty) {
                  _otpController.text = state.response.otp!;
                }
                _startOtpTimer();
              });
            } else if (state is BfsPaymentDrSuccess) {
              if (state.response.errorType == BfsErrorType.success) {
                _otpTimer?.cancel();
                if (widget.paymentType == BfsPaymentType.cartCheckout) {
                  context.read<CartCubit>().fetchCart(isSilent: true);
                }
                setState(() {
                  _drResponse = state.response;
                  _currentStep = 3;
                });
              } else {
                String errorMsg = "Payment Failed";
                switch (state.response.errorType) {
                  case BfsErrorType.bankDeclined:
                    errorMsg =
                        "Insufficient funds or withdrawal limit exceeded.";
                    break;
                  case BfsErrorType.validation:
                    errorMsg = "Transaction cancelled/Validation error.";
                    break;
                  case BfsErrorType.timeout:
                    errorMsg = "Transaction timed out.";
                    break;
                  case BfsErrorType.unknown:
                  default:
                    errorMsg = (state.response.responseDesc != null &&
                            state.response.responseDesc!.isNotEmpty)
                        ? state.response.responseDesc!
                        : "Unknown error occurred. Code: ${state.response.status}";
                    break;
                }

                UiUtils.showBlurredDialoge(
                  context,
                  dialoge: BlurredDialogBox(
                      title: "Payment Error",
                      content: CustomText(errorMsg),
                      isAcceptContainerPush: true,
                      acceptButtonName: "Back",
                      onAccept: () => Future.value().then((_) {
                            Navigator.pop(context);
                            return;
                          })),
                );
              }
            }
          },
          builder: (context, state) {
            if (state is BfsPaymentLoading) {
              return Center(child: UiUtils.progress());
            }

            Widget currentStepWidget;
            if (_currentStep == 1 && _arResponse != null) {
              currentStepWidget = _buildBankSelectionStep(context);
            } else if (_currentStep == 2) {
              currentStepWidget = _buildOtpStep(context);
            } else if (_currentStep == 3) {
              currentStepWidget = _buildSuccessStep(context);
            } else {
              currentStepWidget = Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (state is BfsPaymentFailure)
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: CustomText(state.errorMessage,
                            color: Colors.red, textAlign: TextAlign.center),
                      ),
                    if (state is BfsPaymentLoading)
                      UiUtils.progress()
                    else ...[
                      CustomText("Initializing Payment..."),
                      if (state is BfsPaymentFailure)
                        TextButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            child: CustomText("Go Back", showUnderline: true)),
                    ]
                  ],
                ),
              );
            }

            return GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: currentStepWidget,
            );
          },
        ),
      ),
    ),
    );
  }

  Widget _buildBankSelectionStep(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CustomText(
            "Order #${_arResponse!.orderNo}",
            color: context.color.textDefaultColor.withOpacity(0.6),
          ),
          SizedBox(height: 10),
          CustomText(
            widget.packageName,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
          CustomText(
            "Nu ${_arResponse!.amount.toStringAsFixed(2)}",
            fontSize: 20,
            color: context.color.territoryColor,
            fontWeight: FontWeight.bold,
          ),
          SizedBox(height: 30),
          CustomText("Select Your Bank", fontWeight: FontWeight.bold),
          SizedBox(height: 10),
          Material(
            color: Colors.transparent,
            child: Column(
              children: _arResponse!.banks.map((bank) => RadioListTile<String>(
                    title: CustomText(bank.name),
                    value: bank.id,
                    groupValue: _selectedBankId,
                    activeColor: context.color.territoryColor,
                    onChanged: (value) {
                      setState(() {
                        _selectedBankId = value;
                      });
                    },
                  )).toList(),
            ),
          ),
          SizedBox(height: 20),
          CustomText("Account Number", fontWeight: FontWeight.bold),
          SizedBox(height: 10),
          TextField(
            controller: _accountController,
            decoration: InputDecoration(
              hintText: "Enter your account number",
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              filled: true,
              fillColor: context.color.secondaryColor,
            ),
            keyboardType: TextInputType.number,
          ),
          SizedBox(height: 30),
          UiUtils.buildButton(
            context,
            onPressed: () {
              if (_selectedBankId == null) {
                HelperUtils.showSnackBarMessage(context, "Please select a bank",
                    type: MessageType.warning);
                return;
              }
              if (_accountController.text.isEmpty) {
                HelperUtils.showSnackBarMessage(
                    context, "Please enter account number",
                    type: MessageType.warning);
                return;
              }
              context.read<BfsPaymentCubit>().verifyAccount(
                    orderNo: _arResponse!.orderNo,
                    bankId: _selectedBankId!,
                    accountNo: _accountController.text,
                  );
            },
            buttonTitle: "Verify Account",
          ),
        ],
      ),
    );
  }

  Widget _buildOtpStep(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const SizedBox(height: 40),
            Icon(Icons.lock_outline,
                size: 60, color: context.color.territoryColor),
            const SizedBox(height: 20),
            CustomText("Enter OTP", fontSize: 20, fontWeight: FontWeight.bold),
            const SizedBox(height: 10),
            CustomText(
              "An OTP has been sent to your registered mobile number",
              textAlign: TextAlign.center,
              color: context.color.textDefaultColor.withOpacity(0.7),
            ),
            const SizedBox(height: 40),
            TextField(
              controller: _otpController,
              decoration: InputDecoration(
                hintText: "Enter OTP",
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                filled: true,
                fillColor: context.color.secondaryColor,
                counterText: "",
              ),
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, letterSpacing: 5),
            ),
            const SizedBox(height: 20),
            CustomText(
              "Time remaining: $_otpSecondsRemaining sec",
              color: _otpSecondsRemaining > 10
                  ? context.color.textDefaultColor
                  : Colors.red,
              fontWeight: FontWeight.bold,
            ),
            const SizedBox(height: 40),
            UiUtils.buildButton(
              context,
              onPressed: () {
                if (_otpSecondsRemaining == 0) return;

                if (_otpController.text.isEmpty) {
                  HelperUtils.showSnackBarMessage(context, "Please enter OTP",
                      type: MessageType.warning);
                  return;
                }
                context.read<BfsPaymentCubit>().submitOtp(
                      orderNo: _arResponse!.orderNo,
                      otp: _otpController.text,
                    );
              },
              buttonTitle: "Submit Payment",
              disabledColor: _otpSecondsRemaining == 0 ? Colors.grey : null,
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessStep(BuildContext context) {
    final String? orderNo =
        _drResponse?.createdOrderNo ?? _arResponse?.orderNo;
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const SizedBox(height: 60),
            const Icon(Icons.check_circle, size: 80, color: Colors.green),
            const SizedBox(height: 20),
            CustomText("Payment Successful!",
                fontSize: 24, fontWeight: FontWeight.bold),
            const SizedBox(height: 10),
            CustomText("Your transaction has been completed."),
            if (orderNo != null && orderNo.isNotEmpty) ...[
              const SizedBox(height: 8),
              CustomText(
                "Order #$orderNo",
                fontWeight: FontWeight.w600,
                color: context.color.territoryColor,
              ),
            ],
            const SizedBox(height: 60),
            UiUtils.buildButton(
              context,
              onPressed: () => _finishSuccessFlow(context),
              buttonTitle: "Continue",
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
