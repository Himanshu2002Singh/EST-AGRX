import 'package:flutter/material.dart';
import 'core/config/api_config.dart';
import 'core/services/auth_service.dart';
import 'core/services/language_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/category_onboarding_screens.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/onboarding_screen.dart';
import 'features/field_mapping/field_mapping_screen.dart';
import 'features/shell/main_shell_screen.dart';
import 'features/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiConfig.load();
  runApp(const FarmerApp());
}

class FarmerApp extends StatefulWidget {
  const FarmerApp({super.key});

  @override
  State<FarmerApp> createState() => _FarmerAppState();
}

class _FarmerAppState extends State<FarmerApp> {
  @override
  void initState() {
    super.initState();
    LanguageService.instance.init();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        final lang = LanguageService.instance;
        return MaterialApp(
          title: lang.tr('app_name'),
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          builder: (context, child) {
            return Directionality(
              textDirection: lang.textDirection,
              child: child ?? const SizedBox.shrink(),
            );
          },
          initialRoute: AppRoutes.splash,
          routes: {
            AppRoutes.splash: (context) => SplashScreen(
                  onFinished: () async {
                    final navigator = Navigator.of(context);
                    final user = await AuthService.instance.restoreSession();
                    if (user == null) {
                      navigator.pushReplacementNamed(AppRoutes.login);
                    } else {
                      if (user.languageCode.isNotEmpty) {
                        LanguageService.instance.setLanguage(user.languageCode);
                      }
                      if (user.isOnboarded) {
                        navigator.pushReplacementNamed(AppRoutes.home);
                      } else {
                        navigator.pushReplacementNamed(AppRoutes.onboarding);
                      }
                    }
                  },
                ),
            AppRoutes.login: (context) => LoginScreen(
                  onAuthSuccess: (user) {
                    if (user.languageCode.isNotEmpty) {
                      LanguageService.instance.setLanguage(user.languageCode);
                    }
                    final navigator = Navigator.of(context);
                    if (user.isOnboarded) {
                      navigator.pushReplacementNamed(AppRoutes.home);
                    } else {
                      navigator.pushReplacementNamed(AppRoutes.onboarding);
                    }
                  },
                ),
            AppRoutes.onboarding: (context) => OnboardingScreen(
                  onRegistrationComplete: () {
                    final role =
                        AuthService.instance.currentUser?.role ?? 'farmer';
                    final navigator = Navigator.of(context);
                    if (role == 'merchant') {
                      navigator.pushNamed(AppRoutes.onboardingMerchantCategory);
                    } else if (role == 'other') {
                      navigator.pushNamedAndRemoveUntil(
                        AppRoutes.home,
                        (route) => false,
                      );
                    } else {
                      navigator.pushNamed(AppRoutes.onboardingFarmerCategories);
                    }
                  },
                ),
            AppRoutes.onboardingFarmerCategories: (context) =>
                FarmerCategoryFlowScreen(
                  isOnboarding: true,
                  onDone: () {
                    Navigator.of(context).pushNamed(
                      AppRoutes.onboardingFieldMapping,
                    );
                  },
                ),
            AppRoutes.onboardingMerchantCategory: (context) =>
                MerchantCategoryScreen(
                  isOnboarding: true,
                  onDone: () {
                    Navigator.of(context).pushNamedAndRemoveUntil(
                      AppRoutes.home,
                      (route) => false,
                    );
                  },
                ),
            AppRoutes.onboardingFieldMapping: (context) => FieldMappingScreen(
                  isOnboarding: true,
                  onCompleteOnboarding: () {
                    Navigator.of(context).pushNamedAndRemoveUntil(
                      AppRoutes.home,
                      (route) => false,
                    );
                  },
                ),
            AppRoutes.home: (context) => MainShellScreen(
                  onSignOut: () async {
                    final navigator = Navigator.of(context);
                    await AuthService.instance.signOut();
                    navigator.pushNamedAndRemoveUntil(
                      AppRoutes.login,
                      (route) => false,
                    );
                  },
                ),
          },
        );
      },
    );
  }
}

class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String login = '/login';
  static const String onboarding = '/onboarding';
  static const String onboardingFarmerCategories =
      '/onboarding/farmer-categories';
  static const String onboardingMerchantCategory =
      '/onboarding/merchant-category';
  static const String onboardingFieldMapping = '/onboarding/field-mapping';
  static const String home = '/home';
}
