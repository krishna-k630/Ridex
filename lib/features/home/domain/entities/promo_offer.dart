import 'package:equatable/equatable.dart';

class PromoOffer extends Equatable {
  const PromoOffer({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.code,
    required this.accentColorValue,
  });

  final String id;
  final String title;
  final String subtitle;
  final String code;
  final int accentColorValue;

  @override
  List<Object?> get props => [id, title, subtitle, code, accentColorValue];
}
