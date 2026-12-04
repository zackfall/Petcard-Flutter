# PetCard 🐾

Aplicación móvil de **salud para mascotas**: registra tus animales, agenda
eventos de salud (vacunas, controles, medicación, baños…), revísalos en un
calendario y recibe recordatorios. Backend en **Supabase** (datos en la nube,
sesión por usuario, Row Level Security) e interfaz en **Flutter** con Material 3.

> Proyecto académico — Desarrollo Móvil VII. Implementación en Flutter del
> equivalente a la app Android en Kotlin (MVVM + repositorios).

---

## Características

- **Inicio**: próximos eventos de salud e historial reciente.
- **Mascotas**: alta, edición, foto desde la galería y perfil con su historial.
- **Salud**: lista de eventos pendientes con un único FAB que despliega
  *Nuevo evento* / *Nueva veterinaria*.
- **Calendario**: grilla mensual con eventos por día y activación de
  recordatorios.
- **Veterinarias**: 2da entidad maestra (nombre, teléfono, dirección), opcional
  en cada evento.
- **Configuración**: modo claro/oscuro, notificaciones push, privacidad y
  acerca de.
- **Sesión**: ingreso/registro con Supabase Auth; la sesión (JWT) se guarda en
  el almacenamiento seguro del dispositivo.
- **Estados de carga y error** con reintento en todas las pantallas.
- **Diseño adaptable**: teléfono, tablet y escritorio (ver más abajo).

---

## Requisitos

- [Flutter](https://docs.flutter.dev/get-started/install) (SDK Dart `^3.13.7`).
- Un proyecto en [Supabase](https://supabase.com).
- Cuenta de Google para probar en dispositivo Android/iOS (o emulador).

---

## Configuración de Supabase

1. **Crea el proyecto** en Supabase y abre el **SQL Editor**.
2. **Ejecuta el esquema base** (`supabase/schema.sql`). Crea las tablas
   `mascotas` y `eventos`, sus índices y las políticas RLS. Es idempotente:
   se puede ejecutar más de una vez.
3. **Ejecuta la migración de veterinarias**
   (`supabase/migracion_veterinarias.sql`). Agrega la tabla `veterinarias`,
   la columna `eventos.veterinaria_id` y sus políticas RLS.
4. **Copia las credenciales**: en *Project Settings → API* toma la
   **Project URL** y la **anon public key**.

Las credenciales **no se guardan en el código**: se inyectan en tiempo de
compilación con `--dart-define` (las lee `lib/main.dart` mediante
`String.fromEnvironment`).

---

## Ejecución

```sh
flutter pub get

flutter run \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJ...
```

Si faltan los dos valores, la app arranca mostrando la pantalla
**«Falta configurar Supabase»** con el comando exacto, en vez de fallar en
runtime.

---

## Análisis y pruebas

```sh
flutter analyze --no-pub   # sin issues
flutter test --no-pub      # 48 pruebas verdes
```

Las pruebas usan dobles en memoria (`test/*_repository_impl.dart`,
`test/auth_falso.dart`): no tocan Supabase ni el almacenamiento del
dispositivo. `test/adaptable_test.dart` ensancha la superficie para ejercitar
el diseño en pantalla ancha.

---

## Arquitectura

MVVM + repositorios, organizado **por funcionalidad**. Cada feature expone un
contrato (interfaz) en `data/`, cuya implementación real habla con Supabase, y
una vista en `presentation/` que solo recibe **estado inmutable + callbacks**
(jamás un ViewModel):

```text
lib/
├── main.dart                  # arranque, inyección de dependencias (Provider)
├── shell/                     # go_router: rutas, AppBar + navegación adaptativa
│   ├── router.dart            #   rutas protegidas y redirecciones de sesión
│   ├── rutas.dart             #   catálogo de paths y títulos
│   ├── petcard_shell.dart     #   AppBar + barra de pestañas inferior
│   └── petcard_bottom_bar.dart
├── shared/                    # piezas transversales
│   ├── adaptable.dart         #   umbral de 900 dp + ContenidoAdaptable
│   ├── estado_carga.dart      #   carga / error con reintento / aviso
│   ├── colores_petcard.dart, fechas.dart, evento_ui.dart, …
├── notifications/             # recordatorios con flutter_local_notifications
└── features/
    ├── auth/                  # ingreso, registro, sesión (Supabase Auth)
    ├── inicio/                # próximos eventos + historial
    ├── mascotas/              # lista, agregar, perfil (dominio, data, UI)
    ├── eventos/               # pendientes y formulario Nuevo Evento
    ├── calendario/            # grilla mensual + recordatorios
    ├── veterinarias/          # 2da entidad maestra
    └── configuración/         # ajustes, privacidad, acerca de
```

Patrón por pantalla:

- **`*_page.dart` (contenedor)**: crea el ViewModel con Provider y traduce
  acciones en navegación/avisos.
- **`*_view_model.dart`**: estado inmutable (`*UiState`), validación y
  llamadas al repositorio.
- **`data/*_repository.dart`**: contrato. `*_repository_supabase.dart` es la
  implementación real; en pruebas se usa un doble en memoria.
- **`data/almacen_seguro.dart`**: guarda el token JWT con
  `flutter_secure_storage`.

### Navegación (go_router)

| Ruta | Pantalla | Notas |
|------|----------|-------|
| `/ingreso`, `/registro` | Acceso | fuera del shell |
| `/inicio`, `/mascotas`, `/eventos_pendientes`, `/calendario` | Pestañas | rutas raíz, sin botón atrás |
| `/perfil_mascota/:id` | Perfil | argumento en la ruta |
| `/nuevo_evento`, `/agregar_mascota`, `/veterinarias` | Formularios/listas | apiladas, con botón atrás |
| `/configuracion`, `/privacidad`, `/acerca` | Ajustes | apiladas |

Las rutas protegidas exigen sesión; sin ella el router manda al ingreso.

### Diseño adaptable

El umbral está en `lib/shared/adaptable.dart` (**900 dp**):

- **< 900 dp (teléfono)**: una sola columna, a todo el ancho disponible.
- **≥ 900 dp (tablet/escritorio)**: el contenido se acota y centra
  (`ContenidoAdaptable`), y pantallas como Inicio, Calendario y Mascotas
  pasan a **dos columnas**. Los formularios se limitan a 600 dp para no
  estirarse.

La navegación es siempre la **barra de pestañas inferior**, en cualquier
ancho de pantalla.

---

## Seguridad y datos

- Las tablas tienen **Row Level Security**: cada usuario solo ve y modifica
  sus filas (`auth.uid() = user_id`).
- La sesión viaja como **JWT** y se persiste cifrada en el almacenamiento
  seguro; la app no guarda usuarios ni contraseñas en local.
- No hay secretos en el repositorio: las credenciales entran por
  `--dart-define`.

### Tablas

| Tabla | Tipo | Relaciones |
|-------|------|-----------|
| `mascotas` | maestra | → `auth.users` |
| `veterinarias` | maestra | → `auth.users` |
| `eventos` | transaccional | → `mascotas` (obligatorio), → `veterinarias` (opcional) |

---

## Notificaciones

Los recordatorios usan `flutter_local_notifications` + `timezone`:
se programan al guardar un evento con próxima fecha (y en el Calendario al
alternar el aviso), y se cancelan si el evento se elimina o cambia.
