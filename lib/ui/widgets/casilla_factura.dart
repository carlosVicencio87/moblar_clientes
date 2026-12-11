import 'package:flutter/material.dart';

import '../../theme.dart';

/// "Necesito factura" (Carlos, 2026-12-11): el IVA confundía a los clientes.
/// Viene APAGADA (precios sin IVA) y es una casilla chica, no un bloque.
/// Encendida, todo funciona como antes: precios con IVA y compra con factura.
class CasillaFactura extends StatelessWidget {
  const CasillaFactura({
    super.key,
    required this.value,
    required this.onChanged,
    this.ivaPct = 16,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final num ivaPct;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 28,
                height: 28,
                child: Checkbox(
                  value: value,
                  onChanged: (v) => onChanged(v ?? false),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  'Necesito factura (+IVA ${ivaPct.round()}%)',
                  style: const TextStyle(fontSize: 13, color: MoblarColors.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
