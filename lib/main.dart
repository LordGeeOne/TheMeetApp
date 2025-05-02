import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/config_provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/providers/user_provider.dart';
import 'package:the_meet_app/screens/login_screen.dart';
import 'package:the_meet_app/screens/map_screen.dart';
import 'package:the_meet_app/screens/profile_page.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/widgets/main_navigation_bar.dart';
import 'package:the_meet_app/services/service_locator.dart';
import 'package:the_meet_app/services/firebase_options.dart';

// Create a global static instance of ConfigProvider to ensure it's not null
final ConfigProvider globalConfigProvider = ConfigProvider();

// Keep track of initialization status to avoid duplicate initialization
bool _firebaseInitialized = false;
bool _isRetrying = false;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize ConfigProvider before anything else
  if (!_isRetrying) {
    await globalConfigProvider.initialize();
  }
  
  // Initialize Firebase only if not already initialized
  try {
    if (!_firebaseInitialized) {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        _firebaseInitialized = true;
      } else {
        Firebase.app();
        _firebaseInitialized = true;
      }
    }
    
    // Setup service locator with the pre-initialized ConfigProvider
    ServiceLocator.setup(globalConfigProvider);
    
    // Run the app
    runApp(MyApp(configProvider: globalConfigProvider));
  } catch (e) {
    print('Error initializing Firebase: $e');
    runApp(ErrorApp(error: e.toString()));
  }
}

// Safely retry initialization
void retryInitialization() {
  _isRetrying = true;
  main();
}

class MyApp extends StatelessWidget {
  final ConfigProvider configProvider;
  
  const MyApp({required this.configProvider, super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Use the pre-initialized configProvider
        ChangeNotifierProvider.value(value: configProvider),
        // Fix: Pass the ConfigProvider to AuthProvider
        ChangeNotifierProvider(create: (_) => AuthProvider(configProvider)),
        // Add UserProvider
        ChangeNotifierProvider(create: (_) => UserProvider()..initialize()),
        ChangeNotifierProxyProvider<ConfigProvider, MeetProvider>(
          create: (context) => MeetProvider(
            configProvider: configProvider,
          ),
          update: (context, configProvider, previous) => previous ?? 
            MeetProvider(configProvider: configProvider),
        ),
      ],
      child: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          return MaterialApp(
            title: 'The Meet App',
            theme: ThemeData.dark().copyWith(
              colorScheme: const ColorScheme.dark(
                primary: Color(0xFFFF8C00),
                secondary: Color(0xFF6C63FF),
                surface: Color(0xFF1E1E1E),
              ),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFF1E1E1E),
                foregroundColor: Colors.white,
              ),
            ),
            debugShowCheckedModeBanner: false,
            initialRoute: authProvider.isAuthenticated ? '/home' : '/login',
            routes: {
              '/login': (context) => const LoginScreen(),
              '/home': (context) => const MainNavigationBar(),
              '/map': (context) {
                final args = ModalRoute.of(context)!.settings.arguments;
                if (args is Meet) {
                  return MapScreen(meet: args);
                }
                return const Scaffold(body: Center(child: Text('No meet provided.')));
              },
              '/profile': (context) => const ProfilePage(),
            },
          );
        },
      ),
    );
  }
}

// Error screen shown if Firebase initialization fails
class ErrorApp extends StatelessWidget {
  final String error;
  
  const ErrorApp({required this.error, super.key});
  
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: const Color(0xFF121212),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_rounded, size: 80, color: Color(0xFFFF8C00)),
                const SizedBox(height: 20),
                const Text(
                  'Initialization Error',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Failed to start the app. Please try again later.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.white70),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  color: Colors.black38,
                  child: Text(
                    error,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12, color: Colors.white70),
                  ),
                ),
                const SizedBox(height: 30),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF8C00),
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () => retryInitialization(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121212),
        primaryColor: const Color(0xFFFF8C00),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}