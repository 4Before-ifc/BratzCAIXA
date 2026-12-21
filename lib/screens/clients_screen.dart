import 'package:bratzcaixa/components/client_action_buttons.dart';
import 'package:bratzcaixa/components/client_list.dart';
import 'package:bratzcaixa/components/client_search_header.dart';
import 'package:bratzcaixa/components/header.dart';
import 'package:bratzcaixa/features/clients/clients_bloc.dart';
import 'package:bratzcaixa/data/repositories/client_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

/// Rota `/clients`: cria o [ClientsBloc] e carrega a lista.
class ClientsScreen extends StatelessWidget {
  const ClientsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create:
          (context) =>
              ClientsBloc(context.read<ClientRepository>())
                ..add(const ClientsLoaded()),
      child: const Scaffold(
        body: SafeArea(
          child: Column(
            children: [HeaderBar(), Expanded(child: ClientsPageBody())],
          ),
        ),
      ),
    );
  }
}

class ClientsPageBody extends StatefulWidget {
  const ClientsPageBody({super.key});

  @override
  State<ClientsPageBody> createState() => _ClientsPageBodyState();
}

class _ClientsPageBodyState extends State<ClientsPageBody> {
  final TextEditingController _clientSearchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _cpfController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _percentageController = TextEditingController();

  ClientsBloc get _bloc => context.read<ClientsBloc>();

  @override
  void dispose() {
    _clientSearchController.dispose();
    _nameController.dispose();
    _cpfController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _createClient({required String category, required double percentage}) {
    _bloc.add(
      ClientCreated(
        ClientDraft(
          name: _nameController.text,
          cpf: _cpfController.text,
          phone: _phoneController.text.isEmpty ? null : _phoneController.text,
          notes: _notesController.text.isEmpty ? null : _notesController.text,
          discounts: {category: percentage},
        ),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showCreateClientDialog() {
    _nameController.clear();
    _cpfController.clear();
    _phoneController.clear();
    _notesController.clear();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Novo Cliente"),
              content: SizedBox(
                width: 500,
                child: SingleChildScrollView(
                  child: ListBody(
                    children: <Widget>[
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(labelText: 'Nome*'),
                      ),
                      TextField(
                        controller: _cpfController,
                        decoration: const InputDecoration(labelText: 'CPF*'),
                      ),
                      TextField(
                        controller: _phoneController,
                        decoration: const InputDecoration(
                          labelText: 'Telefone (Opcional)',
                        ),
                      ),
                      TextField(
                        controller: _notesController,
                        decoration: const InputDecoration(
                          labelText: 'Observações (Opcional)',
                        ),
                      ),
                      const Divider(height: 30),
                      const Text(
                        'Gerenciar Descontos',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _categoryController,
                              decoration: const InputDecoration(
                                labelText: 'Categoria (ex: geral)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _percentageController,
                              decoration: const InputDecoration(
                                labelText: 'Porcentagem %',
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.add_circle,
                              color: Colors.green,
                            ),
                            onPressed: () {
                              debugPrint('Adicionar desconto');
                              final category =
                                  _categoryController.text.trim().toLowerCase();
                              final percentage = double.tryParse(
                                _percentageController.text,
                              );
                              debugPrint(
                                'Categoria: $category, Porcentagem: $percentage',
                              );
                              if (category.isNotEmpty && percentage != null) {
                                setDialogState(() {
                                  // Adiciona o desconto ao estado do diálogo
                                });
                                _categoryController.clear();
                                _percentageController.clear();
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Wrap(
                      //   spacing: 8.0,
                      //   runSpacing: 4.0,
                      //   children: discounts.entries.map((entry) {
                      //     return Chip(
                      //       label: Text('${entry.key}: ${entry.value}%'),
                      //       onDeleted: () {
                      //         setDialogState(() {
                      //           discounts.remove(entry.key);
                      //         });
                      //       },
                      //     );
                      //   }).toList(),
                      // ),
                    ],
                  ),
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: const Text("Cancelar"),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                ElevatedButton(
                  child: const Text("Salvar"),
                  onPressed: () {
                    final cpf = _cpfController.text.replaceAll(
                      RegExp(r'[.-]'),
                      '',
                    );
                    if (_nameController.text.isEmpty || cpf.isEmpty) {
                      _showMessage('Nome e CPF são obrigatórios.');
                    } else if (cpf.length != 11) {
                      _showMessage('O CPF deve conter exatamente 11 dígitos.');
                    } else {
                      _createClient(
                        category: _categoryController.text.trim().toLowerCase(),
                        percentage:
                            double.tryParse(_percentageController.text) ?? 0.0,
                      );
                      Navigator.of(context).pop();
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showConfirmationDialog() {
    final selected = _bloc.state.selected;
    if (selected == null) {
      _showMessage('Selecione um cliente para remover.');
      return;
    }
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Confirmar Remoção"),
          content: Text(
            "Tem certeza que deseja remover o cliente ${selected.name}?",
          ),
          actions: <Widget>[
            TextButton(
              child: const Text("Cancelar"),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              child: const Text("Confirmar"),
              onPressed: () {
                _bloc.add(ClientDeleted(selected.id));
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ClientsBloc, ClientsState>(
      listenWhen:
          (previous, current) =>
              current.message != null && current.message != previous.message,
      listener: (context, state) {
        _showMessage(state.message!.text);
        context.read<ClientsBloc>().add(const ClientsMessageShown());
      },
      builder:
          (context, state) => Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF2B2B2B), Color(0xFF1F1F1F)],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(36.0),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClientSearchHeader(
                          title: "Clientes Frequentes",
                          searchController: _clientSearchController,
                          onSearch: (value) => _bloc.add(ClientsLoaded(value)),
                        ),
                        const Spacer(),
                        ClientActionButtons(
                          onAddNew: _showCreateClientDialog,
                          onRemoveSelected: _showConfirmationDialog,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    flex: 3,
                    child: ClientList(
                      isLoading: state.status == LoadStatus.loading,
                      error:
                          state.status == LoadStatus.failure
                              ? state.message?.text
                              : null,
                      clients: state.clients,
                      selectedClientId: state.selectedId,
                      onSelectionChanged:
                          (client, isSelected) => _bloc.add(
                            ClientSelected(
                              (isSelected ?? false) ? client.id : null,
                            ),
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }
}
