import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/sign_in_screen.dart';
import 'state/app_state.dart';
import 'theme/tokens.dart';

void main() {
  runApp(const TravelLifeBookApp());
}

class TravelLifeBookApp extends StatefulWidget {
  const TravelLifeBookApp({super.key, this.initialState});

  /// Test seam: inject pre-populated state. Production always starts empty.
  final AppState? initialState;

  @override
  State<TravelLifeBookApp> createState() => _TravelLifeBookAppState();
}

class _TravelLifeBookAppState extends State<TravelLifeBookApp> {
  late final AppState _state = widget.initialState ?? AppState();

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      child: MaterialApp(
        title: 'Travel Life Book',
        debugShowCheckedModeBanner: false,
        theme: tlbTheme(Brightness.light),
        darkTheme: tlbTheme(Brightness.dark),
        themeMode: ThemeMode.system,
        home: const SignInScreen(),
        builder: (context, child) {
          final light = Theme.of(context).brightness == Brightness.light;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
            child: child!,
          );
        },
      ),
    );
  }
}
