import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../shared/errores_red.dart';
import '../domain/evento.dart';
import '../domain/mascota.dart';
import 'mascotas_repository.dart';

/// Implementación remota de [MascotasRepository] sobre Supabase (Postgrest).
///
/// No hay persistencia local de negocio: las tablas `mascotas` y `eventos`
/// viven en el backend y solo se mantienen en memoria como caché de lectura
/// (los getters del contrato son síncronos), recargada con [cargar].
class MascotasRepositorySupabase extends MascotasRepository {
  // El constructor recibe el cliente de Supabase (la conexión a internet).
  // Si no le pasan uno, usa el que se creó en main() con Supabase.initialize.
  // ("??" = "si no hay, usa este otro")
  MascotasRepositorySupabase({sb.SupabaseClient? cliente})
    : _supabase = cliente ?? sb.Supabase.instance.client;

  final sb.SupabaseClient _supabase;

  // ── LA MEMORIA (caché) ──
  // El repositorio guarda una COPIA de los datos en estas listas.
  // Así las pantallas pueden leer al instante, sin esperar a internet cada vez.
  // La verdad está en Supabase; esto es una copia para leer rápido.
  List<Mascota> _mascotas = [];
  List<Evento> _eventos = [];
  bool _cargando = false;
  String? _errorCarga;

  // ── LECTORES (getters) ──
  // Las pantallas leen las listas con estos. "List.unmodifiable" entrega una
  // copia que NO se puede modificar, para que nadie la dañe desde afuera.
  @override
  List<Mascota> get mascotas => List.unmodifiable(_mascotas);

  @override
  List<Evento> get eventos => List.unmodifiable(_eventos);

  @override
  bool get cargando => _cargando;

  @override
  String? get errorCarga => _errorCarga;

  /// Descarga los datos del usuario de Supabase (o los limpia si cerró
  /// sesión). Lo llama `main()` al arrancar y al cambiar la sesión, y la
  /// UI al reintentar. Un fallo de red no la rompe: queda en [errorCarga].
  @override
  Future<void> cargar() async {
    // ¿Quién está conectado? Si nadie inició sesión, usuario es null.
    final usuario = _supabase.auth.currentUser;
    if (usuario == null) {
      // Sin sesión: se vacía todo y se avisa a las pantallas.
      _mascotas = [];
      _eventos = [];
      _cargando = false;
      _errorCarga = null;
      // "¡cambió algo, redibujen!"
      notifyListeners();
      return;
    }
    // Empieza la descarga: se prende "cargando" para que salga el spinner.
    _cargando = true;
    _errorCarga = null;
    notifyListeners();
    try {
      
      // ESTA ES LA "CONSULTA" (lo que en Kotlin era el DAO con @Query).
      // Se lee de corrido, como una frase:
      //   "de la tabla 'mascotas', selecciona todo,
      //    donde user_id sea el del usuario, ordenado por id".
      final filasMascotas = await _supabase
          .from('mascotas')
          .select()
          .eq('user_id', usuario.id)
          .order('id');
      final filasEventos = await _supabase
          .from('eventos')
          .select()
          .eq('user_id', usuario.id)
          .order('fecha');
      // Lo que llega son "filas" (texto de la tabla). Cada una se convierte en
      // un objeto Mascota/Evento con las funciones traductoras de abajo.
      // Es como un .map { } de Kotlin.
      _mascotas = [for (final fila in filasMascotas) _mascotaDesde(fila)];
      _eventos = [for (final fila in filasEventos) _eventoDesde(fila)];
      _errorCarga = null;
    } catch (e) {
      // Los datos previos (si los hay) se conservan: solo se informa el
      // fallo para que la pantalla ofrezca el reintento.
      _errorCarga = mensajeDeErrorRed(e);
    } finally {
      // "finally" corre SIEMPRE, haya salido bien o mal:
      // se apaga "cargando" y se avisa a las pantallas.
      _cargando = false;
      notifyListeners();
    }
  }

  // Recorre la lista hasta encontrar la mascota con ese id. Si no hay, null.
  @override
  Mascota? mascotaPorId(int id) {
    for (final m in _mascotas) {
      if (m.id == id) return m;
    }
    return null;
  }

  // Filtra los eventos que pertenecen a esa mascota.
  @override
  List<Evento> eventosDeMascota(int mascotaId) =>
      _eventos.where((e) => e.mascotaId == mascotaId).toList();

