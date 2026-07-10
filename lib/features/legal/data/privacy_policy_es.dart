import '../domain/legal_document.dart';

/// Contenido en español de la Política de Privacidad de YosbalTech.
const privacyPolicyEs = LegalDocument(
  lastUpdated: 'Última actualización: 7 de julio de 2026',
  intro: [
    LegalParagraph(
      'Esta Política de Privacidad describe cómo YosbalTech ("YosbalTech", "nosotros" o "nuestro") '
      'recopila, utiliza, divulga y protege la información cuando usas nuestro sitio web, '
      'aplicación web y aplicaciones móviles para iOS y Android (en conjunto, el "Servicio").',
    ),
    LegalParagraph(
      'Al acceder o usar el Servicio, aceptas la recopilación y el uso de la información '
      'de acuerdo con esta Política de Privacidad. Si no estás de acuerdo, no uses el Servicio.',
    ),
  ],
  sections: [
    LegalSection(
      title: '1. Información que recopilamos',
      subsections: [
        LegalSubsection(
          title: '1.1 Información que proporcionas directamente',
          blocks: [
            LegalBulletList([
              'Información de cuenta: nombre, correo electrónico, teléfono, nombre de empresa/negocio, contraseña y rol (p. ej., propietario del negocio, técnico, administrador).',
              'Datos comerciales y de servicio: nombres de clientes, direcciones de servicio, descripciones de trabajos/servicios, tipos de servicio (pintura, reparación, mantenimiento, reacondicionamiento, limpieza, etc.), precios y notas.',
              'Información del equipo: perfiles de técnicos, roles, permisos y asignaciones creadas por administradores de la cuenta.',
              'Evidencias y medios: fotos, videos y archivos cargados para documentar servicios antes, durante y después de su finalización.',
              'Información de facturación: facturas, registros de pago e historial de transacciones. Los datos reales de tarjeta/banco son recopilados y procesados por nuestro procesador de pagos externo (ver Sección 4); no almacenamos números completos de tarjetas en nuestros servidores.',
              'Comunicaciones: mensajes que nos envías a través de canales de soporte, formularios de contacto o chat en la app.',
            ]),
          ],
        ),
        LegalSubsection(
          title: '1.2 Información recopilada automáticamente',
          blocks: [
            LegalBulletList([
              'Datos del dispositivo y de uso: dirección IP, tipo de navegador, sistema operativo, identificadores del dispositivo, versión de la app y patrones de uso (páginas visitadas, funciones usadas, duración de sesión).',
              'Datos de ubicación: si activas los servicios de ubicación en la app móvil, podemos recopilar ubicación aproximada o precisa del dispositivo para asociar técnicos de campo con trabajos de servicio. Puedes desactivar esto en cualquier momento en la configuración de tu dispositivo.',
              'Acceso a cámara y biblioteca de medios: la app móvil solicita permisos de cámara y galería para que los técnicos capturen y carguen evidencias. El acceso se usa solo cuando utilizas activamente esta función.',
              'Tokens de notificaciones push: para enviar alertas en tiempo real sobre asignaciones de servicio y cambios de estado.',
              'Cookies y tecnologías similares: usadas en la app web para autenticación, preferencias y analítica (ver Sección 6).',
            ]),
          ],
        ),
        LegalSubsection(
          title: '1.3 Información de terceros',
          blocks: [
            LegalBulletList([
              'Confirmación de pago y estado de suscripción de nuestro procesador de pagos.',
              'Datos que importas mediante integraciones API que configures (plan Business).',
            ]),
          ],
        ),
      ],
    ),
    LegalSection(
      title: '2. Cómo usamos tu información',
      blocks: [
        LegalParagraph('Usamos la información recopilada para:'),
        LegalNumberedList([
          'Proporcionar, operar y mantener el Servicio, incluyendo seguimiento de servicios, programación y gestión de equipos.',
          'Procesar suscripciones, facturas y pagos.',
          'Enviar comunicaciones transaccionales y operativas (asignaciones de servicio, cambios de estado, avisos de facturación).',
          'Enviar notificaciones push, correo o SMS a las que hayas optado por suscribirte.',
          'Generar informes y analítica para tu cuenta (planes Pro y Business).',
          'Mejorar, personalizar y solucionar problemas del Servicio.',
          'Detectar, prevenir y abordar fraude, abuso o incidentes de seguridad.',
          'Cumplir obligaciones legales y hacer cumplir nuestros Términos de Uso.',
          'Comunicar actualizaciones de producto, ofertas o marketing (puedes darte de baja en cualquier momento).',
        ]),
      ],
    ),
    LegalSection(
      title: '3. Base legal para el tratamiento (cuando aplique)',
      blocks: [
        LegalParagraph(
          'Cuando sea requerido (p. ej., bajo el RGPD para usuarios del Espacio Económico Europeo), '
          'tratamos datos personales con base en: ejecución de un contrato, nuestros intereses '
          'legítimos de negocio, tu consentimiento y cumplimiento de obligaciones legales.',
        ),
      ],
    ),
    LegalSection(
      title: '4. Cómo compartimos tu información',
      blocks: [
        LegalParagraph('No vendemos tu información personal. Podemos compartir información con:'),
        LegalBulletList([
          'Proveedores de servicios: hosting en la nube, almacenamiento, procesamiento de pagos (p. ej., Stripe), envío de correo/SMS, servicios de notificaciones push, proveedores de analítica y herramientas de soporte al cliente, bajo obligaciones contractuales de confidencialidad.',
          'Tu organización: si eres técnico o miembro del equipo, el administrador de tu cuenta puede acceder a tu perfil, servicios asignados y evidencias cargadas.',
          'Transferencias comerciales: en relación con una fusión, adquisición, financiamiento o venta de activos, sujeto a protecciones estándar de confidencialidad.',
          'Requisitos legales: si la ley, regulación, proceso legal o solicitud gubernamental lo exige, o para proteger los derechos, la propiedad o la seguridad de YosbalTech, nuestros usuarios u otros.',
          'Con tu consentimiento: para cualquier otro propósito divulgado en el momento de la recopilación.',
        ]),
      ],
    ),
    LegalSection(
      title: '5. Retención de datos',
      blocks: [
        LegalParagraph(
          'Conservamos la información personal mientras tu cuenta esté activa o sea necesaria para '
          'proporcionar el Servicio, cumplir obligaciones legales, resolver disputas y hacer cumplir '
          'nuestros acuerdos. Los registros de servicio y evidencias (fotos/videos) se conservan según '
          'el plan y la configuración de tu cuenta, o hasta que solicites su eliminación, sujeto a '
          'requisitos legales de retención (p. ej., registros de facturación/impuestos).',
        ),
      ],
    ),
    LegalSection(
      title: '6. Cookies y tecnologías de seguimiento',
      blocks: [
        LegalParagraph(
          'La app web usa cookies y tecnologías similares para mantener tu sesión iniciada, recordar '
          'preferencias y entender patrones de uso mediante herramientas de analítica. Puedes controlar '
          'las cookies en la configuración de tu navegador; desactivar ciertas cookies puede limitar '
          'funcionalidades.',
        ),
      ],
    ),
    LegalSection(
      title: '7. Seguridad de los datos',
      blocks: [
        LegalParagraph(
          'Implementamos medidas técnicas y organizativas de estándar industrial, incluyendo cifrado '
          'en tránsito, controles de acceso e infraestructura en la nube segura, para proteger tu '
          'información. Ningún método de transmisión o almacenamiento es 100% seguro y no podemos '
          'garantizar seguridad absoluta.',
        ),
      ],
    ),
    LegalSection(
      title: '8. Transferencias internacionales de datos',
      blocks: [
        LegalParagraph(
          'Tu información puede procesarse y almacenarse en servidores ubicados fuera de tu país de '
          'residencia, incluyendo Estados Unidos. Cuando sea requerido, implementamos salvaguardas '
          'apropiadas para dichas transferencias.',
        ),
      ],
    ),
    LegalSection(
      title: '9. Tus derechos y opciones',
      blocks: [
        LegalParagraph('Según tu ubicación, puedes tener derecho a:'),
        LegalBulletList([
          'Acceder, corregir o actualizar tu información personal.',
          'Solicitar la eliminación de tu información personal, sujeto a excepciones legales.',
          'Oponerte o restringir ciertos tratamientos.',
          'Solicitar una copia de tus datos en formato portable.',
          'Retirar el consentimiento cuando el tratamiento se base en consentimiento.',
          'Darte de baja de comunicaciones de marketing mediante el enlace de cancelación o la configuración de la cuenta.',
        ]),
        LegalParagraph(
          'Para ejercer estos derechos, contáctanos en info@yosbaltech.com. Es posible que necesitemos verificar tu identidad antes de atender la solicitud.',
        ),
        LegalParagraph(
          'Residentes de California: puedes tener derechos adicionales bajo la Ley de Privacidad del Consumidor de California (CCPA), incluyendo el derecho a conocer, eliminar y optar por no participar en la "venta" o "compartición" de información personal (no vendemos información personal).',
        ),
      ],
    ),
    LegalSection(
      title: '10. Privacidad de menores',
      blocks: [
        LegalParagraph(
          'El Servicio está destinado al uso empresarial y no está dirigido a menores de 18 años. No '
          'recopilamos conscientemente información personal de menores. Si nos enteramos de que hemos '
          'recopilado dicha información, la eliminaremos.',
        ),
      ],
    ),
    LegalSection(
      title: '11. Enlaces y servicios de terceros',
      blocks: [
        LegalParagraph(
          'El Servicio puede contener enlaces a sitios web de terceros o integrarse con servicios de '
          'terceros (p. ej., procesadores de pago, integraciones API). No somos responsables de las '
          'prácticas de privacidad de esos terceros. Revisa sus políticas de privacidad por separado.',
        ),
      ],
    ),
    LegalSection(
      title: '12. Cambios a esta Política de Privacidad',
      blocks: [
        LegalParagraph(
          'Podemos actualizar esta Política de Privacidad periódicamente. Te notificaremos cambios '
          'materiales publicando la política actualizada con una nueva fecha de "Última actualización" '
          'y, cuando sea requerido, mediante aviso adicional (p. ej., correo o notificación en la app).',
        ),
      ],
    ),
  ],
  contactTitle: '13. Contáctanos',
  contactLines: [
    'Si tienes preguntas sobre esta Política de Privacidad o nuestras prácticas de datos, contáctanos en:',
    'YosbalTech',
    'Correo: info@yosbaltech.com',
    'Dirección: Georgia, Alphareta 710 Weybridge PL',
  ],
);
