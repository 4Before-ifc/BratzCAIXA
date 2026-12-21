import 'package:bloc_test/bloc_test.dart';
import 'package:bratzcaixa/core/api_client.dart';
import 'package:bratzcaixa/data/models/client.dart';
import 'package:bratzcaixa/data/repositories/client_repository.dart';
import 'package:bratzcaixa/features/clients/clients_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockClientRepository extends Mock implements ClientRepository {}

void main() {
  const ana = Client(id: 1, cpf: '11111111111', name: 'Ana');
  const bia = Client(id: 2, cpf: '22222222222', name: 'Bia');
  const draft = ClientDraft(
    cpf: '33333333333',
    name: 'Caio',
    discounts: {'geral': 5.0},
  );

  late MockClientRepository repo;

  setUpAll(() => registerFallbackValue(draft));
  setUp(() => repo = MockClientRepository());

  ClientsBloc build() => ClientsBloc(repo);

  blocTest<ClientsBloc, ClientsState>(
    'ClientsLoaded traz a lista do repositório',
    setUp: () => when(() => repo.search('an')).thenAnswer((_) async => [ana]),
    build: build,
    seed: () => const ClientsState(selectedId: 2),
    act: (bloc) => bloc.add(const ClientsLoaded('an')),
    expect:
        () => [
          const ClientsState(status: LoadStatus.loading, query: 'an'),
          const ClientsState(
            status: LoadStatus.success,
            clients: [ana],
            query: 'an',
          ),
        ],
  );

  blocTest<ClientsBloc, ClientsState>(
    'erro ao carregar mantém a lista anterior e mostra a mensagem',
    setUp:
        () => when(
          () => repo.search(any()),
        ).thenThrow(const ApiException(0, ApiException.networkMessage)),
    build: build,
    seed: () => const ClientsState(status: LoadStatus.success, clients: [ana]),
    act: (bloc) => bloc.add(const ClientsLoaded('')),
    expect:
        () => [
          const ClientsState(status: LoadStatus.loading, clients: [ana]),
          const ClientsState(
            status: LoadStatus.failure,
            clients: [ana],
            message: FeedbackMessage.error(ApiException.networkMessage),
          ),
        ],
  );

  blocTest<ClientsBloc, ClientsState>(
    'criar recarrega com a última consulta',
    setUp: () {
      when(() => repo.create(any())).thenAnswer((_) async {});
      when(() => repo.search('bi')).thenAnswer((_) async => [bia]);
    },
    build: build,
    seed:
        () => const ClientsState(
          status: LoadStatus.success,
          clients: [ana],
          query: 'bi',
        ),
    act: (bloc) => bloc.add(const ClientCreated(draft)),
    verify: (bloc) {
      verify(() => repo.create(draft)).called(1);
      verify(() => repo.search('bi')).called(1);
      expect(bloc.state.clients, [bia]);
      expect(
        bloc.state.message,
        const FeedbackMessage.success('Cliente criado com sucesso!'),
      );
    },
  );

  blocTest<ClientsBloc, ClientsState>(
    'erro ao criar mostra a mensagem da API e não recarrega',
    setUp:
        () => when(
          () => repo.create(any()),
        ).thenThrow(const ApiException(409, 'CPF já cadastrado.')),
    build: build,
    seed: () => const ClientsState(status: LoadStatus.success, clients: [ana]),
    act: (bloc) => bloc.add(const ClientCreated(draft)),
    expect:
        () => [
          const ClientsState(
            status: LoadStatus.success,
            clients: [ana],
            message: FeedbackMessage.error('CPF já cadastrado.'),
          ),
        ],
    verify: (_) => verifyNever(() => repo.search(any())),
  );

  blocTest<ClientsBloc, ClientsState>(
    'remover recarrega a lista',
    setUp: () {
      when(() => repo.delete(1)).thenAnswer((_) async {});
      when(() => repo.search('')).thenAnswer((_) async => [bia]);
    },
    build: build,
    seed:
        () => const ClientsState(
          status: LoadStatus.success,
          clients: [ana, bia],
          selectedId: 1,
        ),
    act: (bloc) => bloc.add(const ClientDeleted(1)),
    verify: (bloc) {
      verify(() => repo.delete(1)).called(1);
      expect(bloc.state.clients, [bia]);
      expect(bloc.state.selectedId, isNull);
      expect(
        bloc.state.message,
        const FeedbackMessage.success('Cliente removido com sucesso!'),
      );
    },
  );

  blocTest<ClientsBloc, ClientsState>(
    'erro ao remover mostra a mensagem',
    setUp:
        () => when(
          () => repo.delete(1),
        ).thenThrow(const ApiException(403, 'Acesso negado.')),
    build: build,
    seed:
        () => const ClientsState(
          status: LoadStatus.success,
          clients: [ana],
          selectedId: 1,
        ),
    act: (bloc) => bloc.add(const ClientDeleted(1)),
    verify: (bloc) {
      expect(bloc.state.clients, [ana]);
      expect(bloc.state.message, const FeedbackMessage.error('Acesso negado.'));
    },
  );

  blocTest<ClientsBloc, ClientsState>(
    'selecionar e desmarcar',
    build: build,
    act:
        (bloc) =>
            bloc
              ..add(const ClientSelected(2))
              ..add(const ClientSelected(null)),
    expect: () => [const ClientsState(selectedId: 2), const ClientsState()],
  );

  blocTest<ClientsBloc, ClientsState>(
    'mensagem exibida é limpa',
    build: build,
    seed: () => const ClientsState(message: FeedbackMessage.success('ok')),
    act: (bloc) => bloc.add(const ClientsMessageShown()),
    expect: () => [const ClientsState()],
  );

  blocTest<ClientsBloc, ClientsState>(
    'mensagem de falha ao carregar continua na tela depois de exibida',
    build: build,
    seed:
        () => const ClientsState(
          status: LoadStatus.failure,
          message: FeedbackMessage.error('Falha.'),
        ),
    act: (bloc) => bloc.add(const ClientsMessageShown()),
    expect: () => <ClientsState>[],
  );
}
