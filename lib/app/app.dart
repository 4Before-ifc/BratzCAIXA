import 'package:bratzcaixa/app/theme.dart';
import 'package:bratzcaixa/features/session/session_bloc.dart';
import 'package:bratzcaixa/screens/clients_screen.dart';
import 'package:bratzcaixa/screens/finances_screen.dart';
import 'package:bratzcaixa/screens/home_screen.dart';
import 'package:bratzcaixa/screens/login_screen.dart';
import 'package:bratzcaixa/screens/products_screen.dart';
import 'package:bratzcaixa/screens/settings_screen.dart';
import 'package:bratzcaixa/screens/system_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Raiz do app. Espera um [SessionBloc] e os repositórios acima dela.
class BratzApp extends StatefulWidget {
  const BratzApp({super.key});

  @override
  State<BratzApp> createState() => _BratzAppState();
}

class _BratzAppState extends State<BratzApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  void _goTo(String route) =>
      _navigatorKey.currentState?.pushNamedAndRemoveUntil(route, (_) => false);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Bratz',
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: ThemeMode.light,
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/dashboard': (context) => const DashboardPage(),
        '/clients': (context) => const ClientsScreen(),
        '/finances': (context) => const FinancesScreen(),
        '/products': (context) => const ProductsScreen(),
        '/settings': (context) => const SettingsScreen(),
        '/system': (context) => const SystemScreen(),
      },
      builder:
          (context, child) => BlocListener<SessionBloc, SessionState>(
            listenWhen:
                (previous, current) =>
                    current.status == SessionStatus.authenticated &&
                        previous.status != SessionStatus.authenticated ||
                    current.status == SessionStatus.unauthenticated &&
                        previous.status == SessionStatus.authenticated,
            listener: (context, state) {
              if (state.status == SessionStatus.authenticated) {
                _goTo('/dashboard');
              } else {
                _goTo('/login');
              }
            },
            child: child!,
          ),
    );
  }
}
