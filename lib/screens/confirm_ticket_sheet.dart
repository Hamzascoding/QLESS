import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/l10n.dart';
import '../core/widgets/q_button.dart';
import '../models/establishment.dart';
import '../models/ticket.dart';
import '../services/ticket_repository.dart';

/// Feuille de confirmation : attente estimée, personnes devant soi, puis création du ticket.
/// Se ferme en renvoyant le ticket créé, ou null si le citoyen annule.
class ConfirmTicketSheet extends StatefulWidget {
  const ConfirmTicketSheet({super.key, required this.establishment, required this.service, this.updates});

  final Establishment establishment;
  final ServiceStatus service;

  /// État des services en direct : attente et personnes devant soi restent à jour pendant que la feuille est ouverte.
  final Stream<List<ServiceStatus>>? updates;

  @override
  State<ConfirmTicketSheet> createState() => _ConfirmTicketSheetState();
}

class _ConfirmTicketSheetState extends State<ConfirmTicketSheet> {
  bool _loading = false;
  String? _error;
  late ServiceStatus _service = widget.service;
  StreamSubscription<List<ServiceStatus>>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = widget.updates?.listen((list) {
      final s = list.where((x) => x.id == widget.service.id);
      if (s.isNotEmpty && mounted) setState(() => _service = s.first);
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _confirm() async {
    final t = AppText.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final ticket = await TicketRepository().createTicket(
        establishment: widget.establishment,
        service: _service,
      );
      if (mounted) Navigator.of(context).pop<Ticket>(ticket);
    } on TicketException catch (e) {
      if (mounted) setState(() => _error = t.ticketError(e.code));
    } catch (_) {
      if (mounted) setState(() => _error = t.errCreateTicket);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText.of(context);
    final s = _service;
    final closed = !s.ouverte;
    final error = _error ?? (closed ? t.ticketError('queue-closed') : null);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.confirmTitle,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink)),
          const SizedBox(height: 2),
          Text('${widget.establishment.nom} · ${s.nom}',
              style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 16),
          _InfoRow(
              title: t.estimatedWait,
              subtitle: t.byCurrentQueue,
              value: closed ? t.closed : t.minutes(s.attente)),
          const SizedBox(height: 10),
          _InfoRow(title: t.ahead, subtitle: t.peopleWaiting, value: closed ? '—' : '${s.enFile}'),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(error, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: 18),
          QButton(label: t.confirmTicket, loading: _loading, onPressed: closed ? null : _confirm),
          const SizedBox(height: 10),
          QButton(
            label: t.cancel,
            style: QButtonStyle.outline,
            onPressed: _loading ? null : () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.title, required this.subtitle, required this.value});

  final String title;
  final String subtitle;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink)),
        ],
      ),
    );
  }
}