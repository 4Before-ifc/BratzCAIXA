import 'package:bratzcaixa/app/app.dart';
import 'package:bratzcaixa/core/api_client.dart';
import 'package:bratzcaixa/core/config.dart';
import 'package:bratzcaixa/data/repositories/auth_repository.dart';
import 'package:bratzcaixa/data/repositories/client_repository.dart';
import 'package:bratzcaixa/data/repositories/product_repository.dart';
import 'package:bratzcaixa/data/repositories/sales_repository.dart';
import 'package:bratzcaixa/data/repositories/settings_repository.dart';
import 'package:bratzcaixa/data/repositories/stock_repository.dart';
import 'package:bratzcaixa/features/session/session_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = SettingsRepository(await SharedPreferences.getInstance());
  final api = ApiClient(httpClient: http.Client(), baseUrl: kApiBaseUrl);
  final auth = AuthRepository(api);

  runApp(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: api),
        RepositoryProvider.value(value: auth),
        RepositoryProvider(create: (_) => ProductRepository(api)),
        RepositoryProvider(create: (_) => ClientRepository(api)),
        RepositoryProvider(create: (_) => StockRepository(api)),
        RepositoryProvider(create: (_) => SalesRepository(api)),
        RepositoryProvider.value(value: settings),
      ],
      child: BlocProvider(
        create: (_) => SessionBloc(auth, api),
        child: const BratzApp(),
      ),
    ),
  );
}
