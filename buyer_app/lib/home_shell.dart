import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'account_screen.dart';
import 'basket_screen.dart';
import 'basket_store.dart';
import 'browse_screen.dart';
import 'requests_screen.dart';

// Which tab is open. Other screens change it, for example after sending a request.
final ValueNotifier<int> homeTab = ValueNotifier<int>(0);

// Increase this number to make the Requests tab reload its list (after sending a request, for example).
final ValueNotifier<int> requestsRefresh = ValueNotifier<int>(0);

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: homeTab,
      builder: (context, index, _) {
        return Scaffold(
          body: IndexedStack(
            index: index,
            children: const [
              BrowseScreen(),
              BasketScreen(),
              RequestsScreen(),
              AccountScreen(),
            ],
          ),
          bottomNavigationBar: ListenableBuilder(
            listenable: basket,
            builder: (context, _) => NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (i) => homeTab.value = i,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  selectedIcon: Icon(Icons.grid_view_rounded),
                  label: 'Browse',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: basket.count > 0,
                    label: Text('${basket.count}'),
                    child: const Icon(Icons.shopping_bag_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: basket.count > 0,
                    label: Text('${basket.count}'),
                    child: const Icon(Icons.shopping_bag),
                  ),
                  label: 'Basket',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long),
                  label: 'Requests',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Account',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
