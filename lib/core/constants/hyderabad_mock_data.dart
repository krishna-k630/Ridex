import '../../features/home/domain/entities/nearby_vehicle.dart';
import '../../features/home/domain/entities/promo_offer.dart';
import '../../features/home/domain/entities/vehicle_category.dart';
import '../../shared/models/lat_lng.dart';
import '../../shared/models/place_location.dart';

/// Realistic Hyderabad sample data for demos (mock only).
abstract final class HyderabadMockData {
  static const LatLng cityCenter = LatLng(17.4401, 78.4489); // Ameerpet area

  static const PlaceLocation srNagar = PlaceLocation(
    id: 'hyd_sr_nagar',
    name: 'SR Nagar',
    address: 'Sanjeeva Reddy Nagar, Hyderabad, Telangana 500038',
    coordinates: LatLng(17.4432, 78.4443),
    subtitle: 'Popular pickup zone',
  );

  static const PlaceLocation ameerpet = PlaceLocation(
    id: 'hyd_ameerpet',
    name: 'Ameerpet Metro',
    address: 'Ameerpet Metro Station, Hyderabad 500016',
    coordinates: LatLng(17.4375, 78.4483),
    subtitle: 'Metro connectivity',
  );

  static const PlaceLocation madhapur = PlaceLocation(
    id: 'hyd_madhapur',
    name: 'Madhapur',
    address: 'Madhapur Main Road, Hyderabad 500081',
    coordinates: LatLng(17.4483, 78.3915),
    subtitle: 'IT corridor',
  );

  static const PlaceLocation hitechCity = PlaceLocation(
    id: 'hyd_hitech',
    name: 'Hitech City',
    address: 'HITEC City, Madhapur, Hyderabad 500081',
    coordinates: LatLng(17.4435, 78.3772),
    subtitle: 'Cyber Towers area',
  );

  static const PlaceLocation gachibowli = PlaceLocation(
    id: 'hyd_gachibowli',
    name: 'Gachibowli',
    address: 'Gachibowli, Hyderabad 500032',
    coordinates: LatLng(17.4401, 78.3489),
    subtitle: 'Financial District approach',
  );

  static const PlaceLocation jubileeHills = PlaceLocation(
    id: 'hyd_jubilee',
    name: 'Jubilee Hills Check Post',
    address: 'Road No. 36, Jubilee Hills, Hyderabad 500033',
    coordinates: LatLng(17.4326, 78.4071),
  );

  static const PlaceLocation banjaraHills = PlaceLocation(
    id: 'hyd_banjara',
    name: 'Banjara Hills',
    address: 'Road No. 12, Banjara Hills, Hyderabad 500034',
    coordinates: LatLng(17.4145, 78.4432),
  );

  static const PlaceLocation kukatpally = PlaceLocation(
    id: 'hyd_kphb',
    name: 'KPHB Colony',
    address: 'Kukatpally Housing Board Colony, Hyderabad 500072',
    coordinates: LatLng(17.4932, 78.3996),
  );

  static const PlaceLocation secunderabad = PlaceLocation(
    id: 'hyd_secbad',
    name: 'Secunderabad Railway Station',
    address: 'Rathifile, Secunderabad, Hyderabad 500003',
    coordinates: LatLng(17.4337, 78.5015),
  );

  static const PlaceLocation charminar = PlaceLocation(
    id: 'hyd_charminar',
    name: 'Charminar',
    address: 'Charminar Rd, Hyderabad 500002',
    coordinates: LatLng(17.3616, 78.4747),
  );

  static const PlaceLocation airport = PlaceLocation(
    id: 'hyd_rgia',
    name: 'Rajiv Gandhi Intl Airport',
    address: 'Shamshabad, Hyderabad 500409',
    coordinates: LatLng(17.2403, 78.4294),
    subtitle: 'RGIA Terminal',
  );

  static const PlaceLocation currentDefault = PlaceLocation(
    id: 'hyd_current',
    name: 'SR Nagar Cross Roads',
    address: 'Near More Super Market, SR Nagar, Hyderabad 500038',
    coordinates: LatLng(17.4440, 78.4455),
    subtitle: 'Current location (simulated)',
  );

