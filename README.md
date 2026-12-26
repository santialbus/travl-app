# Travl

**Travl** es una app colaborativa para planificar viajes en grupo: itinerario por días, gastos compartidos, checklist, mapa de destinos e invitaciones. Está construida con Flutter y funciona como PWA y como app nativa.

Web / PWA: [https://travvl.vercel.app/](https://travvl.vercel.app/)

## Funcionalidades principales

- **Timeline colaborativo** por días, con reordenación drag & drop y movimiento de actividades entre días.
- **Actividades** de tipo vuelo, transporte, comida, bar, lugar, hotel, nota y gasto. Los vuelos admiten número de vuelo y enlaces de seguimiento.
- **Ubicaciones con mapas**: búsqueda de lugares reales con Nominatim (OpenStreetMap), coordenadas y apertura en la app de mapas preferida.
- **Gastos multi-moneda** (EUR, USD, GBP, JPY, CNY) con conversión, balances por persona y liquidaciones.
- **Checklist** compartida del viaje.
- **Mapa OSM** de los destinos de tus viajes, con marcadores y vista previa.
- **Invitaciones** por código (`TRVL-…`) o código QR.
- **Roles**: host, co-host y miembro, con permisos distintos para editar, invitar o borrar.
- **Modo claro / oscuro** y **5 idiomas**: español, inglés, alemán, francés y japonés.
- **Uso offline** con persistencia local de Firestore y aviso de sincronización pendiente.
- **Splash animado** al arrancar.
- Autenticación con email/contraseña, Google y restablecimiento de contraseña.

## Stack técnico

- Flutter / Dart
- Firebase Auth, Cloud Firestore y Firebase Storage
- Riverpod para el estado
- go_router para la navegación
- flutter_map + teselas de OpenStreetMap
- Nominatim para geocoding y autocompletado de lugares
- flutter_local_notifications, connectivity_plus, mobile_scanner / qr_flutter

## Estructura de carpetas

```text
lib/
  main.dart
  app.dart
  firebase_options.dart
  core/
    constants/          # rutas, Firebase y constantes de la app
    localization/       # AppStrings (en, es, de, fr, ja)
    providers/          # tema, idioma, conectividad, geocoding, búsqueda de lugares
    routes/
    services/           # Nominatim, mapas, preferencias
    theme/
    utils/
    widgets/            # ResponsiveBody, indicador offline, etc.
  features/
    auth/               # login, registro, reset de contraseña
    splash/             # splash animado
    home/
      presentation/
        pages/home_page.dart
        widgets/
          trips_tab.dart
          map_tab.dart
          profile_tab.dart
          map/          # mapa OSM, marcadores, selector y preview
          profile/      # cabecera, ajustes, avatar y diálogos
    trip/
      data/             # datasources, modelos y repositorios
      domain/           # entidades, cálculo de gastos y casos de uso
      presentation/
        pages/          # dashboard, timeline, gastos, checklist, crear viaje
        providers/
        widgets/
          add_activity_bottom_sheet.dart
          location_autocomplete_field.dart
          expenses/     # resumen, filas, vacío y alta/edición de gastos
    notifications/
    shared/
test/                   # tests unitarios y de widget
web/                    # PWA (manifest, iconos, splash)
```

Las pantallas grandes (`expenses_page.dart`, `profile_tab.dart` y `map_tab.dart`) están partidas en widgets más pequeños dentro de `widgets/expenses/`, `widgets/profile/` y `widgets/map/`.

## Requisitos

- Flutter SDK compatible con Dart `>=3.0.0 <4.0.0` (canal stable recomendado)
- Un dispositivo, emulador o Chrome para web
- Proyecto Firebase ya configurado en el repositorio (`lib/firebase_options.dart` y `android/app/google-services.json`)

Comprueba el entorno con:

```bash
flutter doctor
```

## Cómo ejecutar

```bash
flutter pub get
flutter run
```

Para web:

```bash
flutter run -d chrome
```

## Análisis y tests

```bash
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
```

## Compilar

```bash
flutter build web
flutter build apk
flutter build ios
flutter build windows
```

`flutter build ios` requiere macOS y Xcode. `flutter build windows` requiere el toolchain de Windows.

## Firebase

La app se inicializa en `lib/main.dart` con `DefaultFirebaseOptions.currentPlatform`.

Si clonas el repo para un entorno propio:

1. Crea o reutiliza un proyecto en [Firebase Console](https://console.firebase.google.com/).
2. Activa Authentication (email/contraseña y Google), Cloud Firestore y Storage.
3. Regenera la configuración con FlutterFire CLI:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

Eso actualiza `lib/firebase_options.dart` y los ficheros nativos (`google-services.json`, `GoogleService-Info.plist`, etc.). No subas claves privadas ni cambies el proyecto de producción sin necesidad.

Nominatim (OpenStreetMap) se usa para geocoding y sugerencias de lugares. Las peticiones llevan un `User-Agent` propio y el autocompletado aplica debounce para respetar el límite de uso del servicio.