  // Eventos que todavía no se hicieron, ordenados por fecha y luego por hora.
  @override
  List<Evento> get pendientes {
    final lista = _eventos.where((e) => !e.hecho).toList()
      ..sort((a, b) {
        // ".." = "y además, a esa misma lista, ordénala".
        final porFecha = a.fecha.compareTo(b.fecha);
        if (porFecha != 0) return porFecha; // Si las fechas son distintas, manda la fecha
        // Si la fecha es igual, se desempata por hora.
        // Sin hora va después de los que sí tienen (ASC con null al final).
        final ha = a.horaMinutos, hb = b.horaMinutos;
        if (ha == null && hb == null) return 0;
        if (ha == null) return 1;
        if (hb == null) return -1;
        return ha.compareTo(hb);
      });
    return lista;
  }

  @override
  Evento? eventoPorId(int id) {
    for (final e in _eventos) {
      if (e.id == id) return e;
    }
    return null;
  }

  // ═══════════════════════════════════════════════════════════════
  // GUARDAR / EDITAR / BORRAR MASCOTAS
  // Siempre el mismo patrón en 2 pasos:
  //   1. Hacer el cambio en INTERNET (Supabase)
  //   2. Hacer el mismo cambio en la MEMORIA y avisar con notifyListeners
  // ═══════════════════════════════════════════════════════════════

  // Esta es la que llama el botón "Listo ✓" cuando la mascota es NUEVA.
  @override
  Future<int> guardarMascota(Mascota mascota) async {
    // Paso 0: ¿hay sesión? Si no, lanza un error (ver _requerirUsuario).
    final usuario = _requerirUsuario();

    // Paso 1: insertar en internet.
    //   .insert(...)  → crea la fila nueva
    //   .select()     → "devuélveme lo que acabas de crear"
    //                   (para saber el id que le asignó la tabla)
    //   .single()     → "es una sola fila"
    final fila = await _supabase
        .from('mascotas')
        .insert(_filaMascota(mascota, usuario.id))
        .select()
        .single();

    // Paso 2: convertir la fila a Mascota y agregarla a la memoria.
    // "[..._mascotas, guardada]" = copia de la lista con una más al final
    // (como "lista + elemento" de Kotlin).
    final guardada = _mascotaDesde(fila);
    _mascotas = [..._mascotas, guardada];
    notifyListeners();
    return guardada.id;
  }

  // EDITAR una mascota que ya existe (la llama el modo editar).
  @override
  Future<void> updatePet(Mascota mascota) async {
    // Paso 1: en internet, "actualiza la fila de 'mascotas'
    // donde id sea el de esta mascota".
    // Aquí NO se pasa el usuario, porque el dueño de la mascota no cambia.
    await _supabase
        .from('mascotas')
        .update(_filaMascota(mascota))
        .eq('id', mascota.id);

    // Paso 2: en la memoria, reemplazar la mascota vieja por la nueva.
    // indexWhere = "dime en qué posición está". Si no la encuentra da -1.
    final i = _mascotas.indexWhere((m) => m.id == mascota.id);
    if (i != -1) {
      _mascotas = [..._mascotas]..[i] = mascota;
      notifyListeners();
    }
  }

  @override
  Future<int> guardarEvento(Evento evento) async {
    final usuario = _requerirUsuario();
    final fila = await _supabase
        .from('eventos')
        .insert(_filaEvento(evento, usuario.id))
        .select()
        .single();
    final guardado = _eventoDesde(fila);
    _eventos = [..._eventos, guardado];
    notifyListeners();
    return guardado.id;
  }

  @override
  Future<void> actualizarEvento(Evento evento) async {
    await _supabase
        .from('eventos')
        .update(_filaEvento(evento, null))
        .eq('id', evento.id);
    final i = _eventos.indexWhere((e) => e.id == evento.id);
    if (i != -1) {
      _eventos = [..._eventos]..[i] = evento;
      notifyListeners();
    }
  }

  @override
  Future<void> eliminarEvento(int id) async {
    await _supabase.from('eventos').delete().eq('id', id);
    _eventos = _eventos.where((e) => e.id != id).toList();
    notifyListeners();
  }

  @override
  Future<void> marcarEventoHecho(int id) async {
    await _supabase.from('eventos').update({'hecho': true}).eq('id', id);
    final i = _eventos.indexWhere((e) => e.id == id);
    if (i != -1) {
      _eventos = [..._eventos]..[i] = _eventos[i].copyWith(hecho: true);
      notifyListeners();
    }
  }

  @override
  Future<void> eliminarMascota(int id) async {
    // Paso 1: en internet, borra la fila.
    await _supabase.from('mascotas').delete().eq('id', id);
    // Paso 2: en la memoria, se queda con todas MENOS esa.
    _mascotas = _mascotas.where((m) => m.id != id).toList();
    // Y también se quitan los eventos de esa mascota.
    _eventos = _eventos.where((e) => e.mascotaId != id).toList();
    notifyListeners();
  }

