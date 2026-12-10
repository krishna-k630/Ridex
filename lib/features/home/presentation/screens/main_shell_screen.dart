import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/rx_bottom_nav.dart';
import '../../../profile/presentation/screens/account_placeholder_screen.dart';
import '../../../ride_history/presentation/screens/my_rides_placeholder_screen.dart';
import '../../../wallet/presentation/screens/wallet_placeholder_screen.dart';
import '../bloc/home_bloc.dart';
import 'home_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _index = 0;

  static const List<RxBottomNavItem> _items = [
    RxBottomNavItem(
      label: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    RxBottomNavItem(
      label: 'My Rides',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
    ),
    RxBottomNavItem(
      label: 'Wallet',
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet_rounded,
    ),
    RxBottomNavItem(
      label: 'Account',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final HomeBloc homeBloc = context.read<HomeBloc>();
      if (homeBloc.state.status == HomeStatus.initial) {
        homeBloc.add(const HomeStarted());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          MyRidesPlaceholderScreen(),
          WalletPlaceholderScreen(),
          AccountPlaceholderScreen(),
        ],
      ),
      bottomNavigationBar: RxBottomNav(
        currentIndex: _index,
        items: _items,
        onTap: (value) => setState(() => _index = value),
      ),
    );
  }
}
