import 'package:equatable/equatable.dart';

/// Base use case contract. Business rules live here, not in widgets.
abstract class UseCase<T, Params> {
  Future<T> call(Params params);
}

class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => [];
}
