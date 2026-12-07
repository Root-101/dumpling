import 'package:console/app_exporter.dart';

class ActivityInit {
  static Future init() async {
    ActivityClient client = ActivityClient(app.di.find());
    app.di.put(client);

    ActivityRepo repo = ActivityRepo(client: client);
    app.di.put(repo);

    ActivityCubit cubit = ActivityCubit(auth: app.di.find(), repo: repo);
    app.di.put(cubit);
  }
}
