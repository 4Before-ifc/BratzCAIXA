import 'package:bratzcaixa/components/client_action_buttons.dart';
import 'package:bratzcaixa/components/client_list.dart';
import 'package:bratzcaixa/components/client_search_header.dart';
import 'package:bratzcaixa/components/create_client_dialog.dart';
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

  ClientsBloc get _bloc => context.read<ClientsBloc>();

  @override
  void dispose() {
    _clientSearchController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showCreateClientDialog() async {
    final draft = await showDialog<ClientDraft>(
      context: context,
      builder: (context) => const CreateClientDialog(),
    );
    if (draft != null) _bloc.add(ClientCreated(draft));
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
