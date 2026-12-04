class BfsBank {
  final String id;
  final String name;
  final String status;

  BfsBank({required this.id, required this.name, required this.status});

  factory BfsBank.fromJson(Map<String, dynamic> json) {
    return BfsBank(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
    );
  }
}

enum BfsErrorType { success, bankDeclined, validation, timeout, unknown, none }

class BfsArResponse {
  final bool success;
  final String txnId;
  final String orderNo;
  final double amount;
  final String currency;
  final String? message;
  final List<BfsBank> banks;

  BfsArResponse({
    required this.success,
    required this.txnId,
    required this.orderNo,
    required this.amount,
    required this.currency,
    this.message,
    required this.banks,
  });

  factory BfsArResponse.fromJson(Map<String, dynamic> json) {
    var bankList = json['bank_list'] ?? json['banks'] ?? [];
    var orderNo = json['order_no'] ?? json['orderNo'] ?? '';
    var amountVal = 0.0;
    if (json['request'] != null && json['request']['bfs_txnAmount'] != null) {
      amountVal =
          double.tryParse(json['request']['bfs_txnAmount'].toString()) ?? 0.0;
    } else if (json['amount'] != null) {
      amountVal = double.tryParse(json['amount'].toString()) ?? 0.0;
    }

    var responseObj = json['response'];
    if (responseObj is! Map) {
      responseObj = {};
    }

    final bool apiOk = json['success'] != false && json['error'] != true;
    final List<BfsBank> parsedBanks = bankList is List
        ? bankList
            .map((e) => BfsBank.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <BfsBank>[];

    return BfsArResponse(
      success: apiOk && parsedBanks.isNotEmpty,
      txnId: responseObj['bfs_bfsTxnId']?.toString() ?? '',
      orderNo: orderNo?.toString() ?? '',
      amount: amountVal,
      currency: json['request']?['bfs_txnCurrency']?.toString() ?? 'BTN',
      message: json['message']?.toString() ??
          responseObj['bfs_responseDesc']?.toString(),
      banks: parsedBanks,
    );
  }
}

class BfsAeResponse {
  final bool success;
  final String message;
  final bool otpRequired;
  final String? otp;

  BfsAeResponse({
    required this.success,
    required this.message,
    required this.otpRequired,
    this.otp,
  });

  factory BfsAeResponse.fromJson(Map<String, dynamic> json) {
    bool isSuccess = json['success'] == true;

    var responseObj = json['response'];
    String msg = '';
    if (responseObj is Map) {
      msg = responseObj['bfs_responseDesc'] ?? '';
    }
    if (msg.isEmpty) {
      msg = json['message'] ?? '';
    }

    // Attempt to extract OTP if provided (e.g. for testing)
    String? otpVal = json['otp'];
    if (otpVal == null &&
        json['transaction'] != null &&
        json['transaction']['otp'] != null) {
      otpVal = json['transaction']['otp'].toString();
    }

    return BfsAeResponse(
      success: isSuccess,
      message: msg,
      otpRequired: true, // Always true for this flow as per requirement
      otp: otpVal,
    );
  }
}

class BfsDrResponse {
  final bool success;
  final bool isPending;
  final String status;
  final String txnId;
  final String authNo;
  final double amount;
  final String currency;
  final String timestamp;
  final String? responseDesc;
  final int? createdOrderId;
  final String? createdOrderNo;
  final BfsErrorType errorType;

  BfsDrResponse({
    required this.success,
    required this.isPending,
    required this.status,
    required this.txnId,
    required this.authNo,
    required this.amount,
    required this.currency,
    required this.timestamp,
    this.responseDesc,
    this.createdOrderId,
    this.createdOrderNo,
    required this.errorType,
  });

  factory BfsDrResponse.fromJson(Map<String, dynamic> json) {
    var responseObj = json['response'];
    if (responseObj is! Map) {
      responseObj = {};
    }
    var txnObj = json['transaction'] is Map ? json['transaction'] : {};
    var orderObj = json['order'] is Map ? json['order'] : {};

    bool isSuccess = false;
    bool isPending = false;
    String status = txnObj['status']?.toString() ??
        responseObj['bfs_responseDesc']?.toString() ??
        '';
    final String upperStatus = status.toUpperCase().trim();
    final String debitAuthCode =
        responseObj['bfs_debitAuthCode']?.toString().trim() ?? '';
    String responseCode =
        responseObj['bfs_responseCode']?.toString().trim() ?? '';

    final bool explicitlyFailed = upperStatus == 'FAILED' ||
        upperStatus == 'DECLINED' ||
        upperStatus == 'CANCELLED' ||
        (debitAuthCode.isNotEmpty && debitAuthCode != '00') ||
        (responseCode.isNotEmpty && responseCode != '00');

    // Check success from transaction status or debit auth / response code
    if (!explicitlyFailed &&
        (upperStatus == 'COMPLETED' ||
            upperStatus == 'SUCCESS' ||
            upperStatus == 'APPROVED' ||
            debitAuthCode == '00' ||
            (responseCode == '00' && debitAuthCode.isEmpty))) {
      isSuccess = true;
    } else if (upperStatus == 'PENDING') {
      isPending = true;
    }

    if ((responseCode.isEmpty || responseCode == '00') &&
        debitAuthCode.isNotEmpty &&
        debitAuthCode != '00') {
      responseCode = debitAuthCode;
    }

    // Error Mapping
    BfsErrorType errorTypeVal = BfsErrorType.unknown;
    if (isSuccess) {
      errorTypeVal = BfsErrorType.success;
    } else if (isPending) {
      errorTypeVal = BfsErrorType.none; // No error per se, just pending
    } else {
      if (responseCode == '51' || responseCode == '61') {
        errorTypeVal = BfsErrorType.bankDeclined;
      } else if (responseCode == '80' || responseCode == 'BC') {
        errorTypeVal = BfsErrorType.validation;
      } else if (responseCode == 'TO') {
        errorTypeVal = BfsErrorType.timeout;
      } else if (responseCode == '00') {
        // Should be success but if logic flows here safe fallback
        errorTypeVal = BfsErrorType.success;
      } else {
        errorTypeVal = BfsErrorType.unknown;
      }
    }

    final int? parsedOrderId = orderObj['id'] is int
        ? orderObj['id']
        : int.tryParse(orderObj['id']?.toString() ?? '');

    return BfsDrResponse(
      success: isSuccess,
      isPending: isPending,
      status: status,
      txnId: txnObj['bfs_txn_id']?.toString() ??
          responseObj['bfs_bfsTxnId']?.toString() ??
          '',
      authNo: responseObj['bfs_debitAuthCode']?.toString() ?? '',
      amount: double.tryParse(txnObj['amount']?.toString() ??
              responseObj['bfs_txnAmount']?.toString() ??
              orderObj['total_amount']?.toString() ??
              '0') ??
          0.0,
      currency: responseObj['bfs_txnCurrency']?.toString() ?? 'BTN',
      timestamp: responseObj['bfs_bfsTxnTime']?.toString() ??
          txnObj['created_at']?.toString() ??
          '',
      responseDesc: responseObj['bfs_responseDesc']?.toString() ??
          json['message']?.toString(),
      createdOrderId: parsedOrderId,
      createdOrderNo: orderObj['order_no']?.toString() ??
          orderObj['order_id']?.toString() ??
          txnObj['order_no']?.toString(),
      errorType: errorTypeVal,
    );
  }
}
