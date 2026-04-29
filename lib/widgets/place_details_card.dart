// =============================================================================
// Карточка с детальной информацией о выбранной точке.
// =============================================================================
//
// Этот виджет ничего не знает про карту: он принимает на вход уже выбранный
// `Place` и просто рисует карточку. Такое разделение упрощает переиспользование
// (карточку можно показать в другом месте) и тестирование (можно прогнать
// её в `widget_test` без всей логики карты).
// =============================================================================

import 'package:flutter/material.dart';

import '../models/place.dart';

/// Карточка детальной информации о месте.
///
/// Показывается на экране [MapScreen] поверх карты (через `Stack`) после
/// того, как пользователь нажал на маркер. Закрывается крестиком в углу
/// или повторным нажатием на тот же маркер.
class PlaceDetailsCard extends StatelessWidget {
  /// Данные точки, для которой показывается карточка.
  final Place place;

  /// Колбэк закрытия карточки (нажатие на крестик).
  /// Логика «что именно происходит при закрытии» живёт в [MapScreen],
  /// сюда мы её не тащим — поэтому передаём как функцию.
  final VoidCallback onClose;

  const PlaceDetailsCard({
    super.key,
    required this.place,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    // Достаём текущую тему один раз и переиспользуем её для всех текстов.
    // Так шрифты и цвета будут согласованы с системой (Material 3).
    final theme = Theme.of(context);

    return Card(
      // Скругляем верхние углы, чтобы карточка визуально «выезжала» снизу.
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      // Большая тень — чтобы карточка казалась поднятой над картой.
      elevation: 12,
      // Убираем стандартные отступы у карточки — мы сами управляем `Padding`.
      margin: EdgeInsets.zero,
      child: SafeArea(
        // SafeArea гарантирует, что нижний край карточки не залезет
        // под home indicator на iPhone и под системные жесты на Android.
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          // Column с `mainAxisSize.min` — чтобы карточка занимала ровно
          // столько вертикального места, сколько нужно её содержимому.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- «Ушко» сверху, как у iOS bottom sheet ----------------
              // Не функционально, но визуально подсказывает: «это карточка,
              // её можно сдвинуть/закрыть». Чисто эстетическая деталь.
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // ---- Заголовок: иконка категории + название + крестик -----
              Row(
                children: [
                  // Иконка категории в цветном круглом фоне.
                  CircleAvatar(
                    backgroundColor: _categoryColor(place.category)
                        .withValues(alpha: 0.15),
                    foregroundColor: _categoryColor(place.category),
                    child: Icon(_categoryIcon(place.category)),
                  ),
                  const SizedBox(width: 12),
                  // `Expanded` — чтобы длинное имя не выпихивало крестик.
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          place.name,
                          style: theme.textTheme.titleLarge,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          place.address,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Крестик закрытия. `IconButton` уже включает в себя
                  // правильную область нажатия (минимум 48 dp по гайдлайнам).
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Закрыть',
                    onPressed: onClose,
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // ---- Рейтинг звёздами --------------------------------------
              _RatingRow(rating: place.rating),

              const SizedBox(height: 12),

              // ---- Описание ----------------------------------------------
              Text(
                place.description,
                style: theme.textTheme.bodyMedium,
              ),

              const SizedBox(height: 16),

              // ---- Кнопка-«заглушка» (для демонстрации) ------------------
              // В реальном приложении здесь мог бы быть «построить маршрут»
              // или «добавить в избранное». Сейчас просто SnackBar.
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.directions),
                  label: const Text('Построить маршрут'),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Маршрут до «${place.name}» — здесь будет интеграция '
                          'с навигатором. Пока это мок.',
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Возвращает иконку для конкретной категории.
  /// Вынесено в отдельный метод — потому что в `build()` оно бы загромождало код,
  /// а так легко расширить новой категорией: добавили `case` — получили иконку.
  IconData _categoryIcon(PlaceCategory category) {
    switch (category) {
      case PlaceCategory.restaurant:
        return Icons.restaurant;
      case PlaceCategory.park:
        return Icons.park;
      case PlaceCategory.museum:
        return Icons.museum;
      case PlaceCategory.landmark:
        return Icons.location_city;
    }
  }

  /// Цвет, ассоциированный с категорией. Используется для фона иконки
  /// в карточке и для самого маркера на карте (см. MapScreen).
  Color _categoryColor(PlaceCategory category) {
    switch (category) {
      case PlaceCategory.restaurant:
        return Colors.redAccent;
      case PlaceCategory.park:
        return Colors.green;
      case PlaceCategory.museum:
        return Colors.deepPurple;
      case PlaceCategory.landmark:
        return Colors.orange;
    }
  }
}

/// Маленький приватный виджет (имя начинается с подчёркивания, поэтому
/// он невидим для других файлов). Рисует строку из 5 звёзд + число рейтинга.
class _RatingRow extends StatelessWidget {
  final double rating;

  const _RatingRow({required this.rating});

  @override
  Widget build(BuildContext context) {
    // Целое число «полных» звёзд.
    final fullStars = rating.floor();
    // Есть ли половинка после полных звёзд (если дробная часть >= 0.25).
    final hasHalf = (rating - fullStars) >= 0.25 &&
        (rating - fullStars) < 0.75;
    // Сколько звёзд должно быть полностью «полных» с учётом округления вверх,
    // если дробная часть >= 0.75.
    final adjustedFull =
        (rating - fullStars) >= 0.75 ? fullStars + 1 : fullStars;

    return Row(
      children: [
        // Рисуем 5 иконок — заполненная / половинка / пустая.
        for (var i = 0; i < 5; i++)
          Icon(
            i < adjustedFull
                ? Icons.star
                : (i == adjustedFull && hasHalf
                    ? Icons.star_half
                    : Icons.star_border),
            color: Colors.amber,
            size: 20,
          ),
        const SizedBox(width: 6),
        Text(
          rating.toStringAsFixed(1),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}
