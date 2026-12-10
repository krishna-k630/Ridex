import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../shared/widgets/rx_app_bar.dart';
import '../../../../shared/widgets/rx_empty_state.dart';
import '../../../../shared/widgets/rx_loading_indicator.dart';
import '../../domain/entities/saved_address.dart';
import '../bloc/saved_places_cubit.dart';

class SavedPlacesScreen extends StatelessWidget {
  const SavedPlacesScreen({super.key});

  Future<void> _confirmDelete(
    BuildContext context,
    SavedPlacesCubit cubit,
    SavedAddress address,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete address?'),
        content: Text('Remove "${address.label}" from saved places?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await cubit.delete(address.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<SavedPlacesCubit>()..load(),
      child: BlocConsumer<SavedPlacesCubit, SavedPlacesState>(
        listenWhen: (p, c) => p.message != c.message && c.message != null,
        listener: (context, state) {
          SnackbarUtils.show(context, message: state.message!);
        },
        builder: (context, state) {
          return Scaffold(
            appBar: const RxAppBar(title: 'Saved addresses'),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () async {
                final Object? result =
                    await context.push(RoutePaths.savedPlaceForm);
                if (result == true && context.mounted) {
                  await context.read<SavedPlacesCubit>().load();
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Add'),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            body: switch (state.status) {
              SavedPlacesStatus.initial ||
              SavedPlacesStatus.loading =>
                const RxLoadingIndicator(message: 'Loading addresses…'),
              SavedPlacesStatus.failure => RxEmptyState(
                  title: 'Could not load addresses',
                  message: state.message ?? 'Please try again',
                  actionLabel: 'Retry',
                  onAction: () => context.read<SavedPlacesCubit>().load(),
                ),
              SavedPlacesStatus.ready when state.addresses.isEmpty =>
                RxEmptyState(
                  title: 'Save your go-to places',
                  message:
                      'Add Home, Work, or other frequent spots from Google Places or the map. Nothing is preloaded — your list stays personal.',
                  icon: Icons.bookmark_add_outlined,
                  actionLabel: 'Add address',
                  onAction: () => context.push(RoutePaths.savedPlaceForm),
                ),
              SavedPlacesStatus.ready => ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  itemCount: state.addresses.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, index) {
                    final SavedAddress address = state.addresses[index];
                    return Material(
                      color: Theme.of(context).colorScheme.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusLg),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primaryLight,
                          child: Icon(
                            switch (address.type) {
                              SavedAddressType.home => Icons.home_rounded,
                              SavedAddressType.work => Icons.work_rounded,
                              SavedAddressType.other => Icons.bookmark_rounded,
                            },
                            color: AppColors.primary,
                          ),
                        ),
                        title: Text(address.label),
                        subtitle: Text(
                          address.address,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) async {
                            if (value == 'edit') {
                              final Object? result = await context.push(
                                RoutePaths.savedPlaceForm,
                                extra: address,
                              );
                              if (result == true && context.mounted) {
                                await context.read<SavedPlacesCubit>().load();
                              }
                            } else if (value == 'delete') {
                              await _confirmDelete(
                                context,
                                context.read<SavedPlacesCubit>(),
                                address,
                              );
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
            },
          );
        },
      ),
    );
  }
}
