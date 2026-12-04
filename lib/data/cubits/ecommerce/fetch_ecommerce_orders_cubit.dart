import 'package:eClassify/data/model/ecommerce/ecommerce_order_model.dart';
import 'package:eClassify/settings.dart';
import 'package:eClassify/utils/api.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

abstract class FetchEcommerceOrdersState {}

class FetchEcommerceOrdersInitial extends FetchEcommerceOrdersState {}

class FetchEcommerceOrdersInProgress extends FetchEcommerceOrdersState {}

class FetchEcommerceOrdersSuccess extends FetchEcommerceOrdersState {
  final List<EcommerceOrderModel> orders;
  final int currentPage;
  final int lastPage;
  final bool isLoadingMore;

  FetchEcommerceOrdersSuccess(
    this.orders, {
    this.currentPage = 1,
    this.lastPage = 1,
    this.isLoadingMore = false,
  });

  bool get hasMore => currentPage < lastPage;
}

class FetchEcommerceOrdersFailure extends FetchEcommerceOrdersState {
  final String errorMessage;

  FetchEcommerceOrdersFailure(this.errorMessage);
}

class FetchEcommerceOrdersCubit extends Cubit<FetchEcommerceOrdersState> {
  FetchEcommerceOrdersCubit() : super(FetchEcommerceOrdersInitial());

  Future<void> fetchOrders() async {
    try {
      emit(FetchEcommerceOrdersInProgress());

      final result = await Api.get(
        url: '${AppSettings.ecommerceHostUrl}/api/${Api.ordersApi}',
        useBaseUrl: false,
        queryParameters: {'page': 1},
      );

      if (result['error'] == false || result['success'] == true) {
        List<EcommerceOrderModel> orders = [];
        int currentPage = 1;
        int lastPage = 1;
        final dataJson = result['data'];
        if (dataJson is List) {
          orders = dataJson
              .map((e) =>
                  EcommerceOrderModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        } else if (dataJson is Map && dataJson['data'] is List) {
          orders = (dataJson['data'] as List)
              .map((e) =>
                  EcommerceOrderModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
          currentPage = int.tryParse(dataJson['current_page']?.toString() ?? '1') ?? 1;
          lastPage = int.tryParse(dataJson['last_page']?.toString() ?? '1') ?? 1;
        }

        emit(FetchEcommerceOrdersSuccess(
          orders,
          currentPage: currentPage,
          lastPage: lastPage,
        ));
      } else {
        emit(FetchEcommerceOrdersFailure(
            result['message']?.toString() ?? "Failed to fetch orders"));
      }
    } catch (e) {
      emit(FetchEcommerceOrdersFailure(e.toString()));
    }
  }

  Future<void> loadMoreOrders() async {
    if (state is! FetchEcommerceOrdersSuccess) return;
    final currentState = state as FetchEcommerceOrdersSuccess;
    if (currentState.isLoadingMore || !currentState.hasMore) return;

    emit(FetchEcommerceOrdersSuccess(
      currentState.orders,
      currentPage: currentState.currentPage,
      lastPage: currentState.lastPage,
      isLoadingMore: true,
    ));

    try {
      final nextPage = currentState.currentPage + 1;
      final result = await Api.get(
        url: '${AppSettings.ecommerceHostUrl}/api/${Api.ordersApi}',
        useBaseUrl: false,
        queryParameters: {'page': nextPage},
      );

      if (result['error'] == false || result['success'] == true) {
        List<EcommerceOrderModel> moreOrders = [];
        int currentPage = nextPage;
        int lastPage = currentState.lastPage;
        final dataJson = result['data'];
        if (dataJson is Map && dataJson['data'] is List) {
          moreOrders = (dataJson['data'] as List)
              .map((e) =>
                  EcommerceOrderModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
          currentPage = int.tryParse(dataJson['current_page']?.toString() ?? '$nextPage') ?? nextPage;
          lastPage = int.tryParse(dataJson['last_page']?.toString() ?? '${currentState.lastPage}') ?? currentState.lastPage;
        }

        emit(FetchEcommerceOrdersSuccess(
          [...currentState.orders, ...moreOrders],
          currentPage: currentPage,
          lastPage: lastPage,
          isLoadingMore: false,
        ));
      } else {
        emit(FetchEcommerceOrdersSuccess(
          currentState.orders,
          currentPage: currentState.currentPage,
          lastPage: currentState.lastPage,
          isLoadingMore: false,
        ));
      }
    } catch (_) {
      emit(FetchEcommerceOrdersSuccess(
        currentState.orders,
        currentPage: currentState.currentPage,
        lastPage: currentState.lastPage,
        isLoadingMore: false,
      ));
    }
  }

  Future<bool> cancelOrder(int orderId, String remarks) async {
    try {
      final result = await Api.post(
        url:
            '${AppSettings.ecommerceHostUrl}/api/${Api.ordersApi}/$orderId/cancel',
        useBaseUrl: false,
        useJson: true,
        parameter: {
          'remarks': remarks,
        },
      );

      if (result['success'] == true || result['error'] == false) {
        await fetchOrders();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
}
