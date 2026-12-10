import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

class OnboardingPage extends Equatable {
  const OnboardingPage({
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color accent;

  @override
  List<Object?> get props => [title, description, icon, accent];
}
