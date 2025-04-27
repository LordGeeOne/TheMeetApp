import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/config_provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/screens/login_screen.dart';
import 'package:the_meet_app/screens/home_screen.dart';
import 'package:the_meet_app/screens/map_screen.dart';
import 'package:the_meet_app/screens/profile_page.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/widgets/main_navigation_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  try {
    await Firebase.initializeApp();
    runApp(const MyApp());
  } catch (e) {
    print('Error initializing Firebase: $e');
    runApp(ErrorApp(error: e.toString()));
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ConfigProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProxyProvider<ConfigProvider, MeetProvider>(
          create: (context) => MeetProvider(
            configProvider: Provider.of<ConfigProvider>(context, listen: false),
          ),
          update: (context, configProvider, previous) => previous ?? 
            MeetProvider(configProvider: configProvider),
        ),
      ],
      child: Consumer2<AuthProvider, ConfigProvider>(
        builder: (context, authProvider, configProvider, _) {
          return MaterialApp(
            title: 'The Meet App',
            theme: ThemeData.dark().copyWith(
              colorScheme: const ColorScheme.dark(
                primary: Color(0xFFFF8C00), // Orange primary color
                secondary: Color(0xFF6C63FF), // Purple accent color
                surface: Color(0xFF1E1E1E), // Darker surface for cards
                background: Color(0xFF121212), // Dark background
              ),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFF1E1E1E), // Dark grey app bar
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
                // Optionally, handle error or fallback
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

// A simple loading app that shows while Firebase initializes
class LoadingApp extends StatelessWidget {
  const LoadingApp({super.key});
  
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: const Scaffold(
        backgroundColor: Color(0xFF121212), // Dark background
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFF8C00)), // Orange color
              ),
              SizedBox(height: 20),
              Text(
                'Initializing app...',
                style: TextStyle(color: Colors.white70), // Light text for dark background
              ),
            ],
          ),
        ),
      ),
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121212), // Dark grey
        primaryColor: const Color(0xFFFF8C00), // Orange
      ),
      debugShowCheckedModeBanner: false,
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
        backgroundColor: const Color(0xFF121212), // Dark background
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_rounded, size: 80, color: Color(0xFFFF8C00)), // Orange error icon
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
                    backgroundColor: const Color(0xFFFF8C00), // Orange button
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () => main(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121212), // Dark grey
        primaryColor: const Color(0xFFFF8C00), // Orange
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}