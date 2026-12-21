import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:bratzcaixa/data/models/client.dart';
import 'package:bratzcaixa/data/repositories/client_repository.dart';
import 'package:bratzcaixa/features/shared/feedback_message.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:bratzcaixa/features/shared/feedback_message.dart';

// ---------------------------------------------------------------- eventos

sealed class ClientsEvent extends Equatable {
  const ClientsEvent();

  @override
  List<Object?> get props => [];
}

final class ClientsLoaded extends ClientsEvent {
  const ClientsLoaded([this.query = '']);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class ClientCreated extends ClientsEvent {
  const ClientCreated(this.draft);

  final ClientDraft draft;

  @override
  List<Object?> get props => [draft];
}

final class ClientDeleted extends ClientsEvent {
  const ClientDeleted(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}

final class ClientSelected extends ClientsEvent {
  const ClientSelected(this.id);

  final int? id;

  @override
  List<Object?> get props => [id];
}

final class ClientsMessageShown extends ClientsEvent {
  const ClientsMessageShown();
}

// ----------------------------------------------------------------- estado

class ClientsState extends Equatable {
  const ClientsState({
    this.status = LoadStatus.initial,
    this.clients = const [],
    this.selectedId,
    this.message,
    this.query = '',
  });

  final LoadStatus status;
  final List<Client> clients;
  final int? selectedId;
  final FeedbackMessage? message;

  /// Última consulta usada, para recarregar depois de criar ou remover.
  final String query;

  Client? get selected {
    for (final client in clients) {
      if (client.id == selectedId) return client;
    }
    return null;
  }

  ClientsState copyWith({
    LoadStatus? status,
    List<Client>? clients,
    int? Function()? selectedId,
    FeedbackMessage? Function()? message,
    String? query,
  }) {
    return ClientsState(
      status: status ?? this.status,
      clients: clients ?? this.clients,
      selectedId: selectedId != null ? selectedId() : this.selectedId,
      message: message != null ? message() : this.message,
      query: query ?? this.query,
    );
  }

  @override
  List<Object?> get props => [status, clients, selectedId, message, query];
}

// ------------------------------------------------------------------- bloc

class ClientsBloc extends Bloc<ClientsEvent, ClientsState> {
  ClientsBloc(this._repository) : super(const ClientsState()) {
    on<ClientsLoaded>(
      (event, emit) => _load(event.query, emit),
      transformer: restartable(),
    );
    on<ClientCreated>(_onCreated);
    on<ClientDeleted>(_onDeleted);
    on<ClientSelected>(
      (event, emit) => emit(state.copyWith(selectedId: () => event.id)),
    );
    on<ClientsMessageShown>(_onMessageShown);
  }

  final ClientRepository _repository;

  Future<void> _load(String query, Emitter<ClientsState> emit) async {
    emit(
      state.copyWith(
        status: LoadStatus.loading,
        selectedId: () => null,
        query: query,
      ),
    );
    try {
      final clients = await _repository.search(query);
      emit(state.copyWith(status: LoadStatus.success, clients: clients));
    } catch (e) {
      emit(
        state.copyWith(
          status: LoadStatus.failure,
          message: () => FeedbackMessage.error(errorText(e)),
        ),
      );
    }
  }

  Future<void> _onCreated(
    ClientCreated event,
    Emitter<ClientsState> emit,
  ) async {
    try {
      await _repository.create(event.draft);
    } catch (e) {
      emit(state.copyWith(message: () => FeedbackMessage.error(errorText(e))));
      return;
    }
    emit(
      state.copyWith(
        message:
            () => const FeedbackMessage.success('Cliente criado com sucesso!'),
      ),
    );
    await _load(state.query, emit);
  }

  Future<void> _onDeleted(
    ClientDeleted event,
    Emitter<ClientsState> emit,
  ) async {
    try {
      await _repository.delete(event.id);
    } catch (e) {
      emit(state.copyWith(message: () => FeedbackMessage.error(errorText(e))));
      return;
    }
    emit(
      state.copyWith(
        message:
            () =>
                const FeedbackMessage.success('Cliente removido com sucesso!'),
      ),
    );
    await _load(state.query, emit);
  }

  /// A falha de carregamento continua visível no lugar da lista até a
  /// próxima consulta; os demais avisos somem depois de exibidos.
  void _onMessageShown(ClientsMessageShown event, Emitter<ClientsState> emit) {
    if (state.status == LoadStatus.failure) return;
    emit(state.copyWith(message: () => null));
  }
}
