import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/l10n.dart';
import '../core/widgets/q_button.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../services/turn_notifier.dart';

/// Onglet Profil : compte (nom, mot de passe), réglages (langue, notifications),
/// assistance (aide, avis) et déconnexion.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _profile = ProfileService();

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _run(Future<void> Function() action, {String? done}) async {
    final t = AppText.of(context);
    try {
      await action();
      if (done != null) _toast(done);
    } catch (_) {
      _toast(t.errGeneric);
    }
  }

  Future<void> _editName() async {
    final t = AppText.of(context);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _TextDialog(
        title: t.editName,
        initial: FirebaseAuth.instance.currentUser?.displayName ?? '',
        label: t.nameLabel,
        confirm: t.save,
        cancel: t.cancel,
        capitalization: TextCapitalization.words,
      ),
    );
    if (name == null || !mounted) return;
    if (name.trim().length < 2) {
      _toast(t.errName);
      return;
    }
    await _run(() => _profile.updateName(name), done: t.nameSaved);
    if (mounted) setState(() {});
  }

  Future<void> _resetPassword() async {
    final t = AppText.of(context);
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    await _run(_profile.sendPasswordReset, done: t.resetSent(email));
  }

  void _help() {
    final t = AppText.of(context);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(t.help)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final (q, a) in t.helpItems)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(q, style: const TextStyle(fontWeight: FontWeight.w700)),
                childrenPadding: const EdgeInsets.only(bottom: 12),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(a, style: const TextStyle(color: AppColors.muted))],
              ),
          ],
        ),
      ),
    ));
  }

  Future<void> _feedback() async {
    final t = AppText.of(context);
    final message = await showDialog<String>(
      context: context,
      builder: (_) => _TextDialog(
        title: t.feedback,
        hint: t.feedbackHint,
        confirm: t.send,
        cancel: t.cancel,
        minLines: 3,
        maxLines: 6,
        maxLength: 1000,
      ),
    );
    if (message == null || message.trim().isEmpty || !mounted) return;
    await _run(() => _profile.sendFeedback(message), done: t.feedbackThanks);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText.of(context);
    final user = FirebaseAuth.instance.currentUser;
    final langue = Localizations.localeOf(context).languageCode;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(t.navProfile, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink)),
        const SizedBox(height: 16),
        Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.primaryLight,
              child: Text(
                (user?.displayName?.trim().isNotEmpty ?? false) ? user!.displayName!.trim()[0].toUpperCase() : '?',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user?.displayName ?? t.defaultName,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
                  Text(user?.email ?? '', style: const TextStyle(color: AppColors.muted)),
                ],
              ),
            ),
          ],
        ),
        _Section(t.account),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.edit_outlined),
          title: Text(t.editName),
          onTap: _editName,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.lock_reset),
          title: Text(t.changePassword),
          onTap: _resetPassword,
        ),
        _Section(t.settings),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.language),
          title: Text(t.language),
        ),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [
              for (final MapEntry(key: code, value: name) in AppSettings.languageNames.entries)
                ButtonSegment(value: code, label: Text(name)),
            ],
            selected: {langue},
            onSelectionChanged: (s) => _run(() => _profile.setLanguage(s.first)),
          ),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<bool>(
          valueListenable: AppSettings.notifications,
          builder: (context, on, _) => SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.notifications_outlined),
            activeThumbColor: AppColors.primary,
            title: Text(t.notifications),
            subtitle: Text(t.notificationsHint),
            value: on,
            onChanged: (v) => _run(() async {
              await _profile.setNotifications(v);
              if (v) await TurnNotifier.instance.init();
            }),
          ),
        ),
        _Section(t.support),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.help_outline),
          title: Text(t.help),
          onTap: _help,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.feedback_outlined),
          title: Text(t.feedback),
          onTap: _feedback,
        ),
        const SizedBox(height: 24),
        QButton(label: t.signOut, style: QButtonStyle.danger, onPressed: AuthService().signOut),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 4),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.primary)),
    );
  }
}

/// Dialogue avec un champ de texte. Le contrôleur appartient à l'état du dialogue :
/// il est libéré seulement quand le dialogue est retiré de l'arbre (après l'animation de fermeture).
class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    required this.confirm,
    required this.cancel,
    this.initial = '',
    this.label,
    this.hint,
    this.capitalization = TextCapitalization.sentences,
    this.minLines = 1,
    this.maxLines = 1,
    this.maxLength,
  });

  final String title;
  final String confirm;
  final String cancel;
  final String initial;
  final String? label;
  final String? hint;
  final TextCapitalization capitalization;
  final int minLines;
  final int maxLines;
  final int? maxLength;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: widget.capitalization,
        minLines: widget.minLines,
        maxLines: widget.maxLines,
        maxLength: widget.maxLength,
        decoration: InputDecoration(labelText: widget.label, hintText: widget.hint),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(widget.cancel)),
        TextButton(onPressed: () => Navigator.pop(context, _controller.text), child: Text(widget.confirm)),
      ],
    );
  }
}
