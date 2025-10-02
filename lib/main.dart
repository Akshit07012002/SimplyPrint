import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'data/repositories/sticker_repository.dart';
import 'data/services/firebase_auth_service.dart';
import 'data/services/sticker_logging_service.dart';
import 'presentation/bloc/sticker/sticker_bloc.dart';
import 'presentation/bloc/sticker/sticker_event.dart';
import 'presentation/bloc/barcode/barcode_bloc.dart';
import 'presentation/bloc/app/app_bloc.dart';
import 'presentation/bloc/app/app_event.dart';
import 'presentation/bloc/app/app_state.dart';
import 'presentation/bloc/auth/auth_bloc.dart';
import 'presentation/bloc/auth/auth_state.dart';
import 'presentation/screens/home_screen.dart';
import 'presentation/screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Force camera permission request on startup to register with iOS
  try {
    await Permission.camera.request();
    print('Camera permission requested on startup');
  } catch (e) {
    print('Error requesting camera permission: $e');
  }
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<StickerRepository>(
          create: (context) => StickerRepository(),
        ),
        RepositoryProvider<FirebaseAuthService>(
          create: (context) => FirebaseAuthService(),
        ),
        RepositoryProvider<StickerLoggingService>(
          create: (context) => StickerLoggingService(),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AppBloc>(
            create: (context) => AppBloc()..add(AppStarted()),
          ),
          BlocProvider<AuthBloc>(
            create: (context) => AuthBloc(
              authService: context.read<FirebaseAuthService>(),
              loggingService: context.read<StickerLoggingService>(),
            ),
          ),
          BlocProvider<StickerBloc>(
            create: (context) => StickerBloc(
              repository: context.read<StickerRepository>(),
            )..add(StickerFormInitialized()),
          ),
          BlocProvider<BarcodeBloc>(
            create: (context) => BarcodeBloc(),
          ),
        ],
        child: BlocBuilder<AppBloc, AppState>(
          builder: (context, appState) {
            if (appState is AppReady) {
              return BlocBuilder<AuthBloc, AuthState>(
                builder: (context, authState) {
                  return MaterialApp(
                    title: 'Simply Print - Logistics',
                    theme: appState.isDarkMode ? ThemeData.dark() : ThemeData.light(),
                    home: _getHomeScreen(authState),
                    debugShowCheckedModeBanner: false,
                  );
                },
              );
            }
            return MaterialApp(
              home: Scaffold(
                body: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Initializing Simply Print...'),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _getHomeScreen(AuthState authState) {
    if (authState is AuthAuthenticated) {
      return const HomeScreen();
    } else if (authState is AuthLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Signing in...'),
            ],
          ),
        ),
      );
    } else {
      return const LoginScreen();
    }
  }
}
