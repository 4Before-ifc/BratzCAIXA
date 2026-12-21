import 'package:bratzcaixa/data/models/sale.dart';
import 'package:bratzcaixa/data/repositories/sales_repository.dart';
import 'package:bratzcaixa/features/shared/feedback_message.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:bratzcaixa/features/shared/feedback_message.dart';

sealed class FinancesEvent extends Equatable {
  const FinancesEvent();

  @override
  List<Object?> get props => [];
}

final class FinancesLoaded extends FinancesEvent {
  const FinancesLoaded();
}

class FinancesState extends Equatable {
  const FinancesState({
    this.status = LoadStatus.initial,
    this.sales = const [],
    this.message,
  });

  final LoadStatus status;
  final List<Sale> sales;
  final FeedbackMessage? message;

  @override
  List<Object?> get props => [status, sales, message];
}

/// Vendas do caixa logado ([registerNumber] vem da sessão).
class FinancesBloc extends Bloc<FinancesEvent, FinancesState> {
  FinancesBloc(this._repository, this._registerNumber)
    : super(const FinancesState()) {
    on<FinancesLoaded>(_onLoaded);
  }

  static const String missingRegister =
      'Número de registro do caixa não encontrado.';

  final SalesRepository _repository;
  final String _registerNumber;

  Future<void> _onLoaded(
    FinancesLoaded event,
    Emitter<FinancesState> emit,
  ) async {
    if (_registerNumber.isEmpty) {
      emit(
        FinancesState(
          status: LoadStatus.failure,
          sales: state.sales,
          message: const FeedbackMessage.error(missingRegister),
        ),
      );
      return;
    }
    emit(FinancesState(status: LoadStatus.loading, sales: state.sales));
    try {
      final sales = await _repository.mine(_registerNumber);
      emit(FinancesState(status: LoadStatus.success, sales: sales));
    } catch (e) {
      emit(
        FinancesState(
          status: LoadStatus.failure,
          sales: state.sales,
          message: FeedbackMessage.error(errorText(e)),
        ),
      );
    }
  }
}
