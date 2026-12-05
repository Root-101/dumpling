import 'package:console/app_exporter.dart';

class AlertsInit {
  static Future init() async {
    AlertsClient client = AlertsClient(app.di.find());
    app.di.put(client);

    AlertsRepo repo = AlertsRepo(client: client);
    app.di.put(repo);

    AlertsCubit cubit = AlertsCubit(auth: app.di.find(), repo: repo);
    app.di.put(cubit);
  }
}
