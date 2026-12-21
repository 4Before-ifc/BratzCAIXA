import 'package:bratzcaixa/core/money.dart';
import 'package:flutter/material.dart';

class TotalsDisplay extends StatelessWidget {
  // Valores em centavos.
  final int subtotal;
  final int discount;
  final int total;
  final String? clientName;

  const TotalsDisplay({
    super.key,
    required this.subtotal,
    required this.discount,
    required this.total,
    this.clientName,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2E7DFF),
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(color: Colors.black45, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      padding: const EdgeInsets.all(15),
      margin: const EdgeInsets.only(top: 20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Subtotal',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
              Text(
                formatMoney(subtotal),
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Visibility(
            visible: discount > 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  (clientName ?? '').isEmpty
                      ? 'Desconto'
                      : 'Desconto ($clientName)',
                  style: const TextStyle(
                    color: Colors.lightGreenAccent,
                    fontSize: 16,
                  ),
                ),
                Text(
                  '- ${formatMoney(discount)}',
                  style: const TextStyle(
                    color: Colors.lightGreenAccent,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white54, height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'TOTAL A PAGAR',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                formatMoney(total),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