  // Antes de guardar algo, se revisa que haya alguien con sesión iniciada.
  // Si no hay, se lanza un error con un mensaje claro.
  sb.User _requerirUsuario() {
    final usuario = _supabase.auth.currentUser;
    if (usuario == null) {
      throw const MascotasException('Tu sesión expiró. Vuelve a entrar.');
    }
    return usuario;
  }

  // --- Mapeo fila <-> dominio ---

  Map<String, dynamic> _filaMascota(Mascota m, [String? userId]) => {
    // "?userId" significa: "agrega esta clave SOLO si userId no es null".
    // Así, al editar, la columna user_id ni se envía.
    'user_id': ?userId,
    'nombre': m.nombre,
    'especie': m.especie,
    'raza': m.raza,
    'age_months': m.ageMonths,
    'foto_path': m.fotoPath,
    'peso_kg': m.pesoKg,
  };

  Map<String, dynamic> _filaEvento(Evento e, String? userId) => {
    'user_id': ?userId,
    'mascota_id': e.mascotaId,
    'tipo': e.tipo.name,
    'titulo': e.titulo,
    'fecha': _fecha(e.fecha),
    'hora_minutos': e.horaMinutos,
    'lugar': e.lugar,
    'notas': e.notas,
    'proxima': e.proxima == null ? null : _fecha(e.proxima!),
    'hecho': e.hecho,
    'veterinaria_id': e.veterinariaId,
  };

  // FILA → OBJETO: lo que llega de la tabla se convierte en Mascota.
  // "as int" / "as String" = "te aseguro que este dato es de ese tipo".
  // "as String?" con "?? ''" = "si viene vacío, usa un texto vacío".
  Mascota _mascotaDesde(Map<String, dynamic> fila) => Mascota(
    id: fila['id'] as int,
    nombre: fila['nombre'] as String,
    especie: fila['especie'] as String,
    raza: (fila['raza'] as String?) ?? '',
    ageMonths: _edadMesesDesde(fila),
    fotoPath: fila['foto_path'] as String?,
    pesoKg: (fila['peso_kg'] as num?)?.toDouble(),
  );

  /// `age_months` es la fuente de verdad. Si una fila antigua aún no tiene la
  /// columna rellenada, se calcula desde `fecha_nacimiento` (legado).
  int _edadMesesDesde(Map<String, dynamic> fila) {
    final meses = (fila['age_months'] as num?)?.toInt();
    // Si la columna nueva tiene un valor válido, se usa directo.
    if (meses != null && meses > 0) return meses;

    final textoFecha = fila['fecha_nacimiento'] as String?;
    if (textoFecha == null) return 1;
    return _mesesDesdeFecha(DateTime.parse(textoFecha));
  }

  /// Meses completos entre [nacimiento] y hoy (mínimo 1).
  // Cuenta cuántos meses pasaron entre el nacimiento y hoy.
  // "static" = no necesita datos del repositorio, es una cuenta suelta.
  static int _mesesDesdeFecha(DateTime nacimiento, {DateTime? hoy}) {
    final ahora = hoy ?? DateTime.now();
    var meses =
        (ahora.year - nacimiento.year) * 12 + (ahora.month - nacimiento.month);
    if (ahora.day < nacimiento.day) meses--;
    return meses < 1 ? 1 : meses;
  }

  Evento _eventoDesde(Map<String, dynamic> fila) => Evento(
    id: fila['id'] as int,
    mascotaId: fila['mascota_id'] as int,
    tipo: TipoEvento.values.byName(fila['tipo'] as String),
    titulo: fila['titulo'] as String,
    fecha: DateTime.parse(fila['fecha'] as String),
    horaMinutos: fila['hora_minutos'] as int?,
    lugar: fila['lugar'] as String?,
    notas: fila['notas'] as String?,
    proxima: fila['proxima'] == null
        ? null
        : DateTime.parse(fila['proxima'] as String),
    hecho: fila['hecho'] as bool,
    veterinariaId: fila['veterinaria_id'] as int?,
  );

  /// `date` de Postgres viaja como 'yyyy-MM-dd'.
  static String _fecha(DateTime f) =>
      '${f.year.toString().padLeft(4, '0')}-'
      '${f.month.toString().padLeft(2, '0')}-'
      '${f.day.toString().padLeft(2, '0')}';
}

/// Error de datos mostrado en las pantallas (sesión caída, red, etc.).
class MascotasException implements Exception {
  const MascotasException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}
