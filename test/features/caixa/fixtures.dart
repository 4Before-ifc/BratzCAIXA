import 'package:bratzcaixa/data/models/cart_item.dart';
import 'package:bratzcaixa/data/models/client.dart';
import 'package:bratzcaixa/data/models/product.dart';

const shampoo = Product(
  id: 1,
  item: 'Shampoo',
  category: 'Higiene',
  saleCents: 1299,
  quantityInStock: 100,
);
const coca = Product(
  id: 2,
  item: 'Coca-Cola 2L',
  category: 'Bebidas',
  saleCents: 999,
  quantityInStock: 150,
);
const chaveiro = Product(
  id: 3,
  item: 'Chaveiro',
  category: 'Acessórios',
  saleCents: 4199,
  quantityInStock: 1,
);

const cliente = Client(
  id: 3,
  cpf: '12345678901',
  name: 'Ana',
  discounts: {'higiene': 15.0, 'geral': 5.0},
);

const carrinho = [
  CartItem(product: shampoo, quantity: 2),
  CartItem(product: coca, quantity: 1),
];
