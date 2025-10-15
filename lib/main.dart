import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart' as provider_pkg;
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/config_provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/providers/user_provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/providers/safe_button_provider.dart';
import 'package:the_meet_app/providers/safewalk_provider.dart';
import 'package:the_meet_app/providers/panic_button_provider.dart';
import 'package:the_meet_app/providers/patrol_officer_provider.dart';
import 'package:the_meet_app/services/panic_button_service.dart';
import 'package:the_meet_app/services/chat_notification_manager.dart';
import 'package:the_meet_app/pages/login_signup/login_page.dart';
import 'package:the_meet_app/screens/onboarding_screen.dart';
import 'package:the_meet_app/screens/explore_screens/map_view_screen.dart';
import 'package:the_meet_app/screens/profile_page.dart';
import 'package:the_meet_app/pages/settings/settings_page.dart';

import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/widgets/navigation/main_navigation_bar.dart';
import 'package:the_meet_app/widgets/navigation/pop main_navigation_bar.dart';
import 'package:the_meet_app/widgets/screen_lock_overlay.dart';
import 'package:the_meet_app/services/service_locator.dart';
import 'package:the_meet_app/providers/chat_provider.dart';
import 'package:the_meet_app/providers/screen_lock_provider.dart';
import 'package:the_meet_app/config/supabase_config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math';
import 'package:the_meet_app/services/user_cache_service.dart';

void main() async {
  // This ensures Flutter is properly initialized before we do anything else
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize SharedPreferences
  final prefs = await SharedPreferences.getInstance();
  final userCache = UserCacheService(prefs);

  // Show a loading app while Supabase initializes
  runApp(const LoadingApp());

  // Start timing for minimum loading duration
  final stopwatch = Stopwatch()..start();
  const minLoadingDuration =
      Duration(seconds: 3); // Minimum 3 seconds to see the animation

  try {
    // Initialize Supabase using config
    await Supabase.initialize(
      url: SupabaseConfig.supabaseUrl,
      anonKey: SupabaseConfig.supabaseAnonKey,
    );
    print('Supabase initialized successfully');
  } catch (e) {
    print('Supabase initialization error: $e');
  }

  // Initialize config provider (keep this lightweight)
  final configProvider = ConfigProvider();
  await configProvider.initialize();

  // Initialize ServiceLocator with the config provider
  await ServiceLocator.setup(configProvider);

  // Verify initialization completed successfully
  if (ServiceLocator.isInitialized) {
    print('✅ ServiceLocator initialization verified successfully');
  } else {
    print('❌ ServiceLocator initialization verification failed');
    throw Exception('ServiceLocator failed to initialize properly');
  }

  // Preload theme before app starts to avoid theme flicker
  final themeProvider = await ThemeProvider.preloadTheme();

  // Ensure minimum loading time has passed to show the animation
  final elapsed = stopwatch.elapsed;
  if (elapsed < minLoadingDuration) {
    final remainingTime = minLoadingDuration - elapsed;
    print(
        'Adding ${remainingTime.inMilliseconds}ms delay to show loading animation');
    await Future.delayed(remainingTime);
  }

  // Now run the actual app
  runApp(
    provider_pkg.MultiProvider(
      providers: [
        provider_pkg.ChangeNotifierProvider(create: (_) => configProvider),
        provider_pkg.ChangeNotifierProvider(
            create: (_) =>
                AuthProvider(configProvider, userCache, delayInit: true)),
        provider_pkg.ChangeNotifierProvider(create: (_) => UserProvider()),
        provider_pkg.ChangeNotifierProvider(
            create: (_) => MeetProvider(configProvider: configProvider)),
        provider_pkg.ChangeNotifierProvider(create: (_) => ChatProvider()),
        provider_pkg.ChangeNotifierProvider(
            create: (_) => SafeButtonProvider()),
        provider_pkg.ChangeNotifierProvider(
            create: (_) => PanicButtonProvider()),
        provider_pkg.ChangeNotifierProvider(create: (_) => SafewalkProvider()),
        provider_pkg.ChangeNotifierProvider(
            create: (_) => ScreenLockProvider()),
        provider_pkg.ChangeNotifierProvider(
            create: (_) => PatrolOfficerProvider()),
        provider_pkg.ChangeNotifierProvider.value(
            value: themeProvider), // Use the preloaded theme provider
      ],
      child: const MyApp(),
    ),
  );
}

// Modern loading screen while Supabase initializes - matches app theme
class LoadingApp extends StatefulWidget {
  const LoadingApp({super.key});

  @override
  State<LoadingApp> createState() => _LoadingAppState();
}

