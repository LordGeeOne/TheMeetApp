import 'package:get_it/get_it.dart';
import 'auth_service.dart';
import 'database_service.dart';

final GetIt locator = GetIt.instance;

void setupServiceLocator() {
  // Register services as singletons
  locator.registerLazySingleton<AuthService>(() => AuthService());
  locator.registerLazySingleton<DatabaseService>(() => DatabaseService());
}

// Helper functions to easily access services globally
AuthService get authService => locator<AuthService>();
DatabaseService get databaseService => locator<DatabaseService>();
