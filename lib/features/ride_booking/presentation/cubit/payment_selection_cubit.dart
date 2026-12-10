import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/payment_method.dart';

class PaymentSelectionCubit extends Cubit<PaymentMethod> {
  PaymentSelectionCubit([super.initialState = PaymentMethod.cash]);

  void select(PaymentMethod method) => emit(method);
}
