import 'package:bratzcaixa/data/repositories/client_repository.dart';
import 'package:flutter/material.dart';

/// Diálogo "Novo Cliente". Fecha devolvendo o [ClientDraft] preenchido, ou
/// `null` quando o operador cancela.
class CreateClientDialog extends StatefulWidget {
  const CreateClientDialog({super.key});

  @override
  State<CreateClientDialog> createState() => _CreateClientDialogState();
}

class _CreateClientDialogState extends State<CreateClientDialog> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _cpf = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _notes = TextEditingController();
  final TextEditingController _category = TextEditingController();
  final TextEditingController _percentage = TextEditingController();

  /// Descontos já adicionados (categoria em minúsculas, sem espaços nas pontas).
  final Map<String, double> _discounts = {};
  String? _categoryError;
  String? _percentageError;

  @override
  void dispose() {
    _name.dispose();
    _cpf.dispose();
    _phone.dispose();
    _notes.dispose();
    _category.dispose();
    _percentage.dispose();
    super.dispose();
  }

  bool get _hasPendingPair =>
      _category.text.trim().isNotEmpty || _percentage.text.trim().isNotEmpty;

  /// Valida o par digitado e o põe na lista (categoria repetida substitui o
  /// percentual anterior). Devolve `false` e mostra o erro nos campos se
  /// o par for inválido.
  bool _addPendingPair() {
    final category = _category.text.trim().toLowerCase();
    final percentage = double.tryParse(
      _percentage.text.trim().replaceAll(',', '.'),
    );
    final categoryError = category.isEmpty ? 'Informe a categoria' : null;
    final percentageError =
        percentage == null ||
                !percentage.isFinite ||
                percentage < 0 ||
                percentage > 100
            ? 'Informe um número de 0 a 100'
            : null;
    if (categoryError != null || percentageError != null) {
      setState(() {
        _categoryError = categoryError;
        _percentageError = percentageError;
      });
      return false;
    }
    setState(() {
      _discounts[category] = percentage!;
      _categoryError = null;
      _percentageError = null;
      _category.clear();
      _percentage.clear();
    });
    return true;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _save() {
    final cpf = _cpf.text.replaceAll(RegExp(r'[.-]'), '');
    if (_name.text.isEmpty || cpf.isEmpty) {
      _showMessage('Nome e CPF são obrigatórios.');
      return;
    }
    if (cpf.length != 11) {
      _showMessage('O CPF deve conter exatamente 11 dígitos.');
      return;
    }
    // Par digitado e ainda não adicionado: entra junto; se for inválido, o
    // erro aparece nos campos e nada é enviado.
    if (_hasPendingPair && !_addPendingPair()) return;
    final phone = _phone.text;
    final notes = _notes.text;
    Navigator.of(context).pop(
      ClientDraft(
        name: _name.text,
        cpf: _cpf.text,
        phone: phone.isEmpty ? null : phone,
        notes: notes.isEmpty ? null : notes,
        discounts: Map.of(_discounts),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Novo Cliente'),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: ListBody(
            children: <Widget>[
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nome*'),
              ),
              TextField(
                controller: _cpf,
                decoration: const InputDecoration(labelText: 'CPF*'),
              ),
              TextField(
                controller: _phone,
                decoration: const InputDecoration(
                  labelText: 'Telefone (Opcional)',
                ),
              ),
              TextField(
                controller: _notes,
                decoration: const InputDecoration(
                  labelText: 'Observações (Opcional)',
                ),
              ),
              const Divider(height: 30),
              const Text(
                'Gerenciar Descontos',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _category,
                      decoration: InputDecoration(
                        labelText: 'Categoria (ex: geral)',
                        errorText: _categoryError,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _percentage,
                      decoration: InputDecoration(
                        labelText: 'Porcentagem %',
                        errorText: _percentageError,
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Adicionar desconto',
                    icon: const Icon(Icons.add_circle, color: Colors.green),
                    onPressed: _addPendingPair,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8.0,
                runSpacing: 4.0,
                children: [
                  for (final entry in _discounts.entries)
                    Chip(
                      key: ValueKey('desconto-${entry.key}'),
                      label: Text(
                        '${entry.key}: ${_formatPercent(entry.value)}%',
                      ),
                      onDeleted:
                          () => setState(() => _discounts.remove(entry.key)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          child: const Text('Cancelar'),
          onPressed: () => Navigator.of(context).pop(),
        ),
        ElevatedButton(onPressed: _save, child: const Text('Salvar')),
      ],
    );
  }
}

/// `10.0` vira `10`; `12.5` continua `12.5`.
String _formatPercent(double value) =>
    value == value.truncateToDouble() ? value.toInt().toString() : '$value';
