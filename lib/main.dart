// =============================================================================
// Точка входа в приложение.
// =============================================================================
//
// В этом файле НЕТ бизнес-логики и НЕТ вёрстки. Его задача — настроить
// глобальные вещи (тема, заголовок, локали) и показать первый экран.
// Вся «начинка» живёт в lib/screens/, lib/widgets/, lib/data/, lib/models/.
// =============================================================================

import 'package:flutter/material.dart';

import 'screens/map_screen.dart';

/// Точка входа Dart-приложения. Flutter вызывает её один раз при запуске.
void main() {
  // runApp вставляет наш корневой виджет в дерево и запускает рендер-цикл.
  runApp(const KumbelMapApp());
}

/// Корневой виджет приложения. `MaterialApp` настраивает Navigator,
/// тему, локализацию и т.д.
class KumbelMapApp extends StatelessWidget {
  const KumbelMapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Заголовок, который виден в задачах ОС (Android task switcher).
      title: 'Kumbel Map Sample',
      // Прячем серую плашку «DEBUG» в правом верхнем углу — на демо
      // студентам это лишний визуальный шум.
      debugShowCheckedModeBanner: false,
      // Material 3 включаем явно (в новых версиях Flutter это и так
      // дефолт, но писать явно — хорошая привычка).
      theme: ThemeData(
        useMaterial3: true,
        // Цветовая схема, сгенерированная из «зерна» — одного цвета.
        // Удобно: меняешь seed → получаешь согласованную палитру для
        // всех виджетов (кнопок, карточек, AppBar и т.д.).
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E88E5),
        ),
      ),
      // Стартовый экран приложения.
      home: const MapScreen(),
    );
  }
}