class _LoadingAppState extends State<LoadingApp> with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _pulseController;
  late AnimationController _dotsController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _dotsController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));

    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _fadeController.forward();
    _pulseController.repeat(reverse: true);
    _dotsController.repeat();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _pulseController.dispose();
    _dotsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        // Use a neutral color that won't clash with eventual theme
        primaryColor: const Color(0xFF3f51b5),
      ),
      home: Scaffold(
        body: AnimatedBuilder(
          animation: _dotsController,
          builder: (context, child) {
            return CustomPaint(
              painter: _LoadingDotsPainter(_dotsController.value),
              child: Container(
                decoration: const BoxDecoration(
                  // Use a simple primary color background since ThemeProvider isn't available yet
                  // This will be replaced quickly by the actual app with themed colors
                  color: Color(
                      0xFF3f51b5), // Using a neutral indigo that will be quickly replaced
                ),
                child: Stack(
                  children: [
                    // Decorative background elements (matching login/onboarding)
                    Positioned(
                      top: -50,
                      right: -50,
                      child: Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.1),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 100,
                      left: -30,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.05),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 100,
                      right: -40,
                      child: Container(
                        width: 150,
                        height: 150,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.08),
                        ),
                      ),
                    ),

                    // Main content
                    SafeArea(
                      child: Center(
                        child: FadeTransition(
                          opacity: _fadeAnimation,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(height: 60),

                              // Enhanced stylized loading indicator
                              AnimatedBuilder(
                                animation: _pulseAnimation,
                                builder: (context, child) {
                                  return Transform.scale(
                                    scale: _pulseAnimation.value,
                                    child: Container(
                                      width: 100,
                                      height: 100,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: RadialGradient(
                                          colors: [
                                            Colors.white.withOpacity(0.1),
                                            Colors.white.withOpacity(0.05),
                                            Colors.transparent,
                                          ],
                                        ),
                                        border: Border.all(
                                          color: Colors.white.withOpacity(0.2),
                                          width: 2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color:
                                                Colors.white.withOpacity(0.1),
                                            blurRadius: 20,
                                            spreadRadius: 5,
                                          ),
                                        ],
                                      ),
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          // Outer ring
                                          SizedBox(
                                            width: 70,
                                            height: 70,
                                            child: CircularProgressIndicator(
                                              color:
                                                  Colors.white.withOpacity(0.3),
                                              strokeWidth: 2,
                                              strokeCap: StrokeCap.round,
                                            ),
                                          ),
                                          // Inner ring
                                          const SizedBox(
                                            width: 50,
                                            height: 50,
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 4,
                                              strokeCap: StrokeCap.round,
                                            ),
                                          ),
                                          // Center icon
                                          Container(
                                            width: 24,
                                            height: 24,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color:
                                                  Colors.white.withOpacity(0.9),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.white
                                                      .withOpacity(0.3),
                                                  blurRadius: 8,
                                                ),
                                              ],
                                            ),
                                            child: const Icon(
                                              Icons.groups,
                                              size: 14,
                                              color: Color(0xFF3f51b5),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),

                              const SizedBox(height: 32),

                              // Loading text
                              Text(
                                "Setting up your experience...",
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.7),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  bool _initialized = false;
  bool _isFirstTime = true; // Track if it's first time opening the app
  bool _checkingFirstTime =
      true; // Track if we're still checking first time status

  @override
  void initState() {
    super.initState();
    // Register to handle app lifecycle events
    WidgetsBinding.instance.addObserver(this);
    // Check if it's the first time opening the app
    _checkFirstTimeStatus();
    // Delay initialization to next frame to avoid blocking the UI
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeProviders();
    });
  }

  Future<void> _checkFirstTimeStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final hasSeenOnboarding = prefs.getBool('has_seen_onboarding') ?? false;

      if (mounted) {
        setState(() {
          _isFirstTime = !hasSeenOnboarding;
          _checkingFirstTime = false;
        });
      }
    } catch (e) {
      print('Error checking first time status: $e');
      if (mounted) {
        setState(() {
          _isFirstTime = true;
          _checkingFirstTime = false;
        });
      }
    }
  }

  Future<void> markOnboardingComplete() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('has_seen_onboarding', true);
      if (mounted) {
        setState(() {
          _isFirstTime = false;
        });
      }
    } catch (e) {
      print('Error marking onboarding complete: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _onAppResumed();
    }
  }

  void _onAppResumed() {
    if (_initialized) {
      // App is already initialized
      return;
    }
  }

  Future<void> _initializeProviders() async {
    if (_initialized) return;

    try {
      final authProvider =
          provider_pkg.Provider.of<AuthProvider>(context, listen: false);
      // Trigger auth initialization now that the UI is ready
      await authProvider.initializeAsync();

      // Only after auth is initialized, initialize user provider if authenticated
      if (mounted &&
          authProvider.isAuthenticated &&
          authProvider.user != null) {
        final userProvider =
            provider_pkg.Provider.of<UserProvider>(context, listen: false);
        userProvider.loadUserData(authProvider.user!.uid);
      }

      // Initialize panic button service
      if (mounted) {
        final safeButtonProvider = provider_pkg.Provider.of<SafeButtonProvider>(
            context,
            listen: false);

        // Initialize the panic button service with dependencies
        PanicButtonService().initialize(safeButtonProvider, context);

        // Initialize chat notification manager for authenticated users
        if (authProvider.isAuthenticated) {
          await chatNotificationManager.initialize();
          await chatNotificationManager.startMonitoringAllChats();
        }

        // Global SafeWalk monitoring initialization will be implemented here
      }

      if (mounted) {
        setState(() {
          _initialized = true;
        });
      }
    } catch (e) {
      print('Error during app initialization: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get the theme from the ThemeProvider
    final themeProvider = provider_pkg.Provider.of<ThemeProvider>(context);

    return MaterialApp(
      title: 'The Meet App',
      debugShowCheckedModeBanner: false,
      theme: themeProvider.theme,
      home: provider_pkg.Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          // Show loading while checking first time status or initializing
          if (_checkingFirstTime || !_initialized) {
            // Get theme colors if available, otherwise fallback to a simple color
            final primaryColor = themeProvider.currentCustomTheme
                    ?.colorCategories['Primary Colors']?['Primary Color'] ??
                Theme.of(context).primaryColor;

            return Container(
              decoration: BoxDecoration(
                color: primaryColor,
              ),
              child: const Scaffold(
                backgroundColor: Colors.transparent,
                body: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'TheMeetApp',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                        ),
                      ),
                      SizedBox(height: 40),
                      CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                        // Make sure the progress indicator uses a color that's visible on the background
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          // Show onboarding if it's first time and user is not authenticated
          if (_isFirstTime && !authProvider.isAuthenticated) {
            return OnboardingScreen(
              onComplete: markOnboardingComplete,
            );
          }

          // Wrap the main content in a Stack with our lock overlay
          return Stack(
            children: [
              // Main app content
              authProvider.isAuthenticated
                  ? const MainNavigationBar()
                  : const LoginPage(),

              // Screen lock overlay - it will only be visible when locked
              const ScreenLockOverlay(),
            ],
          );
        },
      ),
      routes: {
        '/onboarding': (context) =>
            OnboardingScreen(onComplete: markOnboardingComplete),
        '/login': (context) => const LoginPage(),
        '/home': (context) => const MainNavigationBar(),
        '/patrol-officer-home': (context) => const PatrolOfficerNavigationBar(),
        '/map': (context) {
          final args = ModalRoute.of(context)!.settings.arguments;
          if (args is Meet) {
            return MapScreen(meet: args, searchQuery: '');
          }
          return const Scaffold(body: Center(child: Text('No meet provided.')));
        },
        '/profile': (context) => const ProfilePage(),
        '/settings': (context) => const SettingsScreen(),
      },
    );
  }
}

