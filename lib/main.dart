import 'package:flutter/widgets.dart';
import 'package:homizi/app.dart';
import 'package:homizi/bootstrap_stub.dart'
    if (dart.library.html) 'package:homizi/bootstrap_web.dart';
import 'package:homizi/config/app_config.dart';
import 'package:homizi/services/gateway.dart';
import 'package:homizi/state/homizi_store.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureApp();
  final config = AppConfig.fromEnvironment();
  final gateway = await _gateway(config);
  runApp(HomiziApp(store: HomiziStore(gateway: gateway)));
}

Future<HomiziGateway> _gateway(AppConfig config) async {
  if (!config.connectsToSupabase) {
    return LocalGateway();
  }
  try {
    await Supabase.initialize(
      url: config.supabaseUrl.trim(),
      publishableKey: config.supabaseAnonKey.trim(),
    );
    return SupabaseGateway(Supabase.instance.client);
  } on Object {
    return LocalGateway();
  }
}
