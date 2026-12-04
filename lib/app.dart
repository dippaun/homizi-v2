import 'package:material_ui/material_ui.dart';
import 'package:homizi/screens/stage_page.dart';
import 'package:homizi/state/homizi_store.dart';
import 'package:homizi/theme/homizi_theme.dart';
import 'package:homizi/ui/chrome.dart';

class HomiziApp extends StatelessWidget {
  const HomiziApp({required this.store, super.key});

  final HomiziStore store;

  @override
  Widget build(BuildContext context) {
    return HomiziScope(
      store: store,
      child: MaterialApp(
        title: 'HOMIZI',
        debugShowCheckedModeBanner: false,
        theme: homiziTheme(),
        home: const StagePage(),
      ),
    );
  }
}
