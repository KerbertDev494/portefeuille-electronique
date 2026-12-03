import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portefeuille_electronique/core/widgets/pin_pad.dart';

void main() {
  Widget host(ValueChanged<String> onValue, {bool enabled = true}) {
    return MaterialApp(
      home: Scaffold(
        body: _Host(onValue: onValue, enabled: enabled),
      ),
    );
  }

  testWidgets('saisie de chiffres et effacement', (tester) async {
    String latest = '';
    await tester.pumpWidget(host((v) => latest = v));

    await tester.tap(find.text('1'));
    await tester.tap(find.text('2'));
    await tester.pump();
    expect(latest, '12');

    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pump();
    expect(latest, '1');
  });

  testWidgets('limite la saisie à 4 chiffres', (tester) async {
    String latest = '';
    await tester.pumpWidget(host((v) => latest = v));

    for (final d in <String>['1', '2', '3', '4', '5']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    expect(latest, '1234');
  });

  testWidgets('désactivé : aucune saisie', (tester) async {
    String latest = '';
    await tester.pumpWidget(host((v) => latest = v, enabled: false));

    await tester.tap(find.text('7'));
    await tester.pump();
    expect(latest, '');
  });
}

class _Host extends StatefulWidget {
  const _Host({required this.onValue, required this.enabled});

  final ValueChanged<String> onValue;
  final bool enabled;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  String _value = '';

  @override
  Widget build(BuildContext context) {
    return Center(
      child: PinPad(
        value: _value,
        enabled: widget.enabled,
        onChanged: (v) {
          setState(() => _value = v);
          widget.onValue(v);
        },
      ),
    );
  }
}
