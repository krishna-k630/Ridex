enum CancellationReason {
  driverTooLong,
  bookedByMistake,
  changedPlan,
  incorrectPickup,
  other,
}

extension CancellationReasonX on CancellationReason {
  String get label => switch (this) {
        CancellationReason.driverTooLong => 'Driver taking too long',
        CancellationReason.bookedByMistake => 'Booked by mistake',
        CancellationReason.changedPlan => 'Changed travel plan',
        CancellationReason.incorrectPickup => 'Incorrect pickup location',
        CancellationReason.other => 'Other reason',
      };
}
