// =============================================================================
// Экран карты — главный экран приложения.
// =============================================================================
//
// Что здесь происходит на пальцах:
//   1) Рисуем `FlutterMap` — это виджет из пакета `flutter_map`, который
//      ведёт себя как «холст» для карты: сам считает зум/панорамирование,
//      а слои рисуют то, что нужно показать (тайлы, маркеры, линии и т.д.).
//   2) Поверх тайлового слоя добавляем слой маркеров (`MarkerLayer`).
//      Каждый маркер — это `Marker` со своим виджетом (у нас — иконка).
//   3) Когда пользователь тапает по маркеру, мы запоминаем выбранную точку
//      в state экрана и в `Stack`-е поверх карты показываем карточку.
//
// flutter_map vs Google Maps:
//   * flutter_map — pure-Dart, рисует тайлы (PNG-картинки 256×256 пикселей)
//     с любого OSM-совместимого сервера. Не нужен Google API key,
//     не нужны нативные SDK, билд весит меньше.
//   * Google Maps Flutter SDK — официальный и красивый, но требует
//     API key, биллинг и нативные плагины. Для учебной демки — оверкилл.
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../data/mock_places.dart';
import '../models/place.dart';
import '../widgets/place_details_card.dart';

/// Главный (и единственный) экран приложения.
///
/// Это `StatefulWidget`, потому что нам нужно хранить переменное состояние
/// (какая точка сейчас выбрана) и перестраивать UI при изменениях.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  // ===========================================================================
  // 1. Контроллер карты
  // ===========================================================================
  //
  // `MapController` позволяет программно управлять картой: сдвигать центр,
  // менять зум, читать текущие координаты камеры и т.д. Создаём один раз
  // в [initState] и обязательно освобождаем в [dispose] — иначе в логах
  // получим warning от Flutter про утечку слушателей.
  late final MapController _mapController;

  // ===========================================================================
  // 2. Текущая выбранная точка
  // ===========================================================================
  //
  // `null` означает «карточка не показана, ни один маркер не выбран».
  // При выборе маркера сюда записывается соответствующий `Place`,
  // а UI перестраивается через `setState`.
  Place? _selectedPlace;

  // ===========================================================================
  // 3. Стартовая позиция камеры
  // ===========================================================================
  //
  // Центр Алматы и зум 12.5 — так все 5 моковых точек гарантированно
  // помещаются на одном экране. Меняйте по вкусу.
  static const _initialCenter = LatLng(43.2389, 76.9450);
  static const _initialZoom = 12.5;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
  }

  @override
  void dispose() {
    // Закрываем стримы внутри MapController — иначе они могут продолжать
    // слать события уже мёртвому виджету.
    _mapController.dispose();
    super.dispose();
  }

  /// Хендлер тапа по маркеру.
  ///
  /// Делает три вещи:
  ///   1) Сохраняет выбранную точку в state.
  ///   2) Плавно центрирует карту на этой точке (чтобы маркер не оказался
  ///      под карточкой деталей в нижней половине экрана).
  ///   3) Триггерит ребилд через `setState`, чтобы карточка появилась.
  void _onMarkerTap(Place place) {
    setState(() {
      _selectedPlace = place;
    });
    // Сдвигаем камеру к маркеру. `move` мгновенный; для плавной анимации
    // можно использовать пакет flutter_map_animations или собственный Tween,
    // но в учебной демке хватит и резкого перехода.
    _mapController.move(place.location, 14.5);
  }

  /// Закрывает карточку (сбрасывает выбранную точку).
  void _closeDetails() {
    setState(() {
      _selectedPlace = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kumbel Map Sample'),
        // На iOS центрирование заголовка естественнее, чем выравнивание влево.
        centerTitle: true,
      ),
      // Stack нужен, чтобы карточка деталей лежала ПОВЕРХ карты,
      // а не отжимала её. Карта продолжает быть видимой и интерактивной.
      body: Stack(
        children: [
          // ---- Слой 1: сама карта ---------------------------------------
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _initialCenter,
              initialZoom: _initialZoom,
              // Жёсткие пределы зума: ниже 3 — не имеет смысла (вся Земля
              // уже видна), выше 18 — у тайл-сервера OSM просто нет тайлов.
              minZoom: 3,
              maxZoom: 18,
              // Тап в пустое место карты тоже закрывает карточку — так
              // привычнее пользователю (как «закрыть всплывающее окно»).
              onTap: (_, __) => _closeDetails(),
            ),
            children: [
              // ---- Тайловый слой -----------------------------------------
              //
              // urlTemplate — шаблон, по которому flutter_map собирает URL
              // для каждого тайла. {z}, {x}, {y} подставляются автоматически:
              //   z — уровень зума,
              //   x, y — индексы тайла в сетке для этого уровня зума.
              //
              // Важно: tile.openstreetmap.org — это публичный тайл-сервер
              // фонда OpenStreetMap. У него есть строгая политика
              // использования: https://operations.osmfoundation.org/policies/tiles/
              // В продакшене лучше поднять свой сервер или использовать
              // коммерческого провайдера (Mapbox, MapTiler, Stadia Maps).
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                // Обязательно идентифицируйте своё приложение — этого требует
                // та самая политика OSM (иначе вас могут заблокировать по UA).
                userAgentPackageName: 'com.kumbel.kumbel_map_sample',
                // Максимальный нативный зум — 19, но мы ограничились 18.
                maxZoom: 18,
              ),

              // ---- Слой маркеров ----------------------------------------
              //
              // MarkerLayer держит список Marker'ов и сам пересчитывает
              // их экранные позиции при сдвиге/зуме карты. Нам остаётся
              // только сгенерировать список из мок-данных.
              MarkerLayer(
                markers: [
                  for (final place in mockPlaces)
                    Marker(
                      point: place.location,
                      // Размер виджета маркера в логических пикселях.
                      // Должен покрывать всю иконку, иначе тапы по краям
                      // не будут регистрироваться.
                      width: 44,
                      height: 44,
                      // alignment.bottomCenter сдвигает «якорь» виджета
                      // в его нижнюю середину — так остриё иконки-«пина»
                      // указывает ровно в координату.
                      alignment: Alignment.bottomCenter,
                      child: _MarkerView(
                        place: place,
                        isSelected: _selectedPlace?.id == place.id,
                        onTap: () => _onMarkerTap(place),
                      ),
                    ),
                ],
              ),

              // ---- Атрибуция OpenStreetMap -------------------------------
              //
              // Лицензия ODbL требует указывать «© OpenStreetMap contributors»
              // в любом приложении, использующем тайлы или данные OSM.
              // RichAttributionWidget — стандартный готовый виджет
              // с «(i)» в углу и нужным копирайтом.
              const RichAttributionWidget(
                attributions: [
                  TextSourceAttribution(
                    '© OpenStreetMap contributors',
                  ),
                ],
              ),
            ],
          ),

          // ---- Слой 2: карточка деталей внизу --------------------------
          //
          // AnimatedSwitcher даёт нам плавное появление/исчезновение
          // карточки. Если `_selectedPlace == null`, мы возвращаем
          // SizedBox.shrink() — пустое место — и карточка анимированно уезжает.
          Align(
            alignment: Alignment.bottomCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              // Слайд снизу + плавное появление.
              transitionBuilder: (child, animation) {
                final offset = Tween<Offset>(
                  begin: const Offset(0, 1),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOut,
                ));
                return SlideTransition(
                  position: offset,
                  child: FadeTransition(opacity: animation, child: child),
                );
              },
              // ValueKey по id — обязателен, иначе AnimatedSwitcher
              // не поймёт, что один Place сменился другим, и не запустит
              // анимацию перехода между разными карточками.
              child: _selectedPlace == null
                  ? const SizedBox.shrink(key: ValueKey('empty'))
                  : PlaceDetailsCard(
                      key: ValueKey(_selectedPlace!.id),
                      place: _selectedPlace!,
                      onClose: _closeDetails,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Внутренний виджет — внешний вид одного маркера на карте.
///
/// Вынесен в отдельный private-класс, чтобы:
///   * не раздувать build-метод экрана;
///   * было удобно читать его как самодостаточный «компонент»;
///   * был отдельный stateless, который Flutter может эффективно перерисовать
///     только при изменении его параметров (а не всей карты).
class _MarkerView extends StatelessWidget {
  final Place place;
  final bool isSelected;
  final VoidCallback onTap;

  const _MarkerView({
    required this.place,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = _categoryColor(place.category);

    // GestureDetector ловит тап по всей области виджета.
    // Используем поведение `opaque`, чтобы тап регистрировался даже там,
    // где визуально прозрачно (вокруг иконки).
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedScale(
        // Когда маркер выбран — делаем его чуть больше. Маленькая, но
        // приятная анимация, помогает пользователю понять, что произошло.
        scale: isSelected ? 1.25 : 1.0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: Icon(
          Icons.location_on,
          color: color,
          size: 40,
          // Лёгкая тень — чтобы цветной маркер был контрастнее на любом фоне
          // карты (зелёные парки и серые улицы выглядят по-разному).
          shadows: const [
            Shadow(
              color: Colors.black54,
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
      ),
    );
  }

  /// Дублируем «категория → цвет» здесь, чтобы маркер мог быть
  /// самодостаточным и не зависел от карточки. В реальном проекте
  /// эту таблицу стоило бы вынести в одно место (например, в extension
  /// над enum-ом PlaceCategory).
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
