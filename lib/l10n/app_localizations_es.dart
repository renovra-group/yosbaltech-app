// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get loginWelcome => 'Bienvenido';

  @override
  String get loginSubtitle => 'Inicia sesión para continuar';

  @override
  String get chooseProfile => 'Elige tu perfil';

  @override
  String get roleCustomer => 'Cliente';

  @override
  String get roleVendor => 'Vendedor';

  @override
  String get roleAdmin => 'Administrador';

  @override
  String get emailLabel => 'Correo electrónico';

  @override
  String get passwordLabel => 'Contraseña';

  @override
  String get forgotPassword => '¿Olvidaste tu contraseña?';

  @override
  String get loginTitle => 'Iniciar sesión';

  @override
  String get loginButton => 'Iniciar sesión';

  @override
  String get emailRequired => 'Ingresa tu correo';

  @override
  String get emailInvalid => 'Ingresa un correo válido';

  @override
  String get passwordRequired => 'Ingresa tu contraseña';

  @override
  String get comingSoon => 'Próximamente disponible';

  @override
  String get termsOfUse => 'Términos de uso (EULA)';

  @override
  String get privacyPolicy => 'Política de privacidad';

  @override
  String get continueWithGoogle => 'Continuar con Google';

  @override
  String get continueWithApple => 'Continuar con Apple';

  @override
  String get orDivider => 'o';

  @override
  String get noAccountPrompt => '¿No tienes cuenta?';

  @override
  String get signUpLink => 'Regístrate';

  @override
  String get vendorRegisterTitle => 'Crea tu cuenta de vendedor';

  @override
  String get vendorRegisterSubtitle =>
      'Usa tus datos personales para crear tu acceso manual';

  @override
  String get vendorRegisterManualFlowTitle =>
      'Registro manual con verificación';

  @override
  String get vendorRegisterManualFlowDescription =>
      'Te enviaremos un código de 6 dígitos. Después podrás solicitar activación con una empresa de Yosbal.';

  @override
  String get businessNameLabel => 'Nombre del negocio (opcional)';

  @override
  String get businessNameRequired => 'Ingresa el nombre de tu negocio';

  @override
  String get contactFirstNameLabel => 'Nombre';

  @override
  String get contactFirstNameRequired => 'Ingresa tu nombre';

  @override
  String get contactLastNameLabel => 'Apellido';

  @override
  String get contactLastNameRequired => 'Ingresa tu apellido';

  @override
  String get phoneLabel => 'Teléfono';

  @override
  String get phoneRequired => 'Ingresa tu teléfono';

  @override
  String get taxIdLabel => 'RFC / ID fiscal (opcional)';

  @override
  String get passwordMinLength =>
      'La contraseña debe tener al menos 8 caracteres';

  @override
  String get registerButton => 'Crear cuenta';

  @override
  String get haveAccountPrompt => '¿Ya tienes cuenta?';

  @override
  String get signInLink => 'Inicia sesión';

  @override
  String get verifyEmailTitle => 'Verifica tu correo';

  @override
  String verifyEmailSubtitle(String email) {
    return 'Enviamos un código de 6 dígitos a $email';
  }

  @override
  String get otpLabel => 'Código de verificación';

  @override
  String get otpRequired => 'Ingresa el código';

  @override
  String get otpInvalidLength => 'El código tiene 6 dígitos';

  @override
  String get verifyButton => 'Verificar';

  @override
  String get resendOtpButton => 'Reenviar código';

  @override
  String resendOtpCooldown(int seconds) {
    return 'Reenviar en ${seconds}s';
  }

  @override
  String get otpResent => 'Te enviamos un nuevo código';

  @override
  String get registrationSuccess =>
      'Cuenta creada. Verifica tu correo para continuar.';

  @override
  String get errorInvalidCredentials => 'Correo o contraseña incorrectos';

  @override
  String get errorInvalidOtp => 'Código inválido o expirado';

  @override
  String get errorRateLimited => 'Demasiados intentos. Inténtalo más tarde.';

  @override
  String get errorEmailTaken => 'Ese correo ya está registrado';

  @override
  String get errorSessionExpired => 'Tu sesión expiró. Inicia sesión de nuevo.';

  @override
  String get errorNetwork => 'Error de conexión. Revisa tu internet.';

  @override
  String get errorUnknown => 'Algo salió mal. Inténtalo de nuevo.';

  @override
  String get vendorProfileOpen => 'Abrir perfil del vendedor';

  @override
  String get vendorProfileTitle => 'Perfil del vendedor';

  @override
  String get vendorProfilePersonalSection => 'Información personal';

  @override
  String get vendorProfileBusinessSection => 'Información del negocio';

  @override
  String get vendorProfileAttachmentsSection => 'Adjuntos';

  @override
  String get vendorProfileStatusLabel => 'Estado';

  @override
  String get vendorProfileBusinessEmpty => 'Completa el perfil de tu negocio';

  @override
  String get vendorProfileChangeAvatar => 'Cambiar avatar';

  @override
  String get vendorProfileChooseGallery => 'Elegir de galería';

  @override
  String get vendorProfileChooseCamera => 'Tomar foto';

  @override
  String get vendorProfileSaveButton => 'Guardar cambios';

  @override
  String get vendorProfileLogoutButton => 'Cerrar sesión';

  @override
  String get vendorProfileSaved => 'Perfil actualizado';

  @override
  String get vendorProfileNoChanges => 'No hay cambios por guardar';

  @override
  String get vendorProfileAvatarSaved => 'Avatar actualizado';

  @override
  String get vendorProfileAttachmentSaved => 'Adjunto cargado';

  @override
  String get vendorProfileAttachmentDeleted => 'Adjunto eliminado';

  @override
  String get vendorProfileAddAttachment => 'Agregar';

  @override
  String get vendorProfileNoAttachments =>
      'Aún no tienes adjuntos. Agrega imágenes que ayuden a las empresas a validar tu perfil.';

  @override
  String get vendorProfileDeleteAttachmentTitle => '¿Eliminar adjunto?';

  @override
  String get vendorProfileDeleteAttachmentMessage =>
      'Esto quitará el archivo de tu perfil.';

  @override
  String get vendorProfileDeleteButton => 'Eliminar';

  @override
  String get vendorProfileErrorTaxIdConflict =>
      'Ese RFC / ID fiscal ya está registrado.';

  @override
  String get vendorProfileErrorForbidden =>
      'No puedes actualizar este perfil en este momento.';

  @override
  String get vendorProfileErrorInvalidFile =>
      'Elige un archivo de imagen válido.';

  @override
  String get vendorLinksTitle => 'Activa tu perfil de vendedor';

  @override
  String get vendorLinksCompaniesTab => 'Empresas';

  @override
  String get vendorLinksInvitesTab => 'Invitaciones';

  @override
  String get vendorLinksDirectoryTitle => 'Solicita acceso';

  @override
  String get vendorLinksDirectorySubtitle =>
      'Encuentra empresas activas de Yosbal y solicita trabajar con ellas.';

  @override
  String get vendorLinksInvitesTitle => 'Invitaciones pendientes';

  @override
  String get vendorLinksInvitesSubtitle =>
      'Acepta invitaciones de empresas que ya te invitaron.';

  @override
  String get vendorLinksSearchLabel => 'Buscar empresas';

  @override
  String get vendorLinksRequestAccessButton => 'Solicitar acceso';

  @override
  String vendorLinksRequestDialogTitle(String companyName) {
    return 'Solicitar acceso a $companyName';
  }

  @override
  String get vendorLinksRequestMessageLabel => 'Mensaje (opcional)';

  @override
  String get vendorLinksSendRequestButton => 'Enviar solicitud';

  @override
  String get vendorLinksCancelButton => 'Cancelar';

  @override
  String get vendorLinksRequestSent =>
      'Solicitud enviada. La empresa la revisará.';

  @override
  String get vendorLinksInviteAccepted =>
      'Invitación aceptada. Tu perfil de vendedor está activo.';

  @override
  String get vendorLinksInviteCancelled => 'Invitación cancelada.';

  @override
  String get vendorLinksNoCompaniesTitle => 'No encontramos empresas';

  @override
  String get vendorLinksNoCompaniesMessage =>
      'Prueba otra búsqueda o vuelve más tarde.';

  @override
  String get vendorLinksNoInvitesTitle => 'No tienes invitaciones pendientes';

  @override
  String get vendorLinksNoInvitesMessage =>
      'Cuando una empresa te invite, aparecerá aquí.';

  @override
  String get vendorLinksInvitePendingLabel => 'Invitación pendiente';

  @override
  String get vendorLinksAcceptButton => 'Aceptar';

  @override
  String get vendorLinksRejectButton => 'Rechazar';

  @override
  String get vendorLinksEnterButton => 'Entrar';

  @override
  String get vendorLinksActiveRequired =>
      'Necesitas un vínculo activo con una empresa para entrar.';

  @override
  String get vendorLinksBlockedTitle => 'Vincula una empresa primero';

  @override
  String get vendorLinksBlockedHint =>
      'Solicita acceso arriba o revisa la pestaña Invitaciones.';

  @override
  String vendorLinksPendingRequests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tienes $count solicitudes pendientes',
      one: 'Tienes 1 solicitud pendiente',
    );
    return '$_temp0';
  }

  @override
  String get vendorLinksReadyMessage =>
      'Tu perfil de vendedor está activo. Ya puedes entrar.';

  @override
  String get vendorLinksVerifying => 'Verificando tu vínculo…';

  @override
  String get vendorLinksVerifyError =>
      'No pudimos verificar tu vínculo. Revisa tu conexión.';

  @override
  String get vendorLinksRetryButton => 'Intentar de nuevo';

  @override
  String get vendorLinksCompanyFallback => 'Empresa Yosbal';

  @override
  String get vendorLinksStatusNone => 'Sin vínculo';

  @override
  String get vendorLinksStatusPending => 'Pendiente';

  @override
  String get vendorLinksStatusActive => 'Vinculado';

  @override
  String get vendorLinksStatusSuspended => 'Suspendido';

  @override
  String get vendorLinksStatusRejected => 'Rechazado';

  @override
  String get vendorLinksStatusCancelled => 'Cancelado';

  @override
  String get vendorLinksStatusUnknown => 'Desconocido';

  @override
  String get vendorLinksErrorUnauthorized =>
      'Tu sesión expiró. Inicia sesión de nuevo.';

  @override
  String get vendorLinksErrorConflict =>
      'Ya existe una solicitud activa o pendiente.';

  @override
  String get vendorLinksErrorForbidden =>
      'No puedes realizar esta acción en este momento.';

  @override
  String get vendorSelectCompanyTitle => 'Elige una empresa';

  @override
  String get vendorSelectCompanySubtitle =>
      'Selecciona la empresa con la que vas a trabajar ahora. Tu panel mostrará solo los proyectos y tareas de esa empresa.';

  @override
  String get vendorSelectCompanyActiveLabel => 'Vínculo activo';

  @override
  String get vendorSelectCompanyEmptyTitle => 'Sin empresas activas';

  @override
  String get vendorSelectCompanyEmptyMessage =>
      'Acepta una invitación o solicita acceso antes de entrar a tu panel.';

  @override
  String get dashboardNoProjects =>
      'Aún no tienes contratos asignados con esta empresa.';

  @override
  String get dashboardErrorForbidden =>
      'No tienes acceso a esta empresa, o la empresa no está disponible.';

  @override
  String get dashboardErrorNotFound =>
      'Tu perfil de vendedor aún no está registrado en esta empresa.';

  @override
  String get dashboardErrorUnknown =>
      'No pudimos cargar tu panel. Inténtalo de nuevo.';

  @override
  String get dashboardLoadingMoreContracts => 'Cargando más contratos…';

  @override
  String get projectStatusDraft => 'Borrador';

  @override
  String get projectStatusPendingApproval => 'Pendiente de aprobación';

  @override
  String get projectStatusActive => 'Activo';

  @override
  String get projectStatusInProgress => 'En curso';

  @override
  String get projectStatusOnHold => 'En pausa';

  @override
  String get projectStatusCompleted => 'Completado';

  @override
  String get projectStatusPending => 'Pendiente';

  @override
  String get projectStatusCancelled => 'Cancelado';

  @override
  String get projectStatusUnknown => 'Desconocido';

  @override
  String get contractStatusActionAccept => 'Aceptar';

  @override
  String get contractStatusActionReject => 'Rechazar';

  @override
  String get contractStatusActionStart => 'Iniciar';

  @override
  String get contractStatusActionComplete => 'Completar';

  @override
  String get contractStatusCancel => 'Cancelar';

  @override
  String get contractStatusConfirmAcceptTitle => '¿Aceptar contrato?';

  @override
  String get contractStatusConfirmRejectTitle => '¿Rechazar contrato?';

  @override
  String get contractStatusConfirmStartTitle => '¿Iniciar trabajo?';

  @override
  String get contractStatusConfirmCompleteTitle => '¿Marcar como completado?';

  @override
  String get contractStatusDecisionTitle => '¿Aceptar o rechazar?';

  @override
  String contractStatusConfirmMessage(String name) {
    return 'Esto actualizará \"$name\".';
  }

  @override
  String get contractStatusSuccessAccepted => 'Contrato aceptado.';

  @override
  String get contractStatusSuccessRejected => 'Contrato rechazado.';

  @override
  String get contractStatusSuccessStarted => 'Trabajo iniciado.';

  @override
  String get contractStatusSuccessCompleted => 'Contrato completado.';

  @override
  String get contractStatusErrorInvalidTransition =>
      'Ese cambio de estado no está permitido.';

  @override
  String get contractStatusErrorUnknown =>
      'No pudimos actualizar el contrato. Inténtalo de nuevo.';

  @override
  String get contractStatusSwipeHintBoth =>
      'Desliza a la izquierda para aceptar · a la derecha para rechazar';

  @override
  String get contractStatusSwipeHintForward =>
      'Desliza a la izquierda para cambiar el estado';

  @override
  String get contractStatusDraftHint =>
      'Esperando que la empresa lo envíe para aprobación';

  @override
  String get contractDetailTitle => 'Detalle del contrato';

  @override
  String get contractDetailCustomer => 'Cliente';

  @override
  String get contractDetailClients => 'Clientes y ubicaciones';

  @override
  String get contractDetailClientsHint =>
      'Selecciona un cliente o ubicación para ver sus servicios pendientes.';

  @override
  String get contractDetailPendingServices => 'Servicios pendientes';

  @override
  String get contractDetailOtherServices => 'Otros servicios';

  @override
  String get contractDetailNoPendingServices =>
      'No hay servicios pendientes en esta ubicación.';

  @override
  String get contractDetailSiteNotFound =>
      'No encontramos esa ubicación en el contrato.';

  @override
  String contractDetailSitePendingCount(int pending, int total) {
    return '$pending pendientes de $total';
  }

  @override
  String get contractDetailServices => 'Servicios';

  @override
  String get contractDetailTotal => 'Total';

  @override
  String get contractDetailDates => 'Fechas';

  @override
  String get contractDetailOpenPdf => 'Abrir PDF';

  @override
  String get contractDetailOpenMap => 'Ver en mapa';

  @override
  String get contractDetailNoAddress => 'Sin dirección disponible';

  @override
  String get contractDetailNoDetails => 'Este contrato aún no tiene servicios.';

  @override
  String get contractDetailServiceFallback => 'Servicio';

  @override
  String get contractDetailServiceStatusPending => 'Pendiente';

  @override
  String get contractDetailServiceStatusInProgress => 'En curso';

  @override
  String get contractDetailServiceStatusDelivered => 'Entregado';

  @override
  String get contractDetailServiceStatusCancelled => 'Cancelado';

  @override
  String get contractDetailServiceActionStart => 'Iniciar';

  @override
  String get contractDetailServiceActionDeliver => 'Entregar';

  @override
  String get contractDetailServiceActionReject => 'Rechazar';

  @override
  String get contractDetailServiceStatusUpdated =>
      'Estado del servicio actualizado.';

  @override
  String get contractDetailServiceStatusSection => 'Estado del servicio';

  @override
  String get contractDetailServiceStatusLockedHint =>
      'Acepta el contrato para cambiar el estado de cada servicio.';

  @override
  String get contractDetailPriceLockedHint =>
      'No puedes editar precios mientras el contrato esté en este estado.';

  @override
  String get contractDetailEditPriceButton => 'Editar precio unitario';

  @override
  String get contractDetailEditPrice => 'Editar precio final';

  @override
  String get contractDetailUnitPrice => 'Precio unitario';

  @override
  String get contractDetailQuantity => 'Cantidad';

  @override
  String get contractDetailSubtotal => 'Subtotal';

  @override
  String get contractDetailSavePrice => 'Guardar precio';

  @override
  String get contractDetailPriceUpdated => 'Precio actualizado.';

  @override
  String get contractDetailErrorInvalidPrice => 'Ingresa un precio válido.';

  @override
  String get contractDetailEvidenceTitle => 'Evidencia fotográfica';

  @override
  String get contractDetailBefore => 'Antes';

  @override
  String get contractDetailAfter => 'Después';

  @override
  String get contractDetailNoEvidence => 'Aún no hay fotos.';

  @override
  String get contractDetailAddPhoto => 'Agregar foto';

  @override
  String get contractDetailTakePhoto => 'Tomar foto';

  @override
  String get contractDetailGallery => 'Elegir de galería';

  @override
  String get contractDetailImageLimit =>
      'Cada sección de evidencia permite hasta 50 fotos.';

  @override
  String get contractDetailCommentsLabel => 'Comentarios del servicio';

  @override
  String get contractDetailSaveEvidence => 'Guardar evidencia';

  @override
  String get contractDetailEvidenceSaved => 'Evidencia actualizada.';

  @override
  String get contractDetailEvidenceLockedHint =>
      'No puedes modificar evidencia ni extras mientras el contrato esté en este estado.';

  @override
  String get contractDetailExtrasTitle => 'Servicios extra';

  @override
  String get contractDetailAddExtra => 'Agregar servicio extra';

  @override
  String get contractDetailEditExtra => 'Editar extra';

  @override
  String get contractDetailDeleteExtra => 'Eliminar';

  @override
  String get contractDetailSaveExtra => 'Guardar extra';

  @override
  String get contractDetailNoExtras => 'Aún no hay servicios extra.';

  @override
  String get contractDetailExtraFallback => 'Servicio extra';

  @override
  String get contractDetailExtraServiceLabel => 'Servicio extra';

  @override
  String get contractDetailExtraSearchLabel => 'Buscar servicio extra';

  @override
  String get contractDetailExtraSearchEmpty =>
      'No hay extras que coincidan con tu búsqueda.';

  @override
  String get contractDetailExtraDescriptionLabel => 'Descripción breve';

  @override
  String get contractDetailExtraPriceLabel => 'Precio';

  @override
  String get contractDetailExtraPriceHint =>
      'El precio del extra es informativo y no cambia el total del contrato.';

  @override
  String get contractDetailExtraCatalogEmpty =>
      'Esta empresa no tiene servicios extra activos.';

  @override
  String get contractDetailExtraCatalogError =>
      'No pudimos cargar el catálogo de extras.';

  @override
  String get contractDetailExtraLimit =>
      'Cada servicio permite hasta 20 extras.';

  @override
  String get contractDetailExtraLimitReached => 'Límite de extras alcanzado';

  @override
  String get contractDetailExtraAdded => 'Servicio extra agregado.';

  @override
  String get contractDetailExtraUpdated => 'Servicio extra actualizado.';

  @override
  String get contractDetailExtraDeleted => 'Servicio extra eliminado.';

  @override
  String get contractDetailExtraDeleteTitle => '¿Eliminar servicio extra?';

  @override
  String contractDetailUploadProgress(int uploaded, int total) {
    return 'Subiendo $uploaded de $total';
  }

  @override
  String get scheduleSectionPending => 'Pendientes';

  @override
  String get scheduleSectionActive => 'Activos';

  @override
  String get scheduleSectionCompleted => 'Completados';

  @override
  String get scheduleSectionRejected => 'Rechazados';

  @override
  String get scheduleFilterAll => 'Todos';

  @override
  String get scheduleFilterPending => 'Pendientes de aprobación';

  @override
  String get scheduleUnscheduled => 'Sin programar';

  @override
  String get scheduleDayTasksTitle => 'Tareas del día';

  @override
  String get scheduleUnscheduledTitle => 'Contratos sin programar';

  @override
  String get scheduleNoUnscheduled => 'No hay contratos sin programar.';

  @override
  String get scheduleNoTasksForDay =>
      'No hay tareas programadas para este día.';

  @override
  String get scheduleNoPendingForDay =>
      'No hay contratos pendientes de aprobación para este día.';

  @override
  String scheduleTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tareas',
      one: '1 tarea',
      zero: 'Sin tareas',
    );
    return '$_temp0';
  }

  @override
  String get homeAssignedContracts => 'Contratos asignados';

  @override
  String homeContractsTotal(int count) {
    return '$count en total';
  }

  @override
  String homeGreeting(String name) {
    return 'Hola, $name';
  }

  @override
  String homeSummary(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Resumen de tu operación · $dateString';
  }

  @override
  String get homeActiveProjects => 'Contratos activos';

  @override
  String homeDeltaThisMonth(int count) {
    return '+$count este mes';
  }

  @override
  String get homePendingContracts => 'Contratos pendientes';

  @override
  String homeRejectedCount(int count) {
    return '$count rechazados';
  }

  @override
  String get homeTasksToday => 'Tareas hoy';

  @override
  String homeCriticalCount(int count) {
    return '$count críticas';
  }

  @override
  String get homeProgressLabel => 'AVANCE';

  @override
  String get homeCompleted => 'Completados';

  @override
  String get homeInProgress => 'Activos';

  @override
  String get homePending => 'Pendientes';

  @override
  String get homeMyProjects => 'Mis contratos';

  @override
  String get homeStageShell => 'Obra gris';

  @override
  String get homeStageStructure => 'Estructura';

  @override
  String get homeStageFinishes => 'Acabados';

  @override
  String get navHome => 'Inicio';

  @override
  String get navPanel => 'Panel';

  @override
  String get navCalendar => 'Calendario';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get navSchedule => 'Agenda';

  @override
  String get navMessages => 'Mensajes';

  @override
  String get navAiChat => 'Chat IA';

  @override
  String get scheduleHeaderTitle => 'Agenda';

  @override
  String get scheduleHeaderSubtitle => 'Tus contratos por estado';

  @override
  String get scheduleSectionToday => 'Hoy';

  @override
  String get scheduleSectionUpcoming => 'Próximas';

  @override
  String get scheduleStatusConfirmed => 'Confirmada';

  @override
  String get scheduleStatusPending => 'Pendiente';

  @override
  String get messagingHeaderTitle => 'Mensajes';

  @override
  String get messagingHeaderSubtitle => 'Chatea con tus clientes y tu equipo';

  @override
  String get aiChatConversationsTitle => 'Chat IA de mantenimiento';

  @override
  String get aiChatConversationsSubtitle =>
      'Consulta ayuda sobre pintura, reparaciones, limpieza, resurfacing, seguridad eléctrica y decisiones en campo.';

  @override
  String get aiChatNewConversation => 'Nuevo chat';

  @override
  String get aiChatUntitledConversation => 'Nueva conversación';

  @override
  String get aiChatEmptyTitle => 'Inicia tu primer chat IA';

  @override
  String get aiChatEmptyMessage =>
      'Usa el asistente para pasos de mantenimiento, estimación de materiales, seguridad o diagnóstico en campo.';

  @override
  String get aiChatDeleteConversationTitle => '¿Eliminar conversación?';

  @override
  String get aiChatDeleteConversationMessage =>
      'Esto elimina la conversación y sus mensajes.';

  @override
  String get aiChatConversationDeleted => 'Conversación eliminada.';

  @override
  String aiChatMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mensajes',
      one: '1 mensaje',
      zero: 'Sin mensajes todavía',
    );
    return '$_temp0';
  }

  @override
  String get aiChatSafetyDisclaimer =>
      'Las recomendaciones de IA son orientativas. Trabajos mayores de electricidad, plomería, HVAC, plomo/asbesto o riesgo requieren un profesional licenciado.';

  @override
  String get aiChatRetryMessage => 'Reintentar';

  @override
  String get aiChatTyping => 'Escribiendo…';

  @override
  String get aiChatInputHint => 'Pregunta sobre una tarea de mantenimiento…';

  @override
  String get aiChatSendMessage => 'Enviar mensaje';

  @override
  String get aiChatErrorInvalid => 'Revisa tu mensaje e inténtalo de nuevo.';

  @override
  String get aiChatErrorForbidden =>
      'Tu cuenta vendor no puede usar el asistente en este momento.';

  @override
  String get aiChatErrorNotFound => 'No pudimos encontrar esa conversación.';

  @override
  String get aiChatErrorRateLimited =>
      'Alcanzaste el límite diario de mensajes IA. Intenta mañana.';

  @override
  String get aiChatErrorUnavailable =>
      'El asistente IA no está disponible en este momento.';

  @override
  String get aiChatWelcomeTitle => '¿Cómo puedo ayudarte en este trabajo?';

  @override
  String get aiChatWelcomeMessage =>
      'Describe el problema, superficie, material o riesgo. El asistente responderá con pasos prácticos.';

  @override
  String get aiChatPromptPaint =>
      '¿Qué pintura debo usar para un baño con humedad?';

  @override
  String get aiChatPromptMold =>
      '¿Cómo preparo una pared con moho antes de pintar?';

  @override
  String get aiChatPromptResurfacing =>
      'Guíame en el resurfacing de una tina de fibra de vidrio.';

  @override
  String get aiChatAttachImage => 'Adjuntar imagen';

  @override
  String get aiChatChooseGallery => 'Elegir de galería';

  @override
  String get aiChatChooseCamera => 'Tomar foto';

  @override
  String get aiChatRemoveImage => 'Quitar imagen';

  @override
  String get aiChatImageLimit =>
      'Puedes adjuntar hasta 3 imágenes por mensaje.';

  @override
  String get aiChatImageTooLarge =>
      'La imagen es demasiado grande. Elige una imagen menor a 10 MB.';

  @override
  String get aiChatImageUnsupported => 'Usa una imagen JPEG, PNG, GIF o WebP.';

  @override
  String get aiChatHoldToTalk => 'Mantén presionado para hablar';

  @override
  String get aiChatReleaseToStop => 'Suelta para detener';

  @override
  String get aiChatStartDictation => 'Iniciar dictado';

  @override
  String get aiChatStopDictation => 'Detener dictado';

  @override
  String get aiChatListening => 'Escuchando';

  @override
  String get aiChatMicPermissionDenied =>
      'Se requiere permiso de micrófono para dictar un mensaje.';

  @override
  String get aiChatSpeechUnavailable =>
      'El reconocimiento de voz no está disponible en este dispositivo.';

  @override
  String get feedbackOk => 'Entendido';

  @override
  String get feedbackSuccessTitle => 'Listo';

  @override
  String get feedbackErrorTitle => 'Algo salió mal';

  @override
  String get feedbackWarningTitle => 'Atención';

  @override
  String get feedbackInfoTitle => 'Aviso';

  @override
  String get chatSearchConversationsHint => 'Buscar conversaciones';

  @override
  String get chatEmptyConversationsTitle => 'Aún no hay conversaciones';

  @override
  String get chatEmptyConversationsHint =>
      'Inicia un chat con alguien de tu equipo con el botón +.';

  @override
  String get chatNoResults => 'Ninguna conversación coincide con tu búsqueda.';

  @override
  String get chatNoCompanyTitle => 'Selecciona una empresa';

  @override
  String get chatNoCompanyHint =>
      'Elige una empresa a la que estés vinculado para poder chatear.';

  @override
  String get chatNewChat => 'Nuevo chat';

  @override
  String get chatSearchUsersHint => 'Buscar por nombre o email';

  @override
  String get chatNoUsersFound => 'No se encontraron usuarios';

  @override
  String get chatOnline => 'En línea';

  @override
  String get chatTyping => 'escribiendo…';

  @override
  String get chatMessageHint => 'Mensaje';

  @override
  String get chatToday => 'Hoy';

  @override
  String get chatYesterday => 'Ayer';

  @override
  String get chatPhotoLabel => 'Foto';

  @override
  String get chatSendFailed => 'No se pudo enviar el mensaje.';

  @override
  String get chatRetry => 'Reintentar';

  @override
  String get chatDiscard => 'Descartar';

  @override
  String get chatReconnecting => 'Reconectando…';

  @override
  String get chatUnavailable => 'El chat no está disponible para esta cuenta.';

  @override
  String get chatErrorLoading => 'No se pudo cargar el chat.';

  @override
  String get chatConversationNotFound =>
      'Esta conversación no está disponible.';

  @override
  String get chatStartOfConversation => 'Saluda para iniciar la conversación.';

  @override
  String get navPayroll => 'Pagos';

  @override
  String get payrollHeaderTitle => 'Nómina y Pagos';

  @override
  String get payrollHeaderSubtitle => 'Historial de ingresos y pagos recibidos';

  @override
  String get payrollStatTotalPaid => 'Total Pagado';

  @override
  String get payrollStatPending => 'Pendiente';

  @override
  String get payrollStatNext => 'Próximo Pago';

  @override
  String get payrollFilterAll => 'Todos';

  @override
  String get payrollFilterPaid => 'Pagados';

  @override
  String get payrollFilterPending => 'Pendientes';

  @override
  String get payrollFilterOverdue => 'Vencidos';

  @override
  String get payrollEmptyState => 'No se encontraron pagos';

  @override
  String get payrollDetailTitle => 'Detalle de Pago';

  @override
  String get payrollDetailAmount => 'Monto';

  @override
  String get payrollDetailStatus => 'Estado';

  @override
  String get payrollDetailDate => 'Fecha';

  @override
  String get payrollDetailDueDate => 'Fecha de Vencimiento';

  @override
  String get payrollDetailPaymentDate => 'Fecha de Pago';

  @override
  String get payrollDetailReference => 'Referencia';

  @override
  String get payrollDetailContract => 'Contrato / Obra';

  @override
  String get payrollDetailInvoiceAction => 'Descargar Recibo';
}
