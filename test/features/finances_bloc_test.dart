import 'package:bloc_test/bloc_test.dart';
import 'package:bratzcaixa/core/api_client.dart';
import 'package:bratzcaixa/data/models/sale.dart';
import 'package:bratzcaixa/data/repositories/sales_repository.dart';
import 'package:bratzcaixa/features/finances/finances_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSalesRepository extends Mock implements SalesRepository {}

void main() {
  final venda = Sale(
    id: 'v1',
    sellTime: DateTime.utc(2026, 12, 20, 10),
    totalCents: 3157,
    paymentMethod: 'Pix',
  );

  late MockSalesRepository repo;

  setUp(() => repo = MockSalesRepository());

  blocTest<FinancesBloc, FinancesState>(
    'FinancesLoaded chama mine com o caixa da sessão',
    setUp:
        () => when(() => repo.mine('CX001')).thenAnswer((_) async => [venda]),
    build: () => FinancesBloc(repo, 'CX001'),
    act: (bloc) => bloc.add(const FinancesLoaded()),
    expect:
        () => [
          const FinancesState(status: LoadStatus.loading),
          FinancesState(status: LoadStatus.success, sales: [venda]),
        ],
    verify: (_) => verify(() => repo.mine('CX001')).called(1),
  );

  blocTest<FinancesBloc, FinancesState>(
    'erro mantém a lista anterior e mostra a mensagem',
    setUp:
        () => when(
          () => repo.mine(any()),
        ).thenThrow(const ApiException(403, 'Acesso negado.')),
    build: () => FinancesBloc(repo, 'CX001'),
    seed: () => FinancesState(status: LoadStatus.success, sales: [venda]),
    act: (bloc) => bloc.add(const FinancesLoaded()),
    expect:
        () => [
          FinancesState(status: LoadStatus.loading, sales: [venda]),
          FinancesState(
            status: LoadStatus.failure,
            sales: [venda],
            message: const FeedbackMessage.error('Acesso negado.'),
          ),
        ],
  );

  blocTest<FinancesBloc, FinancesState>(
    'sem número de caixa não chama a API',
    build: () => FinancesBloc(repo, ''),
    act: (bloc) => bloc.add(const FinancesLoaded()),
    expect:
        () => [
          const FinancesState(
            status: LoadStatus.failure,
            message: FeedbackMessage.error(
              'Número de registro do caixa não encontrado.',
            ),
          ),
        ],
    verify: (_) => verifyNever(() => repo.mine(any())),
  );
}
