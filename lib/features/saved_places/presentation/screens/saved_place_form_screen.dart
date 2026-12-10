import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/models/lat_lng.dart';
import '../../../../shared/models/place_location.dart';
import '../../../../shared/widgets/rx_app_bar.dart';
import '../../../../shared/widgets/rx_primary_button.dart';
import '../../../../shared/widgets/rx_text_field.dart';
import '../../../location_search/presentation/bloc/location_search_bloc.dart';
import '../../domain/entities/saved_address.dart';
import '../../domain/repositories/saved_places_repository.dart';

class SavedPlaceFormScreen extends StatefulWidget {
  const SavedPlaceFormScreen({super.key, this.existing});

  final SavedAddress? existing;

  @override
  State<SavedPlaceFormScreen> createState() => _SavedPlaceFormScreenState();
}

class _SavedPlaceFormScreenState extends State<SavedPlaceFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _labelController;
  late final TextEditingController _addressController;
  late final TextEditingController _placeNameController;
  SavedAddressType _type = SavedAddressType.other;
  LatLng? _coordinates;
  String? _placeId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final SavedAddress? existing = widget.existing;
    _labelController = TextEditingController(text: existing?.label ?? '');
    _addressController = TextEditingController(text: existing?.address ?? '');
    _placeNameController =
        TextEditingController(text: existing?.placeName ?? '');
    _type = existing?.type ?? SavedAddressType.other;
    _coordinates = existing?.coordinates;
    _placeId = existing?.placeId;
  }

  @override
  void dispose() {
    _labelController.dispose();
    _addressController.dispose();
    _placeNameController.dispose();
    super.dispose();
  }

  Future<void> _pickOnMap() async {
    final Object? result = await context.push(
      RoutePaths.mapPicker,
      extra: LocationSelectionMode.savedPlace,
    );
    if (!mounted || result is! PlaceLocation) return;
    setState(() {
      _coordinates = result.coordinates;
      _placeId = result.placeId;
      _addressController.text = result.address;
      _placeNameController.text = result.name;
      if (_labelController.text.trim().isEmpty) {
        _labelController.text = result.name;
      }
    });
  }

  Future<void> _searchPlace() async {
    final Object? result = await context.push(
      RoutePaths.locationSearch,
      extra: LocationSelectionMode.savedPlace,
    );
    if (!mounted || result is! PlaceLocation) return;
    setState(() {
      _coordinates = result.coordinates;
      _placeId = result.placeId;
      _addressController.text = result.address;
      _placeNameController.text = result.name;
      if (_labelController.text.trim().isEmpty) {
        _labelController.text = result.name;
      }
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final LatLng? coordinates = _coordinates;
    if (coordinates == null) {
      SnackbarUtils.show(
        context,
        message: 'Pick a location on the map or from search first.',
        isError: true,
      );
      return;
    }

    setState(() => _saving = true);

    final SavedAddress address = SavedAddress(
      id: widget.existing?.id ??
          'saved_${DateTime.now().millisecondsSinceEpoch}',
      label: _labelController.text.trim(),
      address: _addressController.text.trim(),
      placeName: _placeNameController.text.trim().isEmpty
          ? null
          : _placeNameController.text.trim(),
      coordinates: coordinates,
      type: _type,
      placeId: _placeId,
    );

    try {
      final SavedPlacesRepository repo = sl<SavedPlacesRepository>();
      if (widget.existing == null) {
        await repo.addAddress(address);
      } else {
        await repo.updateAddress(address);
      }
      if (!mounted) return;
      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      SnackbarUtils.show(context, message: e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: RxAppBar(
        title: widget.existing == null ? 'Add address' : 'Edit address',
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            children: [
              Text(
                'Address type',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: 8,
                children: SavedAddressType.values.map((type) {
                  final bool selected = _type == type;
                  return ChoiceChip(
                    label: Text(
                      type.name[0].toUpperCase() + type.name.substring(1),
                    ),
                    selected: selected,
                    onSelected: (_) => setState(() => _type = type),
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.xl),
              RxTextField(
                controller: _labelController,
                label: 'Label',
                hint: 'Home / Work / Gym',
                validator: Validators.name,
              ),
              const SizedBox(height: AppSpacing.lg),
              RxTextField(
                controller: _placeNameController,
                label: 'Place name',
                hint: 'Building or landmark name',
              ),
              const SizedBox(height: AppSpacing.lg),
              RxTextField(
                controller: _addressController,
                label: 'Full address',
                hint: 'Street, area, city',
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Please enter an address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.xl),
              OutlinedButton.icon(
                onPressed: _searchPlace,
                icon: const Icon(Icons.search_rounded),
                label: const Text('Search with Google Places'),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: _pickOnMap,
                icon: const Icon(Icons.map_outlined),
                label: const Text('Pick location on map'),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                _coordinates == null
                    ? 'No coordinates selected yet'
                    : 'Lat ${_coordinates!.latitude.toStringAsFixed(5)}, '
                        'Lng ${_coordinates!.longitude.toStringAsFixed(5)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.massive),
              RxPrimaryButton(
                label:
                    widget.existing == null ? 'Save address' : 'Update address',
                isLoading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
