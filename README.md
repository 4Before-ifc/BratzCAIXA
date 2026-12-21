# BratzCAIXA

Aplicativo de frente de caixa da **Bratz**, feito em Flutter pela 4Before.
O operador faz login, monta a venda (busca de produto por nome ou código,
identificação do cliente com descontos por categoria), recebe o pagamento e
consulta as próprias vendas. Também há telas de cadastro de clientes e de
produtos (com estoque inicial).

Todos os dados vêm da API [BratzCORE](https://github.com/4Before-ifc/BratzCORE#readme).

## Pré-requisitos

- Flutter **3.47.5** (canal stable).
- A API BratzCORE rodando. Veja o README dela para subir o servidor e criar
  os usuários de teste.

## Como rodar

```bash
flutter pub get
flutter run -d linux --dart-define=API_BASE_URL=http://localhost:5000/bratz
# ou no navegador
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:5000/bratz
```

`API_BASE_URL` é opcional; o padrão é `http://localhost:5000/bratz`. O valor é
lido em um só lugar: `lib/core/config.dart`.

## Arquitetura

```
lib/
  core/        config, ApiClient (token, envelope {status, message, data}, 401) e dinheiro em centavos
  data/        modelos imutáveis e repositórios por área (auth, produtos, clientes, estoque, vendas)
  features/    um bloc por tela: sessão, caixa, clientes, produtos, financeiro
  app/         MaterialApp, rotas e tema
  screens/     telas: só leem o estado e disparam eventos
  components/  widgets visuais reaproveitados pelas telas
```

- `main.dart` monta o `ApiClient`, os repositórios (`MultiRepositoryProvider`)
  e o `SessionBloc` global.
- Qualquer resposta 401 da API encerra a sessão e leva de volta ao login.
- Dinheiro é sempre `int` em centavos dentro do app. O valor recebido aceita
  `50`, `50.5`, `50,50` e `1.234,56`.
- A venda segue o contrato `docs/contrato-venda.md` do BratzCORE: o caixa
  envia só os itens, a forma de pagamento, o cliente e o valor recebido. O
  servidor calcula os valores. Antes de fechar, o caixa mostra subtotal,
  desconto e total calculados localmente com as mesmas regras. Depois de
  registrar, a tela mostra o subtotal, o desconto, o total, o valor recebido e
  o troco devolvidos pela API.
- Não há reenvio automático. Se a venda falhar (por exemplo, por queda de
  rede), o carrinho continua na tela e o operador tenta de novo; o bloc
  reaproveita o mesmo `id`, e a API não registra a venda duas vezes.

## Testes

```bash
flutter analyze
flutter test
```

Os testes não precisam da API: os repositórios são testados com `MockClient`
(`package:http/testing.dart`) e os blocs com `bloc_test` e `mocktail`.

A CI (GitHub Actions) roda `flutter analyze`, `flutter test` e
`flutter build web` em todo push e pull request.

## Limitação conhecida

A checagem de estoque no caixa é só um aviso antecipado: ela considera apenas
o estoque `Geral` (`quantity_available_for_sale`, o único que a venda debita),
não a soma de todos os estoques. Quem decide é a API, que recusa a venda com
uma mensagem (409) se faltar estoque. Com uma API antiga, que ainda não envia
esse campo, o app usa a soma dos estoques (`quantity_in_stock`).

## Licença

[MIT](LICENSE) © 2025 4Before
