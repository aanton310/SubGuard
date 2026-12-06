# SubGuard

Aplicación nativa iOS 17+ en **Swift y SwiftUI** para gestionar, visualizar y recibir alertas precisas sobre la renovación de suscripciones digitales. 100% privada, sin cuentas ni anuncios.

## Arquitectura y Características
- **SwiftUI + MVVM + SwiftData:** Almacenamiento local privado con soporte opcional para iCloud (CloudKit) y almacenamiento compartido mediante **App Groups** (`group.com.subguard.app`).
- **Catálogo de +45 servicios (`ServiceCatalog`):** Plataformas de Streaming, Música, Gaming, Productividad e IA, Fitness y Otros, con colores oficiales HEX e iconos SF Symbols + creador de **Servicio Personalizado** (`ColorPicker`).
- **Notificaciones granulares (`UserNotifications`):** Hora y minuto exactos, múltiples antelaciones simultáneas (mismo día, 1d, 2d, 3d, 1 semana) y mensaje personalizado.
- **Analíticas (`Swift Charts`):** Gráfico de dona por categoría y proyección de gastos para los próximos 6 meses.
- **Ecosistema Apple:**
  - **WidgetKit (`SubGuardWidget`):** Widgets interactivos para pantalla de inicio (pequeño y mediano) y pantalla de bloqueo.
  - **App Intents / Siri:** Consultas rápidas de próxima renovación y gasto mensual.
  - **EventKit:** Exportación en un toque al Calendario de Apple.
  - **LocalAuthentication:** Bloqueo opcional con Face ID / Touch ID.

## Estructura del Proyecto
- `project.yml`: Definición XcodeGen con los targets `SubGuard`, `SubGuardWidget` y `SubGuardUITests`.
- `Shared/`: Modelos SwiftData (`Subscription`), catálogo (`ServiceCatalog`), contenedor compartido y datos de ejemplo (`PreviewData`).
- `Sources/`: Vistas SwiftUI, ViewModels, Servicios (`NotificationManager`, `CalendarManager`, `BiometricAuthManager`, `HapticManager`) e Intents de Siri.
- `WidgetExtension/`: Extensión WidgetKit (`SubGuardWidget`).
- `UITests/`: Suite de pruebas automatizadas y auditoría visual en Modo Claro y Oscuro (`SubGuardUITests`).
- `.github/workflows/ci-build-ipa.yml`: Pipeline CI/CD que ejecuta `SubGuardUITests` en simulador virtual antes de compilar `SubGuard-unsigned.ipa`.