  static const List<PlaceLocation> searchablePlaces = [
    srNagar,
    ameerpet,
    madhapur,
    hitechCity,
    gachibowli,
    jubileeHills,
    banjaraHills,
    kukatpally,
    secunderabad,
    charminar,
    airport,
    PlaceLocation(
      id: 'hyd_inorbit',
      name: 'Inorbit Mall',
      address: 'Mindspace Junction, Madhapur, Hyderabad 500081',
      coordinates: LatLng(17.4344, 78.3867),
    ),
    PlaceLocation(
      id: 'hyd_forum',
      name: 'Forum Sujana Mall',
      address: 'Kukatpally, Hyderabad 500072',
      coordinates: LatLng(17.4849, 78.3892),
    ),
    PlaceLocation(
      id: 'hyd_raidurg',
      name: 'Raidurg Metro',
      address: 'Raidurg, Hyderabad 500081',
      coordinates: LatLng(17.4194, 78.3489),
    ),
    PlaceLocation(
      id: 'hyd_kondapur',
      name: 'Kondapur',
      address: 'Kondapur Main Road, Hyderabad 500084',
      coordinates: LatLng(17.4647, 78.3662),
    ),
  ];

  static const List<VehicleCategory> categories = [
    VehicleCategory(
      id: 'bike',
      name: 'Bike',
      description: 'Quick solo rides across the city',
      etaMinutes: 2,
      capacity: 1,
      startingFareInr: 29,
      type: VehicleType.bike,
    ),
    VehicleCategory(
      id: 'auto',
      name: 'Auto',
      description: 'Affordable 3-wheeler for short trips',
      etaMinutes: 3,
      capacity: 3,
      startingFareInr: 49,
      type: VehicleType.auto,
    ),
    VehicleCategory(
      id: 'cab',
      name: 'Cab',
      description: 'AC cabs for comfortable travel',
      etaMinutes: 4,
      capacity: 4,
      startingFareInr: 99,
      type: VehicleType.miniCab,
    ),
  ];

  static const List<NearbyVehicle> nearbyVehicles = [
    NearbyVehicle(
      id: 'nv_bike_1',
      type: VehicleType.bike,
      coordinates: LatLng(17.4452, 78.4471),
      headingDegrees: 45,
    ),
    NearbyVehicle(
      id: 'nv_bike_2',
      type: VehicleType.bike,
      coordinates: LatLng(17.4421, 78.4420),
      headingDegrees: 210,
    ),
    NearbyVehicle(
      id: 'nv_auto_1',
      type: VehicleType.auto,
      coordinates: LatLng(17.4460, 78.4438),
      headingDegrees: 90,
    ),
    NearbyVehicle(
      id: 'nv_auto_2',
      type: VehicleType.auto,
      coordinates: LatLng(17.4410, 78.4488),
      headingDegrees: 320,
    ),
    NearbyVehicle(
      id: 'nv_cab_1',
      type: VehicleType.miniCab,
      coordinates: LatLng(17.4475, 78.4460),
      headingDegrees: 15,
    ),
    NearbyVehicle(
      id: 'nv_cab_2',
      type: VehicleType.sedan,
      coordinates: LatLng(17.4405, 78.4412),
      headingDegrees: 180,
    ),
  ];

  static const List<PromoOffer> offers = [
    PromoOffer(
      id: 'offer_first',
      title: 'First ride free up to ₹50',
      subtitle: 'Use code RIDEX50 on your next booking',
      code: 'RIDEX50',
      accentColorValue: 0xFF5B4BFF,
    ),
    PromoOffer(
      id: 'offer_bike',
      title: 'Flat ₹20 off on Bike',
      subtitle: 'Valid till midnight across Hyderabad',
      code: 'BIKE20',
      accentColorValue: 0xFFFFB020,
    ),
    PromoOffer(
      id: 'offer_rain',
      title: 'Rain assured rides',
      subtitle: 'Priority captains when it pours',
      code: 'RAINREADY',
      accentColorValue: 0xFF12B76A,
    ),
  ];

  /// Simple curved mock route between two points (Hyderabad demo).
  static List<LatLng> mockRoute(LatLng from, LatLng to) {
    final LatLng mid1 = LatLng(
      from.latitude + (to.latitude - from.latitude) * 0.33 + 0.004,
      from.longitude + (to.longitude - from.longitude) * 0.33 - 0.003,
    );
    final LatLng mid2 = LatLng(
      from.latitude + (to.latitude - from.latitude) * 0.66 - 0.003,
      from.longitude + (to.longitude - from.longitude) * 0.66 + 0.004,
    );
    return [from, mid1, mid2, to];
  }
}
