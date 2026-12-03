import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n_ext.dart';
import '../models/reading_goals.dart';
import '../providers/read_data_provider.dart';

Future<void> showGoalsDialog(
  BuildContext context,
  ReadingGoals initial,
) async {
  await showDialog<void>(
    context: context,
    builder: (_) => _GoalsDialog(initial: initial),
  );
}

class _GoalsDialog extends ConsumerStatefulWidget {
  const _GoalsDialog({required this.initial});

  final ReadingGoals initial;

  @override
  ConsumerState<_GoalsDialog> createState() => _GoalsDialogState();
}

class _GoalsDialogState extends ConsumerState<_GoalsDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _dailyPages;
  late final TextEditingController _dailyMinutes;
  late final TextEditingController _monthlyBooks;
  late final TextEditingController _yearlyBooks;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _dailyPages = TextEditingController(
      text: '${widget.initial.dailyPages}',
    );
    _dailyMinutes = TextEditingController(
      text: '${widget.initial.dailyMinutes}',
    );
    _monthlyBooks = TextEditingController(
      text: '${widget.initial.booksPerMonth}',
    );
    _yearlyBooks = TextEditingController(
      text: '${widget.initial.booksPerYear}',
    );
  }

  @override
  void dispose() {
    _dailyPages.dispose();
    _dailyMinutes.dispose();
    _monthlyBooks.dispose();
    _yearlyBooks.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final l = context.l10n;
    try {
      await ref.read(readingGoalsProvider.notifier).save(
            ReadingGoals(
              dailyPages: int.parse(_dailyPages.text),
              dailyMinutes: int.parse(_dailyMinutes.text),
              booksPerMonth: int.parse(_monthlyBooks.text),
              booksPerYear: int.parse(_yearlyBooks.text),
            ),
          );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.errorGeneric)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _validate(String? value, int maximum) {
    final number = int.tryParse((value ?? '').trim());
    if (number == null || number < 1 || number > maximum) {
      return context.l10n.invalidGoal;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final fields = [
      (l.dailyPagesGoal, _dailyPages, 10000),
      (l.dailyMinutesGoal, _dailyMinutes, 1440),
      (l.monthlyBooksGoal, _monthlyBooks, 100),
      (l.yearlyBooksGoal, _yearlyBooks, 1000),
    ];
    return AlertDialog(
      title: Text(l.editGoals),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (label, controller, maximum) in fields) ...[
                  TextFormField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: label),
                    validator: (value) => _validate(value, maximum),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: Text(l.close),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l.save),
        ),
      ],
    );
  }
}
