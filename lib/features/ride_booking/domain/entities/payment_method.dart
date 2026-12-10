enum PaymentMethod {
  cash,
  upi,
  wallet,
  online,
}

extension PaymentMethodX on PaymentMethod {
  String get label => switch (this) {
        PaymentMethod.cash => 'Cash',
        PaymentMethod.upi => 'UPI',
        PaymentMethod.wallet => 'RideX Wallet',
        PaymentMethod.online => 'Online payment',
      };

  String get subtitle => switch (this) {
        PaymentMethod.cash => 'Pay the captain after the ride',
        PaymentMethod.upi => 'Simulated UPI — no real charge',
        PaymentMethod.wallet => 'Demo wallet balance',
        PaymentMethod.online => 'Card / netbanking (demo only)',
      };
}
