import 'package:bratzcaixa/components/header.dart';
import 'package:bratzcaixa/core/money.dart';
import 'package:bratzcaixa/data/models/sale.dart';
import 'package:bratzcaixa/data/repositories/sales_repository.dart';
import 'package:bratzcaixa/features/finances/finances_bloc.dart';
import 'package:bratzcaixa/features/session/session_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Rota `/finances`: cria o [FinancesBloc] com o caixa da sessão.
class FinancesScreen extends StatelessWidget {
  const FinancesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create:
          (context) => FinancesBloc(
            context.read<SalesRepository>(),
            context.read<SessionBloc>().state.session?.registerNumber ?? '',
          )..add(const FinancesLoaded()),
      child: const Scaffold(
        body: SafeArea(
          child: Column(
            children: [HeaderBar(), Expanded(child: FinancesPageBody())],
          ),
        ),
      ),
    );
  }
}

class FinancesPageBody extends StatefulWidget {
  const FinancesPageBody({super.key});

  @override
  State<FinancesPageBody> createState() => _FinancesPageBodyState();
}

class _FinancesPageBodyState extends State<FinancesPageBody> {
  final TextEditingController _dateController = TextEditingController();

  /// Filtro de data: estado visual da tela, aplicado sobre a lista do bloc.
  DateTime? _selectedDate;

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  List<Sale> _applyFilter(List<Sale> sales) {
    final date = _selectedDate;
    if (date == null) return sales;
    return sales.where((sale) {
      final saleDate = sale.sellTime;
      return saleDate.year == date.year &&
          saleDate.month == date.month &&
          saleDate.day == date.day;
    }).toList();
  }

  void _clearFilter() {
    _dateController.clear();
    setState(() => _selectedDate = null);
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final result = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: now,
    );
    if (result != null && mounted) {
      _dateController.text = DateFormat('dd/MM/yyyy').format(result);
      setState(() => _selectedDate = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2B2B2B), Color(0xFF1F1F1F)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            _buildTitleBar(),
            const SizedBox(height: 16),
            _buildFilters(),
            const SizedBox(height: 16),
            Expanded(
              child: BlocBuilder<FinancesBloc, FinancesState>(
                builder: (context, state) => _buildTableArea(state),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleBar() {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xFF2ECC40),
        borderRadius: BorderRadius.circular(6),
      ),
      alignment: Alignment.center,
      child: const Text(
        'MINHAS VENDAS (ÚLTIMOS 7 DIAS)',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 18,
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Row(
      children: [
        SizedBox(
          width: 180,
          child: TextField(
            controller: _dateController,
            decoration: InputDecoration(
              hintText: 'Filtrar por data',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              suffixIcon: const Icon(Icons.calendar_today),
            ),
            readOnly: true,
            onTap: () => _pickDate(context),
          ),
        ),
        const SizedBox(width: 16),
        ElevatedButton(
          onPressed: _clearFilter,
          child: const Text('Limpar Filtro'),
        ),
      ],
    );
  }

  Widget _buildTableArea(FinancesState state) {
    if (state.status == LoadStatus.loading ||
        state.status == LoadStatus.initial) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.status == LoadStatus.failure) {
      return Center(
        child: Text(
          state.message?.text ?? '',
          style: const TextStyle(color: Colors.red),
        ),
      );
    }
    final filteredSales = _applyFilter(state.sales);
    if (filteredSales.isEmpty) {
      return const Center(
        child: Text(
          'Nenhuma venda encontrada.',
          style: TextStyle(color: Colors.white),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(240),
        borderRadius: BorderRadius.circular(6),
      ),
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Data/Hora')),
          DataColumn(label: Text('ID da Venda')),
          DataColumn(label: Text('Total (R\$)')),
          DataColumn(label: Text('Pagamento')),
        ],
        rows:
            filteredSales.map((sale) {
              final saleTime = sale.sellTime;

              final saleId = sale.id;
              final displayText =
                  saleId.length <= 8 ? saleId : '#${saleId.substring(0, 8)}...';

              return DataRow(
                cells: [
                  DataCell(Text(DateFormat('dd/MM/yy HH:mm').format(saleTime))),
                  DataCell(Tooltip(message: saleId, child: Text(displayText))),
                  DataCell(Text(formatDecimal(sale.totalCents))),
                  DataCell(Text(sale.paymentMethod)),
                ],
              );
            }).toList(),
      ),
    );
  }
}