// Custom painter for animated loading dots
class _LoadingDotsPainter extends CustomPainter {
  final double animationValue;

  _LoadingDotsPainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    const dotRadius = 2.0;
    const stepX = 40.0;
    const stepY = 40.0;

    // Create subtle animated dots for loading screen
    for (double x = 0; x < size.width; x += stepX) {
      for (double y = 0; y < size.height; y += stepY) {
        // Calculate distance from center for radius variation
        final centerX = size.width / 2;
        final centerY = size.height / 2;
        final distanceToCenter =
            sqrt(pow(x - centerX, 2) + pow(y - centerY, 2));
        final maxDistance = sqrt(pow(centerX, 2) + pow(centerY, 2));
        final normalizedDistance = distanceToCenter / maxDistance;

        // Create gentle wave animation with distance-based offset
        final waveOffset =
            (animationValue * 2 * pi) + (normalizedDistance * pi);
        final dx = x + sin((x / size.width * 2 * pi) + waveOffset) * 6;
        final dy = y + cos((y / size.height * 2 * pi) + waveOffset) * 6;

        // Ensure radius is always positive and subtle
        final radiusVariation = sin(waveOffset) * 0.5;
        final animatedRadius = (dotRadius + radiusVariation).clamp(0.5, 3.0);

        // Ensure opacity is always valid and subtle
        final opacityVariation = sin(waveOffset + pi / 4) * 0.08;
        final animatedOpacity = (0.12 + opacityVariation).clamp(0.04, 0.2);

        final animatedPaint = Paint()
          ..color = Colors.white.withOpacity(animatedOpacity);

        // Only draw if coordinates are valid
        if (dx.isFinite && dy.isFinite && animatedRadius > 0) {
          canvas.drawCircle(Offset(dx, dy), animatedRadius, animatedPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LoadingDotsPainter oldDelegate) {
    return animationValue != oldDelegate.animationValue;
  }
}
