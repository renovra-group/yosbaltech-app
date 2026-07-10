import '../domain/legal_document.dart';

/// Contenido en español de los Términos de Uso / EULA de YosbalTech.
const termsOfUseEs = LegalDocument(
  lastUpdated: 'Última actualización: 7 de julio de 2026',
  intro: [
    LegalParagraph(
      'Estos Términos de Uso, incluyendo las disposiciones del Acuerdo de Licencia de Usuario '
      'Final (EULA) que aparecen a continuación (en conjunto, los "Términos"), constituyen un '
      'acuerdo legalmente vinculante entre tú ("Usuario", "tú" o "tu") y YosbalTech ("YosbalTech", '
      '"nosotros" o "nuestro") que rige tu acceso y uso del sitio web, la aplicación web y las '
      'aplicaciones móviles de YosbalTech para iOS y Android (en conjunto, el "Servicio").',
    ),
    LegalParagraph(
      'Al crear una cuenta, descargar, instalar o usar el Servicio, aceptas quedar obligado por '
      'estos Términos. Si no estás de acuerdo, no uses el Servicio.',
    ),
  ],
  sections: [
    LegalSection(
      title: '1. Elegibilidad',
      blocks: [
        LegalParagraph(
          'Debes tener al menos 18 años y la autoridad para celebrar un acuerdo vinculante, ya sea '
          'de forma individual o en nombre de un negocio, para usar el Servicio. Al usar el Servicio '
          'en nombre de una organización, declaras que tienes la autoridad para obligar a esa '
          'organización con estos Términos.',
        ),
      ],
    ),
    LegalSection(
      title: '2. Descripción del Servicio',
      blocks: [
        LegalParagraph(
          'YosbalTech es una plataforma de gestión empresarial que permite a los usuarios crear, '
          'asignar, rastrear y documentar servicios técnicos y de mantenimiento (incluyendo trabajos '
          'de pintura, reparación, mantenimiento, reacondicionamiento y limpieza), cargar evidencias '
          'foto/video, gestionar equipos, generar facturas, procesar pagos relacionados y acceder a '
          'informes y analítica, en aplicaciones web y móviles.',
        ),
      ],
    ),
    LegalSection(
      title: '3. Cuentas',
      blocks: [
        LegalBulletList([
          'Debes proporcionar información precisa y completa al crear una cuenta y mantenerla actualizada.',
          'Eres responsable de mantener la confidencialidad de tus credenciales de acceso y de toda la actividad bajo tu cuenta.',
          'Los administradores de cuenta son responsables de gestionar el acceso, roles y permisos de técnicos/miembros del equipo dentro de la cuenta de su organización.',
          'Debes notificarnos de inmediato cualquier uso no autorizado de tu cuenta.',
        ]),
      ],
    ),
    LegalSection(
      title: '4. Concesión de licencia (EULA)',
      blocks: [
        LegalParagraph(
          'Sujeto a tu cumplimiento de estos Términos, YosbalTech te otorga una licencia limitada, '
          'no exclusiva, intransferible y revocable para descargar, instalar y usar las aplicaciones '
          'móviles y web en dispositivos que poseas o controles, únicamente para tus fines '
          'empresariales internos en relación con el Servicio.',
        ),
        LegalParagraph('Esta licencia no te permite:'),
        LegalBulletList([
          'Copiar, modificar o crear obras derivadas del Servicio o de su software subyacente;',
          'Realizar ingeniería inversa, descompilar o desensamblar cualquier parte del Servicio, excepto donde la ley aplicable lo prohíba;',
          'Arrendar, alquilar, vender, sublicenciar, distribuir o transferir de otro modo el Servicio a terceros;',
          'Eliminar o alterar avisos de propiedad o branding;',
          'Usar el Servicio para crear un producto competidor;',
          'Eludir cualquier limitación de acceso, seguridad o uso del Servicio.',
        ]),
        LegalParagraph(
          'Todos los derechos no otorgados expresamente están reservados por YosbalTech.',
        ),
      ],
    ),
    LegalSection(
      title: '5. Planes de suscripción, tarifas y pagos',
      blocks: [
        LegalBulletList([
          'YosbalTech ofrece un plan gratuito "Starter" y planes de suscripción de pago ("Pro", "Business") con funciones y límites descritos en nuestra página de precios, que pueden cambiar con el tiempo.',
          'Los planes de pago se facturan de forma recurrente (p. ej., mensual) hasta que se cancelen. Al suscribirte, nos autorizas (o a nuestro procesador de pagos) a cargar tu método de pago designado.',
          'Las pruebas gratuitas, cuando se ofrezcan, se convierten en suscripción de pago al final del periodo de prueba salvo cancelación previa, según se describe al registrarte.',
          'Todas las tarifas son exclusivas de impuestos aplicables, salvo que se indique lo contrario. Eres responsable de los impuestos asociados a tu compra.',
          'Puedes cancelar tu suscripción en cualquier momento; la cancelación surte efecto al final del ciclo de facturación actual. Salvo que la ley lo exija, las tarifas ya pagadas no son reembolsables.',
          'Podemos cambiar los precios de suscripción con aviso previo; el uso continuado después de la fecha efectiva constituye aceptación de los nuevos precios.',
          'El procesamiento de pagos lo realiza un procesador de pagos externo. Tu uso de las funciones de pago también está sujeto a los términos de ese procesador.',
        ]),
      ],
    ),
    LegalSection(
      title: '6. Contenido del usuario',
      blocks: [
        LegalParagraph(
          '"Contenido del usuario" significa cualquier dato, texto, fotos, videos, archivos y otros '
          'materiales que tú o los miembros de tu equipo carguen, envíen o creen a través del Servicio '
          '(incluyendo evidencias de servicio, información de clientes y notas).',
        ),
        LegalBulletList([
          'Conservas la propiedad de tu Contenido del usuario.',
          'Otorgas a YosbalTech una licencia mundial, no exclusiva y libre de regalías para alojar, almacenar, procesar, transmitir, mostrar y respaldar tu Contenido del usuario únicamente según sea necesario para proporcionar y mejorar el Servicio.',
          'Eres el único responsable de la exactitud, legalidad y derechos asociados a tu Contenido del usuario, incluyendo obtener los consentimientos necesarios de clientes o terceros que aparezcan en evidencias (p. ej., fotos/videos tomados en propiedades de clientes).',
          'Declaras que tienes derecho a cargar y compartir el Contenido del usuario que envías y que no infringe los derechos de terceros ni viola la ley aplicable.',
        ]),
      ],
    ),
    LegalSection(
      title: '7. Uso aceptable',
      blocks: [
        LegalParagraph('Aceptas no usar el Servicio para:'),
        LegalBulletList([
          'Violar cualquier ley o regulación aplicable;',
          'Cargar contenido ilegal, difamatorio, infractor o que viole la privacidad o derechos de propiedad intelectual de terceros;',
          'Introducir virus, malware u otro código dañino;',
          'Intentar acceso no autorizado al Servicio, otras cuentas o sistemas relacionados;',
          'Interferir o interrumpir la integridad o el rendimiento del Servicio;',
          'Usar el Servicio para cualquier fin distinto a la gestión legítima de servicios empresariales.',
        ]),
        LegalParagraph(
          'Nos reservamos el derecho de suspender o terminar cuentas que violen esta sección.',
        ),
      ],
    ),
    LegalSection(
      title: '8. Servicios e integraciones de terceros',
      blocks: [
        LegalParagraph(
          'El Servicio puede integrarse con servicios de terceros (p. ej., procesadores de pago, '
          'integraciones API disponibles en el plan Business, mapas o servicios de notificaciones). '
          'Tu uso de dichas integraciones está sujeto a los términos y la política de privacidad del '
          'tercero correspondiente, y YosbalTech no es responsable del desempeño o las prácticas de '
          'servicios de terceros.',
        ),
      ],
    ),
    LegalSection(
      title: '9. Propiedad intelectual',
      blocks: [
        LegalParagraph(
          'El Servicio, incluyendo su software, diseño, gráficos, marcas y contenido (excluyendo el '
          'Contenido del usuario), es propiedad de YosbalTech o sus licenciantes y está protegido por '
          'leyes de propiedad intelectual. Nada en estos Términos transfiere derechos de propiedad, '
          'excepto la licencia limitada otorgada en la Sección 4.',
        ),
      ],
    ),
    LegalSection(
      title: '10. Terminación',
      blocks: [
        LegalBulletList([
          'Puedes dejar de usar el Servicio y cancelar tu cuenta en cualquier momento a través de la configuración de la cuenta o contactando a soporte.',
          'Podemos suspender o terminar tu acceso al Servicio, total o parcialmente, si violas estos Términos, no pagas las tarifas aplicables o por cualquier motivo con aviso razonable, excepto cuando se justifique suspensión inmediata (p. ej., riesgo de seguridad o requisito legal).',
          'Al terminar, tu licencia para usar el Servicio finaliza de inmediato. Las disposiciones que por su naturaleza deban sobrevivir (p. ej., obligaciones de pago, exenciones, limitación de responsabilidad, ley aplicable) permanecerán vigentes.',
          'Podemos conservar y/o eliminar tus datos tras la terminación de acuerdo con nuestra Política de Privacidad y la ley aplicable.',
        ]),
      ],
    ),
    LegalSection(
      title: '11. Exención de garantías',
      blocks: [
        LegalParagraph(
          'EL SERVICIO SE PROPORCIONA "TAL CUAL" Y "SEGÚN DISPONIBILIDAD", SIN GARANTÍAS DE NINGÚN '
          'TIPO, YA SEAN EXPRESAS, IMPLÍCITAS O LEGALES, INCLUYENDO SIN LIMITACIÓN GARANTÍAS IMPLÍCITAS '
          'DE COMERCIABILIDAD, IDONEIDAD PARA UN FIN PARTICULAR, TITULARIDAD Y NO INFRACCIÓN. YOSBALTECH '
          'NO GARANTIZA QUE EL SERVICIO SERÁ ININTERRUMPIDO, LIBRE DE ERRORES O SEGURO, NI QUE SE '
          'CORREGIRÁN DEFECTOS.',
        ),
      ],
    ),
    LegalSection(
      title: '12. Limitación de responsabilidad',
      blocks: [
        LegalParagraph(
          'EN LA MÁXIMA MEDIDA PERMITIDA POR LA LEY, YOSBALTECH Y SUS DIRECTORES, EMPLEADOS Y AGENTES '
          'NO SERÁN RESPONSABLES POR DAÑOS INDIRECTOS, INCIDENTALES, ESPECIALES, CONSECUENTES O '
          'PUNITIVOS, NI POR PÉRDIDA DE BENEFICIOS, INGRESOS, DATOS U OPORTUNIDADES DE NEGOCIO, '
          'DERIVADOS DE O RELACIONADOS CON TU USO DEL SERVICIO, AUNQUE SE HAYA ADVERTIDO DE LA '
          'POSIBILIDAD DE DICHOS DAÑOS. LA RESPONSABILIDAD TOTAL AGREGADA DE YOSBALTECH DERIVADA DE '
          'O RELACIONADA CON ESTOS TÉRMINOS O EL SERVICIO NO EXCEDERÁ EL MONTO QUE PAGASTE A YOSBALTECH '
          'EN LOS DOCE (12) MESES ANTERIORES AL RECLAMO.',
        ),
        LegalParagraph(
          'Algunas jurisdicciones no permiten ciertas limitaciones de responsabilidad, por lo que '
          'algunas de las limitaciones anteriores pueden no aplicarte.',
        ),
      ],
    ),
    LegalSection(
      title: '13. Indemnización',
      blocks: [
        LegalParagraph(
          'Aceptas indemnizar, defender y eximir de responsabilidad a YosbalTech y sus afiliados '
          'frente a reclamaciones, daños, responsabilidades y gastos (incluyendo honorarios razonables '
          'de abogados) derivados de tu uso del Servicio, tu Contenido del usuario o tu violación de '
          'estos Términos o la ley aplicable.',
        ),
      ],
    ),
    LegalSection(
      title: '14. Modificaciones al Servicio y a los Términos',
      blocks: [
        LegalParagraph(
          'Podemos modificar o discontinuar cualquier parte del Servicio en cualquier momento. Podemos '
          'actualizar estos Términos periódicamente; los cambios materiales se notificarán a través del '
          'Servicio o por correo, y el uso continuado después de la fecha efectiva constituye aceptación '
          'de los Términos revisados.',
        ),
      ],
    ),
    LegalSection(
      title: '15. Ley aplicable y resolución de disputas',
      blocks: [
        LegalParagraph(
          'Estos Términos se rigen por las leyes del Estado de Georgia, EE. UU., sin tener en cuenta '
          'principios de conflicto de leyes. Cualquier disputa derivada de o relacionada con estos '
          'Términos o el Servicio se resolverá en los tribunales estatales y federales ubicados en el '
          'Condado de Fulton, Georgia, y consientes la jurisdicción personal de dichos tribunales.',
        ),
      ],
    ),
    LegalSection(
      title: '16. Disposiciones generales',
      blocks: [
        LegalBulletList([
          'Acuerdo completo: Estos Términos, junto con la Política de Privacidad, constituyen el acuerdo completo entre tú y YosbalTech respecto al Servicio.',
          'Divisibilidad: Si alguna disposición se considera inaplicable, las disposiciones restantes permanecerán en pleno vigor.',
          'No renuncia: La falta de ejercicio de cualquier derecho o disposición no se considerará renuncia.',
          'Cesión: No puedes ceder estos Términos sin nuestro consentimiento previo por escrito. Podemos ceder estos Términos en relación con una fusión, adquisición o venta de activos.',
          'Cumplimiento de exportación: Aceptas cumplir con todas las leyes y regulaciones aplicables de control de exportación y reexportación.',
          'Términos de Apple/Google App Store: Si descargas la app móvil desde Apple App Store o Google Play Store, tu uso también está sujeto a los términos estándar de esa plataforma, y este EULA es entre tú y YosbalTech, no el proveedor de la plataforma (excepto que el proveedor de la plataforma es beneficiario tercero de ciertas disposiciones según lo exijan los términos de esa plataforma).',
        ]),
      ],
    ),
  ],
  contactTitle: '17. Contáctanos',
  contactLines: [
    'Si tienes preguntas sobre estos Términos, contáctanos en:',
    'YosbalTech',
    'Correo: info@yosbaltech.com',
    'Dirección: Georgia, Alphareta 710 Weybridge PL',
  ],
);
