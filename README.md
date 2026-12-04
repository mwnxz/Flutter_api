# Справочник стран

Приложение Flutter для практической работы №4: загрузка сведений о странах через API Ninjas с помощью Dio.

## Запуск

1. Создайте API-ключ в личном кабинете API Ninjas.
2. Запустите из корня проекта, передав ключ без сохранения его в исходном коде:

```bash
flutter pub get
flutter run --dart-define=API_NINJAS_KEY=ВАШ_API_КЛЮЧ
```

При сборке APK используйте тот же параметр:

```bash
flutter build apk --dart-define=API_NINJAS_KEY=ВАШ_API_КЛЮЧ
```

На первом экране загружаются страны Европы. Список регионов включает Европу, Азию и Африку; поиск выполняется локально по полученным странам, доступна сортировка по названию и населению и повторная загрузка. В коде используются Dio, `AuthInterceptor`, `PrettyDioLogger` и GetIt.

В API Ninjas Country API запрос `name` ищет страну по названию, а не по региону/первой букве. Поэтому сервис делает запросы для небольшого фиксированного набора стран выбранного региона и отображает полученные ответы. Не добавляйте ключ в репозиторий или скриншоты.

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
