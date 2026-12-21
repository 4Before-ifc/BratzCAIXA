# Contribuindo com o BratzCAIXA

## Ambiente

1. Instale o Flutter 3.47.5 (stable).
2. `flutter pub get`
3. Suba a API [BratzCORE](https://github.com/4Before-ifc/BratzCORE#readme) para usar o app de verdade.
   Os testes não precisam dela.

## Antes de abrir um pull request

```bash
dart format lib test
flutter analyze   # precisa terminar com "No issues found!"
flutter test
```

- Lógica nova vai num bloc ou repositório, com teste. As telas só leem o
  estado e disparam eventos.
- Dinheiro é `int` em centavos; use `lib/core/money.dart` para ler e exibir.

## Commits

Uma linha, no padrão conventional commits, em português:

```
tipo(caixa): descrição curta
```

Exemplos: `feat(caixa): atalho para remover item`, `fix(caixa): troco com centavos`.
