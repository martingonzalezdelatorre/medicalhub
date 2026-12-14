// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get tituloApp => 'MedicalHub';

  @override
  String get reintentar => 'Reintentar';

  @override
  String get errorConexion =>
      'No se ha podido conectar con el servidor. Compruebe su conexión e inténtelo de nuevo.';

  @override
  String get errorInesperado => 'Se ha producido un error inesperado.';

  @override
  String get sinDatos => 'No hay datos para mostrar.';

  @override
  String get listaVacia => 'Todavía no hay elementos.';

  @override
  String versionEntorno(String version, String entorno) {
    return 'Versión $version · $entorno';
  }

  @override
  String get loginTitulo => 'Iniciar sesión';

  @override
  String get campoCorreo => 'Correo electrónico';

  @override
  String get campoContrasena => 'Contraseña';

  @override
  String get campoCodigoMfa => 'Código de verificación (6 dígitos)';

  @override
  String get botonEntrar => 'Entrar';

  @override
  String get mfaRequeridoAviso =>
      'Introduzca el código de su aplicación autenticadora.';

  @override
  String get olvideContrasena => '¿Ha olvidado su contraseña?';

  @override
  String get olvideTitulo => 'Recuperar contraseña';

  @override
  String get olvideInstrucciones =>
      'Introduzca su correo electrónico y le enviaremos un enlace para elegir una contraseña nueva.';

  @override
  String get botonEnviarEnlace => 'Enviar enlace';

  @override
  String get olvideEnviado =>
      'Si existe una cuenta con ese correo, recibirá en unos minutos un mensaje con el enlace para restablecer la contraseña. Revise también la carpeta de correo no deseado.';

  @override
  String get volverAlLogin => 'Volver a iniciar sesión';

  @override
  String get restablecerTitulo => 'Restablecer contraseña';

  @override
  String get restablecerInstrucciones =>
      'Elija una contraseña nueva para su cuenta (mínimo 12 caracteres).';

  @override
  String get campoCodigoCorreo => 'Código del correo';

  @override
  String get campoContrasenaNueva => 'Contraseña nueva';

  @override
  String get campoRepetirContrasena => 'Repita la contraseña';

  @override
  String get validaContrasenasIguales => 'Las contraseñas no coinciden';

  @override
  String get botonRestablecer => 'Restablecer contraseña';

  @override
  String get restablecerHecho =>
      'Contraseña cambiada. Ya puede iniciar sesión.';

  @override
  String get restablecerPedirOtro => '¿El enlace ha caducado? Pida uno nuevo';

  @override
  String get validaObligatorio => 'Campo obligatorio';

  @override
  String get validaCorreo => 'Introduzca un correo válido';

  @override
  String validaLongitudMinima(int n) {
    return 'Mínimo $n caracteres';
  }

  @override
  String get validaCodigo => 'El código tiene 6 dígitos';

  @override
  String get mfaTitulo => 'Verificación en dos pasos';

  @override
  String get mfaInstrucciones =>
      'Escanee el código QR con su aplicación autenticadora e introduzca el código de 6 dígitos para activar la protección.';

  @override
  String get mfaClaveManual => 'O introduzca esta clave manualmente';

  @override
  String get botonActivar => 'Activar';

  @override
  String get botonCopiar => 'Copiar';

  @override
  String get copiado => 'Copiado al portapapeles';

  @override
  String get cerrarSesion => 'Cerrar sesión';

  @override
  String get menuInicio => 'Inicio';

  @override
  String get menuUsuarios => 'Usuarios';

  @override
  String get menuOrganizaciones => 'Sociedades';

  @override
  String bienvenida(String nombre) {
    return 'Hola, $nombre';
  }

  @override
  String get perfilSociedad => 'Sociedad';

  @override
  String get perfilRoles => 'Roles';

  @override
  String get perfilMfa => 'Verificación en dos pasos';

  @override
  String get mfaActiva => 'Activada';

  @override
  String get mfaInactiva => 'No activada';

  @override
  String get usuariosTitulo => 'Usuarios';

  @override
  String get nuevoUsuario => 'Nuevo usuario';

  @override
  String get campoNombre => 'Nombre completo';

  @override
  String get campoRoles => 'Roles';

  @override
  String get validaRol => 'Seleccione al menos un rol';

  @override
  String get botonGuardar => 'Guardar';

  @override
  String get botonCancelar => 'Cancelar';

  @override
  String get estadoActivo => 'Activo';

  @override
  String get estadoInactivo => 'Inactivo';

  @override
  String get accionDesactivar => 'Desactivar';

  @override
  String get accionActivar => 'Activar';

  @override
  String get accionReiniciarMfa => 'Reiniciar verificación en dos pasos';

  @override
  String get operacionRealizada => 'Operación realizada';

  @override
  String get organizacionesTitulo => 'Sociedades';

  @override
  String get nuevaOrganizacion => 'Nueva sociedad';

  @override
  String get campoNombreSociedad => 'Nombre de la sociedad';

  @override
  String get campoZonaHoraria => 'Zona horaria';

  @override
  String get campoMfaObligatorio =>
      'Exigir verificación en dos pasos a administradores y coordinadores';

  @override
  String get datosAdministrador => 'Administrador inicial';

  @override
  String get rolAdministradorPlataforma => 'Administrador de plataforma';

  @override
  String get rolAdministradorSociedad => 'Administrador general';

  @override
  String get rolCoordinadorMedico => 'Responsable de planificación';

  @override
  String get rolProfesionalSanitario => 'Profesional sanitario';

  @override
  String get rolResponsableCentro => 'Responsable de centro';

  @override
  String get rolRecursosHumanos => 'RRHH y Administración';

  @override
  String get menuProfesionales => 'Profesionales';

  @override
  String get menuCentros => 'Centros';

  @override
  String get menuCatalogos => 'Catálogos';

  @override
  String get editar => 'Editar';

  @override
  String get anadir => 'Añadir';

  @override
  String get quitar => 'Quitar';

  @override
  String get buscar => 'Buscar';

  @override
  String get soloActivos => 'Solo activos';

  @override
  String get campoDescripcion => 'Descripción';

  @override
  String get catEspecialidades => 'Especialidades';

  @override
  String get catCategorias => 'Perfiles';

  @override
  String get catTarifas => 'Tarifas por turno';

  @override
  String get tarifasAyuda =>
      'Coste de cada turno según el perfil que lo trabaja. Los turnos de un servicio se definen en su ficha.';

  @override
  String get tarifasServicio => 'Servicio';

  @override
  String get tarifasSinTurnos =>
      'Este servicio todavía no tiene turnos. Créelos en la ficha del servicio.';

  @override
  String get tarifasSinPerfiles =>
      'Primero cree algún perfil en la pestaña «Perfiles».';

  @override
  String get tarifasGestionarTurnos => 'Gestionar turnos del servicio';

  @override
  String get tarifasImporte => '€ por turno';

  @override
  String get tarifasGuardado => 'Tarifas guardadas';

  @override
  String get validaImporte => 'Importe no válido';

  @override
  String get catCompetencias => 'Competencias';

  @override
  String get catNuevo => 'Nuevo elemento';

  @override
  String get catEditar => 'Editar elemento';

  @override
  String get centrosTitulo => 'Centros';

  @override
  String get nuevoCentro => 'Nuevo centro';

  @override
  String get editarCentro => 'Editar centro';

  @override
  String get campoTipoCentro => 'Tipo de centro';

  @override
  String get campoDireccion => 'Dirección';

  @override
  String get campoResponsables => 'Responsables del centro';

  @override
  String get tipoHospital => 'Hospital';

  @override
  String get tipoClinica => 'Clínica';

  @override
  String get tipoCentroAmbulatorio => 'Centro ambulatorio';

  @override
  String get tipoOtro => 'Otro';

  @override
  String get serviciosTitulo => 'Servicios';

  @override
  String get nuevoServicio => 'Nuevo servicio';

  @override
  String get editarServicio => 'Editar servicio';

  @override
  String get campoCoordinador => 'Coordinador del servicio';

  @override
  String get sinCoordinador => 'Sin coordinador';

  @override
  String get campoCategoriasAdmitidas =>
      'Categorías admitidas (vacío = cualquiera)';

  @override
  String get campoCompetenciasRequeridas => 'Competencias requeridas';

  @override
  String get tiposTurnoTitulo => 'Tipos de turno';

  @override
  String get nuevoTipoTurno => 'Nuevo tipo de turno';

  @override
  String get editarTipoTurno => 'Editar tipo de turno';

  @override
  String get campoHoraInicio => 'Inicio';

  @override
  String get campoHoraFin => 'Fin';

  @override
  String get campoGuardia => 'Es guardia';

  @override
  String get cruzaMedianoche => 'termina al día siguiente';

  @override
  String duracionHoras(String horas) {
    return '$horas h';
  }

  @override
  String get requisitosTitulo => 'Requisitos de cobertura';

  @override
  String get editarRequisitos => 'Editar requisitos';

  @override
  String get campoNumeroProfesionales => 'Nº de profesionales';

  @override
  String get cualquierCategoria => 'Cualquier categoría';

  @override
  String get campoTipoTurno => 'Tipo de turno';

  @override
  String get sinElementos => 'Sin elementos';

  @override
  String get validaNumero => 'Número entre 1 y 50';

  @override
  String get validaJson => 'No es un JSON válido';

  @override
  String get profesionalesTitulo => 'Profesionales';

  @override
  String get nuevoProfesional => 'Nuevo profesional';

  @override
  String get editarProfesional => 'Editar profesional';

  @override
  String get campoApellidos => 'Apellidos';

  @override
  String get campoTelefono => 'Teléfono';

  @override
  String get campoColegiado => 'Nº de colegiado';

  @override
  String get campoCategoria => 'Perfil profesional';

  @override
  String get campoEspecialidades => 'Especialidades';

  @override
  String get campoCompetencias => 'Competencias y habilitaciones';

  @override
  String get campoServiciosAutorizados => 'Servicios autorizados';

  @override
  String get campoUsuarioVinculado => 'Usuario vinculado';

  @override
  String get sinUsuario => 'Sin usuario';

  @override
  String vigenteHasta(String fecha) {
    return 'Vigente hasta $fecha';
  }

  @override
  String get sinCaducidad => 'Sin caducidad';

  @override
  String get fijarCaducidad => 'Fijar caducidad';

  @override
  String get historial => 'Historial';

  @override
  String get historialVacio => 'Sin cambios registrados.';

  @override
  String get cerrar => 'Cerrar';

  @override
  String get datosContacto => 'Datos de contacto';

  @override
  String get sinContacto => 'Sin datos de contacto';

  @override
  String get menuPlanificacion => 'Planificación';

  @override
  String get menuMiPlanificacion => 'Mi planificación';

  @override
  String get menuMisTurnos => 'Mis turnos';

  @override
  String get menuMas => 'Más';

  @override
  String get eliminar => 'Eliminar';

  @override
  String get crear => 'Crear';

  @override
  String get cerrarMenu => 'Cerrar';

  @override
  String get vistaDia => 'Día';

  @override
  String get vistaSemana => 'Semana';

  @override
  String get vistaMes => 'Mes';

  @override
  String get vistaAgenda => 'Agenda';

  @override
  String get anterior => 'Anterior';

  @override
  String get siguiente => 'Siguiente';

  @override
  String get hoy => 'Hoy';

  @override
  String get filtroCentro => 'Centro';

  @override
  String get filtroServicio => 'Servicio';

  @override
  String get todos => 'Todos';

  @override
  String get soloSinCubrir => 'Solo sin cubrir';

  @override
  String get sinTurnos => 'Sin turnos';

  @override
  String resumenDia(int turnos, int sinCubrir) {
    return '$turnos turnos, $sinCubrir sin cubrir';
  }

  @override
  String plazasCubiertasSemantica(int cubiertas, int total) {
    return '$cubiertas de $total plazas cubiertas';
  }

  @override
  String faltanProfesionales(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Faltan $n profesionales',
      one: 'Falta 1 profesional',
    );
    return '$_temp0';
  }

  @override
  String sobranProfesionales(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Sobran $n profesionales',
      one: 'Sobra 1 profesional',
    );
    return '$_temp0';
  }

  @override
  String dispAprobadaAsignada(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Disponibilidad aprobada: asignado automáticamente a $n turnos',
      one: 'Disponibilidad aprobada: asignado automáticamente a 1 turno',
    );
    return '$_temp0';
  }

  @override
  String get dispAprobadaSinTurnos =>
      'Disponibilidad aprobada. Se asignará sola cuando existan los turnos de esos días.';

  @override
  String get dashSemaforoTitulo => 'Cobertura por turno';

  @override
  String get dashSemaforoVerde => 'En su tope';

  @override
  String get dashSemaforoAmarillo => 'Faltan profesionales';

  @override
  String get dashSemaforoRojo => 'Pasados del tope';

  @override
  String get dashSemaforoAtencion => 'Turnos que requieren atención';

  @override
  String asignarProfesional(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Asignar profesional ($n plazas libres)',
      one: 'Asignar profesional (1 plaza libre)',
    );
    return '$_temp0';
  }

  @override
  String plazasLibres(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n plazas libres',
      one: '1 plaza libre',
    );
    return '$_temp0';
  }

  @override
  String get sinNecesidades =>
      'Este turno no tiene necesidades de cobertura definidas.';

  @override
  String get eliminarTurno => 'Eliminar turno';

  @override
  String get confirmaEliminarTurno =>
      'Se eliminará el turno con sus necesidades y asignaciones.';

  @override
  String get candidatosTitulo => 'Candidatos';

  @override
  String get asignar => 'Asignar';

  @override
  String plazasCubiertasDe(int cubiertas, int total) {
    return '$cubiertas/$total plazas cubiertas';
  }

  @override
  String get nombreOpcional => 'Nombre (opcional)';

  @override
  String get campoDesde => 'Desde';

  @override
  String get campoHasta => 'Hasta';

  @override
  String get anadirTurno => 'Añadir turno';

  @override
  String get exportarCsv => 'Exportar CSV';

  @override
  String get csvCopiado =>
      'Este dispositivo no permite descargar archivos: el CSV se ha copiado al portapapeles.';

  @override
  String get errores => 'Errores (impiden publicar)';

  @override
  String validaRango(int min, int max) {
    return 'Número entre $min y $max';
  }

  @override
  String get ausenciaVacaciones => 'Vacaciones';

  @override
  String get ausenciaAsuntosPropios => 'Asuntos propios';

  @override
  String get ausenciaPermiso => 'Permiso';

  @override
  String get ausenciaFormacion => 'Formación';

  @override
  String get ausenciaBajaTemporal => 'Baja temporal';

  @override
  String get ausenciaOtro => 'Otro';

  @override
  String get ausenciaSolicitada => 'Solicitada';

  @override
  String get ausenciaAprobada => 'Aprobada';

  @override
  String get ausenciaRechazada => 'Rechazada';

  @override
  String get ausenciaCancelada => 'Cancelada';

  @override
  String get dispDisponible => 'Disponible';

  @override
  String get dispBloqueo => 'No disponible (bloqueo)';

  @override
  String get dispPrefiere => 'Prefiere';

  @override
  String get dispEvita => 'Prefiere evitar';

  @override
  String get dispPendiente => 'Pendiente de aprobación';

  @override
  String get todosLosDias => 'Todos los días';

  @override
  String get registrarAusencia => 'Registrar ausencia';

  @override
  String get solicitarAusencia => 'Solicitar ausencia';

  @override
  String get campoTipoAusencia => 'Tipo de ausencia';

  @override
  String get campoProfesional => 'Profesional';

  @override
  String get campoComentarioOpcional => 'Comentario (opcional)';

  @override
  String get avisoSinDatosSalud => 'No incluya datos de salud ni diagnósticos.';

  @override
  String get aprobarAlRegistrar => 'Aprobar al registrar';

  @override
  String get registrar => 'Registrar';

  @override
  String get solicitar => 'Solicitar';

  @override
  String get declararDisponibilidad => 'Declarar disponibilidad';

  @override
  String get campoTipoDisponibilidad => 'Tipo';

  @override
  String get campoDiasSemana => 'Días de la semana';

  @override
  String get campoTipoTurnoOpcional => 'Tipo de turno (opcional)';

  @override
  String get cualquierTurno => 'Cualquier turno';

  @override
  String get campoHospital => 'Hospital';

  @override
  String get cualquierHospital => 'Cualquier hospital';

  @override
  String get campoTurnoDia => 'Turno en esos días';

  @override
  String get seccionPeriodo => 'Periodo';

  @override
  String get seccionDiasTurno => 'Días y turno';

  @override
  String get diasLaborables => 'Lun–Vie';

  @override
  String get diasFinSemana => 'Fin de semana';

  @override
  String get diasTodosAtajo => 'Todos';

  @override
  String get seccionHospitales => 'Hospitales, días y turnos';

  @override
  String get anadirHospital => 'Añadir otro hospital';

  @override
  String get hospitalYaElegido =>
      'No se puede crear esa disponibilidad porque ese hospital ya se ha elegido en esta selección.';

  @override
  String get anadirFranja => 'Añadir otros días y turnos';

  @override
  String get quitarBloque => 'Quitar';

  @override
  String get todosLosTurnos => 'Todos los turnos';

  @override
  String get turnosEnLosDias => 'Turnos en esos días';

  @override
  String get sinTurnosPropios =>
      'No tiene servicios autorizados con turnos definidos: la declaración se aplicará a cualquier hospital.';

  @override
  String get avisoAusenciaSolicitada => 'Ausencia solicitada';

  @override
  String get avisoAusenciaRegistrada => 'Ausencia registrada';

  @override
  String get resumenTitulo => 'Resumen';

  @override
  String get disponibilidadDeclarada => 'Disponibilidad declarada';

  @override
  String get avisoDisponibilidad =>
      'Las declaraciones solo cuentan para la planificación cuando las aprueba la coordinación.';

  @override
  String get declarar => 'Declarar';

  @override
  String get menuMiDisponibilidad => 'Mi disponibilidad';

  @override
  String get menuAusencias => 'Ausencias';

  @override
  String get misAusencias => 'Mis ausencias';

  @override
  String get misDeclaraciones => 'Mis declaraciones';

  @override
  String get sinAusencias => 'No hay ausencias.';

  @override
  String get sinDeclaraciones => 'No hay declaraciones.';

  @override
  String get sinVacantes => 'No hay vacantes.';

  @override
  String get ausTabSolicitudes => 'Ausencias';

  @override
  String get ausTabVacantes => 'Vacantes';

  @override
  String get ausTabDisponibilidad => 'Disponibilidad';

  @override
  String get accionAprobar => 'Aprobar';

  @override
  String get accionRechazar => 'Rechazar';

  @override
  String get accionCancelarAusencia => 'Cancelar';

  @override
  String get accionRetirar => 'Retirar';

  @override
  String get accionCubrir => 'Buscar sustituto';

  @override
  String get motivoObligatorio => 'Motivo (obligatorio)';

  @override
  String get motivoOpcional => 'Motivo (opcional)';

  @override
  String turnosAfectados(int n) {
    return 'Turnos afectados: $n';
  }

  @override
  String vacantesCreadas(int n) {
    return 'Ausencia aprobada. Vacantes creadas: $n';
  }

  @override
  String get vacanteCubierta => 'Vacante cubierta';

  @override
  String vacanteAusente(String nombre) {
    return 'Ausente: $nombre';
  }

  @override
  String get estadoVacanteAbierta => 'Abierta';

  @override
  String get estadoVacanteCubierta => 'Cubierta';

  @override
  String get estadoVacanteCancelada => 'Cancelada';

  @override
  String diasNumero(int n) {
    return '$n días';
  }

  @override
  String get filtroTodas => 'Todas';

  @override
  String get ofertasTitulo => 'Ofertas de sustitución';

  @override
  String get sinOfertas => 'No hay ofertas de sustitución.';

  @override
  String get ofertaAceptar => 'Aceptar';

  @override
  String get ofertaRechazar => 'Rechazar';

  @override
  String get ofertaEstadoPendiente => 'Pendiente de respuesta';

  @override
  String get ofertaEstadoAceptada => 'Aceptada, pendiente de aprobación';

  @override
  String get ofertaEstadoRechazada => 'Rechazada';

  @override
  String get ofertaEstadoAprobada => 'Aprobada';

  @override
  String get ofertaEstadoDenegada => 'Denegada';

  @override
  String get ofertaEstadoRetirada => 'Retirada';

  @override
  String get ofertaEstadoCaducada => 'Caducada';

  @override
  String get ofertaEstadoCerrada => 'Cerrada';

  @override
  String get ofrecerTurno => 'Ofrecer turno';

  @override
  String get ofrecerTitulo => 'Ofrecer la vacante';

  @override
  String get ofrecerPlazo => 'Plazo para responder, en horas (opcional)';

  @override
  String get ofrecerEnviar => 'Enviar oferta';

  @override
  String get ofrecerSeleccion => 'Elija a quién ofrecérsela (máximo 10).';

  @override
  String get accionDenegar => 'Denegar';

  @override
  String get accionRetirarOferta => 'Retirar oferta';

  @override
  String get accionAprobarSustitucion => 'Aprobar sustitución';

  @override
  String get ofertasEnviadas => 'Ofertas enviadas';

  @override
  String ofertaCaduca(String fecha) {
    return 'Caduca el $fecha';
  }

  @override
  String ofertaOfrecidaPor(String nombre) {
    return 'Ofrecida por $nombre';
  }

  @override
  String get sustitucionAprobada => 'Sustitución aprobada';

  @override
  String get notificaciones => 'Notificaciones';

  @override
  String get sinNotificaciones => 'No tiene notificaciones.';

  @override
  String get marcarTodasLeidas => 'Marcar todas como leídas';

  @override
  String get menuInformes => 'Informes';

  @override
  String get informesTabHoras => 'Horas';

  @override
  String get informesTabRegistro => 'Registro de horas';

  @override
  String get informesTabCobertura => 'Cobertura';

  @override
  String get colPlanificadas => 'Planificadas';

  @override
  String get colNocturnas => 'Nocturnas';

  @override
  String get colRegistradas => 'Registradas';

  @override
  String get colAjustes => 'Ajustes';

  @override
  String get colEfectivas => 'Efectivas';

  @override
  String get colTurnos => 'Turnos';

  @override
  String get colGuardias => 'Guardias';

  @override
  String get colTotal => 'Total';

  @override
  String get informesTabCostes => 'Costes';

  @override
  String get informesCostesNota =>
      'Coste de los turnos asignados a la tarifa de su tipo de turno y perfil, más los turnos extra aprobados a su precio por hora, por servicio. Quien trabaja en varios servicios cuenta en cada uno, pero una sola vez en el total. «Sin tarifa» cuenta los turnos a los que falta precio; suman 0 €.';

  @override
  String get colProfesionales => 'Profesionales';

  @override
  String get colHoras => 'Horas';

  @override
  String get colCosteTurnos => 'Coste turnos';

  @override
  String get colCosteExtras => 'Coste turnos extra';

  @override
  String get colCosteTotal => 'Coste total';

  @override
  String get colCostePorHora => '€/hora';

  @override
  String get colSinTarifa => 'Sin tarifa';

  @override
  String get informesDesgloseTitulo => 'Ordinarias, guardias y extraordinarias';

  @override
  String get informesDesgloseNota =>
      '«Plan.» son las horas de los turnos asignados y «efect.» las horas registradas más ajustes. Las extraordinarias efectivas incluyen los turnos extra aprobados, que son horas ya trabajadas y no planificadas; los pendientes o rechazados no cuentan.';

  @override
  String get colOrdinariasPlan => 'Ordinarias plan.';

  @override
  String get colGuardiasPlan => 'Guardias plan.';

  @override
  String get colExtraordinariasPlan => 'Extraord. plan.';

  @override
  String get colOrdinariasEfec => 'Ordinarias efect.';

  @override
  String get colGuardiasEfec => 'Guardias efect.';

  @override
  String get colExtraordinariasEfec => 'Extraord. efect.';

  @override
  String get colTurnosExtraAprobados => 'Turnos extra aprobados';

  @override
  String get colPlazas => 'Plazas';

  @override
  String get colCubiertas => 'Cubiertas';

  @override
  String get colLibres => 'Libres';

  @override
  String get colPorcentaje => '% cobertura';

  @override
  String get colVacantes => 'Vacantes';

  @override
  String get registrarHoras => 'Registrar horas';

  @override
  String get ajustarHoras => 'Ajustar';

  @override
  String get horaInicioReal => 'Inicio real';

  @override
  String get horaFinReal => 'Fin real';

  @override
  String get ajusteMinutos => 'Minutos (+/−)';

  @override
  String get ajusteMotivo => 'Motivo (mínimo 10 caracteres)';

  @override
  String get sinRegistroHoras => 'Sin registrar';

  @override
  String get horasGuardadas => 'Horas guardadas';

  @override
  String get ajusteGuardado => 'Ajuste guardado';

  @override
  String get ajusteInvalido =>
      'Indique minutos distintos de cero y un motivo de al menos 10 caracteres.';

  @override
  String get filtroTodos => 'Todos';

  @override
  String get sinDatosPeriodo => 'No hay datos en este periodo.';

  @override
  String get dashCoberturaTitulo => 'Cobertura de los próximos 14 días';

  @override
  String dashPlazasCubiertas(int c, int t) {
    return '$c de $t plazas cubiertas';
  }

  @override
  String get dashPendientes => 'Pendientes';

  @override
  String get dashVacantes => 'Vacantes abiertas';

  @override
  String get dashAusencias => 'Ausencias por decidir';

  @override
  String get dashOfertas => 'Sustituciones por aprobar';

  @override
  String get dashDisponibilidades => 'Disponibilidades por aprobar';

  @override
  String get dashSinCubrir => 'Próximos turnos sin cubrir';

  @override
  String dashLibres(int n) {
    return '$n libre(s)';
  }

  @override
  String get dashProximosTurnos => 'Mis próximos turnos';

  @override
  String get dashHorasMes => 'Horas planificadas este mes';

  @override
  String get dashSinProximos => 'No tiene turnos próximos.';

  @override
  String get dashOfertasPendientes => 'Ofertas de sustitución pendientes';

  @override
  String get misHoras => 'Mis horas (últimos 30 días)';

  @override
  String get rolResponsableHospital => 'Responsable de hospital';

  @override
  String get menuTurnosExtra => 'Turnos extra';

  @override
  String get rolSoloLectura => 'Solo lectura';

  @override
  String get campoSituacion => 'Situación';

  @override
  String get situacionActivo => 'Activo';

  @override
  String get situacionBaja => 'De baja';

  @override
  String get situacionExcedencia => 'Excedencia';

  @override
  String get campoFechaIncorporacion => 'Fecha de incorporación';

  @override
  String get botonElegirFecha => 'Elegir fecha';

  @override
  String get campoTipoContrato => 'Tipo de contrato o vínculo';

  @override
  String get campoJornadaSemanal => 'Jornada contratada (h/semana)';

  @override
  String get campoHorasObjetivoMes => 'Horas objetivo al mes';

  @override
  String get campoPreferencias => 'Disponibilidad habitual y preferencias';

  @override
  String get campoObservaciones => 'Observaciones administrativas';

  @override
  String get campoNaturalezaTurno => 'Tipo de turno';

  @override
  String get naturalezaOrdinario => 'Ordinario';

  @override
  String get naturalezaExtraordinario => 'Extraordinario';

  @override
  String get naturalezaGuardiaPresencia => 'Guardia de presencia';

  @override
  String get naturalezaGuardiaLocalizada => 'Guardia localizada';

  @override
  String get campoDescansoMinutos => 'Descanso o pausa (minutos)';

  @override
  String get campoColorTurno => 'Color en el calendario';

  @override
  String get menuAuditoria => 'Registro de actividad';

  @override
  String get auditoriaAyuda =>
      'Quién cambió cada turno, ausencia, regla o tarifa, y cuándo.';

  @override
  String get quienTrabajaHoy => '¿Quién trabaja hoy?';

  @override
  String get nadieHoy => 'Hoy no tiene turnos.';

  @override
  String get sinCompaneros => 'Sin más compañeros en este turno';

  @override
  String get accesoMiCalendario => 'Mi calendario';

  @override
  String get accesoCambiarTurno => 'Cambiar turno';

  @override
  String get accesoMisHoras => 'Mis horas';

  @override
  String get descargarMiCalendario => 'Añadir a mi calendario';

  @override
  String get calendarioDescargado =>
      'Calendario descargado. Ábralo para añadir sus turnos.';

  @override
  String get miTelefono => 'Mi teléfono';

  @override
  String get guardado => 'Guardado';

  @override
  String get descargaNoDisponible =>
      'La descarga directa no está disponible en este dispositivo; use la versión web.';

  @override
  String get campoDiasVacaciones => 'Días de vacaciones al año';

  @override
  String saldoVacaciones(int restantes, int anual) {
    return 'Vacaciones: quedan $restantes de $anual días';
  }

  @override
  String saldoDetalle(int aprobadas, int pendientes) {
    return 'Aprobados: $aprobadas · Pendientes de aprobar: $pendientes';
  }

  @override
  String get panelProfesionales => 'Profesionales';

  @override
  String get arrastraAyuda =>
      'Arrastre un nombre hasta un turno para asignarlo. Marque varios para asignarlos a la vez.';

  @override
  String get turnoCompleto => 'Este turno ya tiene todas las plazas cubiertas.';

  @override
  String asignadoA(String nombre) {
    return '$nombre asignado/a al turno';
  }

  @override
  String movidoA(String nombre) {
    return '$nombre cambiado/a de turno';
  }

  @override
  String get deshacer => 'Deshacer';

  @override
  String get importarPersonal => 'Importar personal';

  @override
  String get importar => 'Importar';

  @override
  String get importarAyuda =>
      'Pegue las filas copiadas de Excel (o un CSV) con las columnas: nombre, apellidos, email, teléfono, nº de colegiado y categoría. La categoría debe existir en los catálogos.';

  @override
  String importadosN(int n) {
    return 'Profesionales creados: $n';
  }

  @override
  String importarErrorFila(int fila, String motivo) {
    return 'Fila $fila: $motivo';
  }

  @override
  String asignadosN(int n) {
    return 'Asignados: $n';
  }

  @override
  String noAsignados(String nombres) {
    return 'sin plaza o no válidos: $nombres';
  }

  @override
  String get campoDocumento => 'DNI / NIE (opcional)';

  @override
  String get campoDocumentoAyuda =>
      'Dato personal: solo lo ve el administrador general.';

  @override
  String get menuCambiosTurno => 'Cambios de turno';

  @override
  String get cambiosAyuda =>
      'Pida a un compañero que cubra su turno o proponga un intercambio. El cuadrante solo cambia cuando el compañero acepta y la planificación lo autoriza.';

  @override
  String get cambiosPorAutorizar => 'Pendientes de autorizar';

  @override
  String get cambiosMisSolicitudes => 'Mis solicitudes';

  @override
  String get sinCambios => 'No hay solicitudes.';

  @override
  String get cambioPedir => 'Pedir un cambio';

  @override
  String get cambioEnviar => 'Enviar solicitud';

  @override
  String get cambioEnviado => 'Solicitud enviada al compañero.';

  @override
  String get cambioAceptado => 'Has aceptado el cambio.';

  @override
  String get cambioAprobado => 'Cambio de turno aplicado.';

  @override
  String get cambioCancelar => 'Retirar solicitud';

  @override
  String get cambioSinTurnos => 'No tiene turnos futuros que cambiar.';

  @override
  String get cambioTurnoACeder => 'Turno que quiere cambiar';

  @override
  String get cambioCompanero => 'Compañero';

  @override
  String get cambioATroqueDe => 'A cambio de';

  @override
  String get cambioSoloCeder => 'Nada (que lo cubra él/ella)';

  @override
  String get cambioEstadoPendienteCompanero => 'Espera al compañero';

  @override
  String get cambioEstadoPendienteAutorizacion => 'Pendiente de autorizar';

  @override
  String get cambioEstadoAprobado => 'Aplicado';

  @override
  String get cambioEstadoAprobadoAuto => 'Aplicado (automático)';

  @override
  String get cambioEstadoRechazado => 'Rechazado';

  @override
  String get cambioEstadoDenegado => 'No autorizado';

  @override
  String get cambioEstadoCancelado => 'Retirado';

  @override
  String get cambiosAprobacionAuto => 'Aprobación automática';

  @override
  String get cambiosAprobacionAutoAyuda =>
      'Si el compañero acepta y se cumplen todas las reglas, el cambio se aplica sin esperar a la planificación.';

  @override
  String cambioCede(String turno) {
    return 'Cede: $turno';
  }

  @override
  String cambioRecibe(String turno) {
    return 'Recibe: $turno';
  }

  @override
  String cambioMotivo(String texto) {
    return 'Motivo: $texto';
  }

  @override
  String cambioRespuesta(String texto) {
    return 'Respuesta: $texto';
  }

  @override
  String get cambioAceptar => 'Aceptar';

  @override
  String get menuIncidencias => 'Incidencias';

  @override
  String get incidenciasAyuda =>
      'Retrasos, faltas, salidas anticipadas y cambios de última hora. La planificación recibe un aviso y las da por resueltas.';

  @override
  String get incidenciaRegistrar => 'Registrar incidencia';

  @override
  String get incidenciaRegistrada => 'Incidencia registrada.';

  @override
  String get incidenciaResolver => 'Resolver';

  @override
  String get incidenciaAbierta => 'Abierta';

  @override
  String get incidenciaResuelta => 'Resuelta';

  @override
  String get incidenciaTipo => 'Tipo';

  @override
  String get incidenciaProfesional => 'Profesional afectado';

  @override
  String get incidenciaSinProfesional => 'Sin profesional concreto';

  @override
  String get incidenciaDescripcion => 'Qué ha ocurrido';

  @override
  String get incidenciaSinSalud => 'No incluya datos de salud.';

  @override
  String get incidenciaRetraso => 'Retraso';

  @override
  String get incidenciaNoPresentado => 'No presentado';

  @override
  String get incidenciaSalidaAnticipada => 'Salida anticipada';

  @override
  String get incidenciaCambioUltimaHora => 'Cambio de última hora';

  @override
  String get incidenciaOtra => 'Otra';

  @override
  String get sinIncidenciasDia => 'No hay incidencias.';

  @override
  String get menuFichaje => 'Fichaje';

  @override
  String get fichajeSinTurno =>
      'No hay turno de fichaje: no tiene ningún turno asignado en este momento.';

  @override
  String fichajeTurnoActual(String turno) {
    return 'Turno: $turno';
  }

  @override
  String fichajeCentro(String centro) {
    return 'Centro: $centro';
  }

  @override
  String get fichajeEstadoEnCurso => 'Jornada en curso';

  @override
  String get fichajeEstadoEnPausa => 'En pausa';

  @override
  String get fichajeEstadoCerrado => 'Jornada cerrada';

  @override
  String fichajeDesde(String hora) {
    return 'Desde las $hora';
  }

  @override
  String fichajeTrabajado(String tiempo) {
    return 'Trabajado: $tiempo';
  }

  @override
  String fichajePausas(String tiempo) {
    return 'Pausas: $tiempo';
  }

  @override
  String get fichajeEntrada => 'Fichar entrada';

  @override
  String get fichajeEntradaExtra => 'Fichar igualmente (sin turno)';

  @override
  String get fichajeSinTurnoExtra =>
      'Puede fichar igualmente como excepción: el fichaje quedará marcado como «sin turno asignado» para que la coordinación lo revise y, si procede, se computará como turno extra pendiente de aprobación.';

  @override
  String get fichajePausa => 'Pausa';

  @override
  String get fichajeReanudar => 'Reanudar';

  @override
  String get fichajeSalida => 'Fichar salida';

  @override
  String get fichajeRegistrado => 'Fichaje registrado';

  @override
  String get fichajeFueraDeZona =>
      'Se ha registrado fuera de la zona del centro. La coordinación podrá revisarlo.';

  @override
  String get fichajeSinUbicacion => 'Registrado sin ubicación.';

  @override
  String get fichajeUbicacionNoDisponible =>
      'No se ha podido obtener su ubicación (permiso denegado, GPS desactivado o sin señal). ¿Desea fichar sin ubicación?';

  @override
  String get fichajeFicharSinUbicacion => 'Fichar sin ubicación';

  @override
  String get fichajeUbicacionAviso =>
      'Al fichar se registra su ubicación solo en la entrada y la salida, para comprobar que está en el centro.';

  @override
  String get fichajeHistorial => 'Mis fichajes recientes';

  @override
  String get fichajeSinHistorial =>
      'Aún no hay fichajes en los últimos 7 días.';

  @override
  String get fichajeFueraDeZonaEtiqueta => 'Fuera de zona';

  @override
  String fichajeUbicacionEntrada(String coordenadas) {
    return 'Entrada: $coordenadas';
  }

  @override
  String fichajeUbicacionSalida(String coordenadas) {
    return 'Salida: $coordenadas';
  }

  @override
  String get fichajeCoordenadasCopiadas => 'Coordenadas copiadas';

  @override
  String get cambiosPendientes => 'Pendientes';

  @override
  String get cambiosHistorial => 'Historial';

  @override
  String get cambioPasoCompanero => 'Compañero';

  @override
  String get cambioPasoPlanificacion => 'Planificación';

  @override
  String get cambioPasoAplicado => 'Aplicado';

  @override
  String get informesTabRetribuciones => 'Retribuciones';

  @override
  String get informesRetribucionesNota =>
      'Los autónomos (cuenta propia) cobran por turnos: se suma la tarifa de cada turno del periodo. Los contratados (cuenta ajena) cobran su salario bruto mensual, tal como figura en la ficha y sin prorratear al periodo; sus turnos no se valoran. En ambos, los turnos extra aprobados se valoran a su precio por hora. Este informe no depende del filtro de servicio.';

  @override
  String get retribBloqueAutonomos => 'Autónomos';

  @override
  String get retribBloqueContratados => 'Contratados';

  @override
  String get retribBloqueSinClasificar => 'Sin clasificar';

  @override
  String get retribSinClasificarAyuda =>
      'Estos profesionales no tienen régimen. Indique si son autónomos o contratados en su ficha para ver su retribución.';

  @override
  String get retribGrupoOtros => 'Otros';

  @override
  String get colImporteTurnos => 'Importe turnos';

  @override
  String get colSalarioMensual => 'Salario bruto mensual';

  @override
  String get colTurnosExtraImporte => 'Turnos extra';

  @override
  String get retribTotalGeneral => 'Total general';

  @override
  String retribAvisoSinSalario(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n contratados sin salario informado',
      one: '1 contratado sin salario informado',
    );
    return '$_temp0';
  }

  @override
  String retribAvisoSinTarifa(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n turnos sin tarifa (cuentan 0 €)',
      one: '1 turno sin tarifa (cuenta 0 €)',
    );
    return '$_temp0';
  }

  @override
  String get campoRegimen => 'Régimen';

  @override
  String get regimenAutonomo => 'Autónomo (cuenta propia)';

  @override
  String get regimenContratado => 'Contratado (cuenta ajena)';

  @override
  String get regimenSinClasificar => 'Sin clasificar';

  @override
  String get campoSalarioMensual => 'Salario bruto mensual (€)';

  @override
  String get campoSalarioMensualAyuda => 'Solo lo ve el administrador general';

  @override
  String get campoRango => 'Rango profesional';

  @override
  String get campoRangoAyuda =>
      'Agrupa los perfiles en los informes de personal';

  @override
  String get rangoSinAsignar => 'Sin asignar';

  @override
  String get rangoMedico => 'Médicos';

  @override
  String get rangoEnfermeria => 'Enfermeras';

  @override
  String get rangoCelador => 'Celadores';
}
