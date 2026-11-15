import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../models/prediccion_guardada.dart';
import '../../state/app_state.dart';

/// Campana de la barra superior con el número de alertas guardadas.
class CampanaAlertas extends StatelessWidget {
  const CampanaAlertas({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final total = state.alertasNoLeidas;

    return IconButton(
      tooltip: 'Notificaciones',
      onPressed: () {
        mostrarPanelAlertas(context, state);
        state.marcarAlertasLeidas();
      },
      icon: Badge(
        isLabelVisible: total > 0,
        label: Text(total > 9 ? '9+' : '$total'),
        backgroundColor: const Color(0xFFDC2626),
        child: Icon(
          total > 0 ? Icons.notifications_active : Icons.notifications_none,
        ),
      ),
    );
  }
}

/// Panel de notificaciones: una entrada por alerta guardada, con el motivo y
/// el resultado si ya se sorteó.
Future<void> mostrarPanelAlertas(BuildContext context, AppState state) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _PanelAlertas(state: state),
  );
}

class _PanelAlertas extends StatelessWidget {
  const _PanelAlertas({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final alertas = state.alertas;

    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final lista = state.alertas;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.92,
          minChildSize: 0.35,
          builder: (context, scroll) {
            return ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(Icons.notifications_active,
                        size: 18, color: Color(0xFFDC2626)),
                    const SizedBox(width: 8),
                    Text(
                      'Notificaciones (${lista.length})',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Cada alerta se guardó sola en el historial para esperar '
                  'el resultado del sorteo.',
                  style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    TextButton.icon(
                      onPressed: lista.isEmpty
                          ? null
                          : () => state.marcarAlertasLeidas(),
                      icon: const Icon(Icons.done_all, size: 17),
                      label: const Text('Marcar leídas'),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: lista.isEmpty
                          ? null
                          : () => _confirmarVaciar(context),
                      icon: const Icon(Icons.delete_sweep_outlined, size: 17),
                      label: const Text('Limpiar panel'),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (lista.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 30),
                    child: Text(
                      'Sin alertas por ahora.\nCuando aparezca una serie o un '
                      'atraso fulminante, llegará aquí.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF64748B)),
                    ),
                  )
                else
                  for (final alerta in lista) _fila(context, alerta),
                if (alertas.isNotEmpty) const SizedBox(height: 8),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _confirmarVaciar(BuildContext context) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Limpiar notificaciones'),
        content: const Text(
          'Se quitarán del historial las predicciones que se guardaron solas '
          'por una alerta. Las que guardaste a mano no se tocan.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogo).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogo).pop(true),
            child: const Text('Limpiar'),
          ),
        ],
      ),
    );
    if (confirmado == true) {
      await state.vaciarAlertas();
      await state.marcarAlertasLeidas();
    }
  }

  Widget _fila(BuildContext context, PrediccionGuardada alerta) {
    final motivos = (alerta.motivo ?? '').split(' · ');
    final cuando = DateTime.tryParse(alerta.fecha);
    final hora = cuando == null
        ? ''
        : '${cuando.day.toString().padLeft(2, '0')}/'
            '${cuando.month.toString().padLeft(2, '0')} '
            '${cuando.hour.toString().padLeft(2, '0')}:'
            '${cuando.minute.toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  motivos.first,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF991B1B),
                  ),
                ),
              ),
              Text(
                hora,
                style: const TextStyle(fontSize: 9.5, color: Color(0xFFB45309)),
              ),
            ],
          ),
          if (motivos.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                motivos.skip(1).join(' · '),
                style: const TextStyle(fontSize: 10, color: Color(0xFF9A3412)),
              ),
            ),
          const SizedBox(height: 4),
          Text(
            '${nombreEstado(alerta.estado)} · ${nombreTurno(alerta.turno)} · '
            'top ${alerta.top.take(5).map((f) => f.toString().padLeft(2, '0')).join(' ')}',
            style: const TextStyle(fontSize: 9.5, color: Color(0xFF7C2D12)),
          ),
        ],
      ),
    );
  }
}
