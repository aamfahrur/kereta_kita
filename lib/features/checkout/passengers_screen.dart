import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../domain/booking.dart';
import '../../domain/passenger_rules.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import 'summary_screen.dart';

class PassengersScreen extends ConsumerStatefulWidget {
  const PassengersScreen({super.key});

  @override
  ConsumerState<PassengersScreen> createState() => _PassengersScreenState();
}

class _PassengersScreenState extends ConsumerState<PassengersScreen> {
  static const _samples = [
    'Rani Prameswari',
    'Bagas Wicaksono',
    'Laras Anindita',
    'Dimas Saputra',
  ];

  final _form = GlobalKey<FormState>();
  late final List<({TextEditingController name, TextEditingController id})>
  _fields;
  var _validate = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(bookingDraftProvider)!;
    _fields = [
      for (var i = 0; i < draft.passengerCount; i++)
        (
          name: TextEditingController(
            text: draft.passengers.elementAtOrNull(i)?.name,
          ),
          id: TextEditingController(
            text: draft.passengers.elementAtOrNull(i)?.identity,
          ),
        ),
    ];
  }

  @override
  void dispose() {
    for (final f in _fields) {
      f.name.dispose();
      f.id.dispose();
    }
    super.dispose();
  }

  void _fillSamples() {
    for (final (i, f) in _fields.indexed) {
      f.name.text = _samples[i];
      f.id.text = '${i + 1}'.padLeft(16, '0');
    }
  }

  void _submit() {
    if (!_form.currentState!.validate()) {
      setState(() => _validate = AutovalidateMode.always);
      return;
    }
    ref.read(bookingDraftProvider.notifier).setPassengers([
      for (final f in _fields)
        Passenger(name: f.name.text.trim(), identity: f.id.text.trim()),
    ]);
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const SummaryScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(bookingDraftProvider)!;
    return Scaffold(
      appBar: AppBar(title: const Text('Data penumpang')),
      body: PageBody(
        child: Form(
          key: _form,
          autovalidateMode: _validate,
          // Not a lazy list: validation must reach every field.
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const StepLine(1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Text(
                    'Ini aplikasi demo. Jangan masukkan nomor identitas asli.',
                    style: context.text.bodySmall,
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: TextButton.icon(
                      onPressed: _fillSamples,
                      icon: const Icon(Icons.edit_note_rounded),
                      label: const Text('Isi dengan data contoh'),
                    ),
                  ),
                ),
                for (final (i, f) in _fields.indexed) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Penumpang ${i + 1}',
                            style: context.text.titleMedium,
                          ),
                        ),
                        Text(
                          draft.seats[i] == null
                              ? ''
                              : '${draft.seats[i]!.coach}, '
                                    'kursi ${draft.seats[i]!.seat}',
                          style: context.text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextFormField(
                      key: ValueKey('name-$i'),
                      controller: f.name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Nama lengkap',
                      ),
                      validator: validateName,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextFormField(
                      key: ValueKey('identity-$i'),
                      controller: f.id,
                      keyboardType: TextInputType.number,
                      textInputAction: i == _fields.length - 1
                          ? TextInputAction.done
                          : TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(16),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Nomor identitas',
                        helperText: '16 angka',
                      ),
                      validator: (value) => validateIdentity(
                        value,
                        others: [
                          for (final (j, other) in _fields.indexed)
                            if (j != i) other.id.text.trim(),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomPanel(
        child: FilledButton(
          onPressed: _submit,
          child: const Text('Lihat ringkasan'),
        ),
      ),
    );
  }
}
