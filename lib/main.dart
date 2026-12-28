import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/database/app_database.dart';
import 'data/services/lottery_api_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final database = AppDatabase();
  final apiService = LotteryApiService();
  runApp(
    MegaSenaApp(
      database: database,
      apiService: apiService,
    ),
  );
}
