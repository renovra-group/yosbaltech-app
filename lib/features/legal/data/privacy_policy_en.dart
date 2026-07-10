import '../domain/legal_document.dart';

/// Contenido en inglés de la Política de Privacidad de YosbalTech.
const privacyPolicyEn = LegalDocument(
  lastUpdated: 'Last updated: July 7, 2026',
  intro: [
    LegalParagraph(
      'This Privacy Policy describes how YosbalTech ("YosbalTech," "we," "us," or "our") '
      'collects, uses, discloses, and protects information when you use our website, '
      'web application, and mobile applications for iOS and Android (collectively, the "Service").',
    ),
    LegalParagraph(
      'By accessing or using the Service, you agree to the collection and use of information '
      'in accordance with this Privacy Policy. If you do not agree, please do not use the Service.',
    ),
  ],
  sections: [
    LegalSection(
      title: '1. Information We Collect',
      subsections: [
        LegalSubsection(
          title: '1.1 Information You Provide Directly',
          blocks: [
            LegalBulletList([
              'Account information: name, email address, phone number, company/business name, password, and role (e.g., business owner, technician, administrator).',
              'Business and service data: client names, service addresses, job/service descriptions, service types (painting, repair, maintenance, resurfacing, cleaning, etc.), pricing, and notes.',
              'Team information: technician profiles, roles, permissions, and assignments created by account administrators.',
              'Evidence and media: photos, videos, and files uploaded to document services before, during, and after completion.',
              'Billing information: invoices, payment records, and transaction history. Actual card/bank details are collected and processed by our third-party payment processor (see Section 4); we do not store full payment card numbers on our servers.',
              'Communications: messages you send us through support channels, contact forms, or in-app chat.',
            ]),
          ],
        ),
        LegalSubsection(
          title: '1.2 Information Collected Automatically',
          blocks: [
            LegalBulletList([
              'Device and usage data: IP address, browser type, operating system, device identifiers, app version, and usage patterns (pages visited, features used, session duration).',
              'Location data: if you enable location services on the mobile app, we may collect approximate or precise device location to associate field technicians with service jobs. You can disable this at any time in your device settings.',
              'Camera and media library access: the mobile app requests camera and photo library permissions to allow technicians to capture and upload evidence. Access is used only when you actively use this feature.',
              'Push notification tokens: to deliver real-time alerts about service assignments and status updates.',
              'Cookies and similar technologies: used on the web app for authentication, preferences, and analytics (see Section 6).',
            ]),
          ],
        ),
        LegalSubsection(
          title: '1.3 Information from Third Parties',
          blocks: [
            LegalBulletList([
              'Payment confirmation and subscription status from our payment processor.',
              'Data you import via API integrations you configure (Business plan).',
            ]),
          ],
        ),
      ],
    ),
    LegalSection(
      title: '2. How We Use Your Information',
      blocks: [
        LegalParagraph('We use collected information to:'),
        LegalNumberedList([
          'Provide, operate, and maintain the Service, including service tracking, scheduling, and team management.',
          'Process subscriptions, invoices, and payments.',
          'Send transactional and operational communications (service assignments, status changes, billing notices).',
          'Send push, email, or SMS notifications you have opted into.',
          'Generate reports and analytics for your account (Pro and Business plans).',
          'Improve, personalize, and troubleshoot the Service.',
          'Detect, prevent, and address fraud, abuse, or security incidents.',
          'Comply with legal obligations and enforce our Terms of Use.',
          'Communicate product updates, offers, or marketing (you may opt out at any time).',
        ]),
      ],
    ),
    LegalSection(
      title: '3. Legal Basis for Processing (where applicable)',
      blocks: [
        LegalParagraph(
          'Where required (e.g., under the GDPR for users in the European Economic Area), '
          'we process personal data based on: performance of a contract, our legitimate business '
          'interests, your consent, and compliance with legal obligations.',
        ),
      ],
    ),
    LegalSection(
      title: '4. How We Share Your Information',
      blocks: [
        LegalParagraph('We do not sell your personal information. We may share information with:'),
        LegalBulletList([
          'Service providers: cloud hosting, storage, payment processing (e.g., Stripe), email/SMS delivery, push notification services, analytics providers, and customer support tools, under contractual confidentiality obligations.',
          'Your organization: if you are a technician or team member, your account administrator can access your profile, assigned services, and uploaded evidence.',
          'Business transfers: in connection with a merger, acquisition, financing, or sale of assets, subject to standard confidentiality protections.',
          'Legal requirements: if required by law, regulation, legal process, or governmental request, or to protect the rights, property, or safety of YosbalTech, our users, or others.',
          'With your consent: for any other purpose disclosed to you at the time of collection.',
        ]),
      ],
    ),
    LegalSection(
      title: '5. Data Retention',
      blocks: [
        LegalParagraph(
          'We retain personal information for as long as your account is active or as needed to provide '
          'the Service, comply with legal obligations, resolve disputes, and enforce our agreements. '
          'Service records and evidence (photos/videos) are retained according to your account\'s plan '
          'and settings, or until you request deletion, subject to legal retention requirements '
          '(e.g., invoicing/tax records).',
        ),
      ],
    ),
    LegalSection(
      title: '6. Cookies and Tracking Technologies',
      blocks: [
        LegalParagraph(
          'The web app uses cookies and similar technologies to keep you logged in, remember preferences, '
          'and understand usage patterns through analytics tools. You can control cookies through your '
          'browser settings; disabling certain cookies may limit functionality.',
        ),
      ],
    ),
    LegalSection(
      title: '7. Data Security',
      blocks: [
        LegalParagraph(
          'We implement industry-standard technical and organizational measures, including encryption in '
          'transit, access controls, and secure cloud infrastructure, to protect your information. No method '
          'of transmission or storage is 100% secure, and we cannot guarantee absolute security.',
        ),
      ],
    ),
    LegalSection(
      title: '8. International Data Transfers',
      blocks: [
        LegalParagraph(
          'Your information may be processed and stored on servers located outside your country of '
          'residence, including in the United States. Where required, we implement appropriate safeguards '
          'for such transfers.',
        ),
      ],
    ),
    LegalSection(
      title: '9. Your Rights and Choices',
      blocks: [
        LegalParagraph('Depending on your location, you may have the right to:'),
        LegalBulletList([
          'Access, correct, or update your personal information.',
          'Request deletion of your personal information, subject to legal exceptions.',
          'Object to or restrict certain processing.',
          'Request a copy of your data in a portable format.',
          'Withdraw consent where processing is based on consent.',
          'Opt out of marketing communications via the unsubscribe link or account settings.',
        ]),
        LegalParagraph(
          'To exercise these rights, contact us at info@yosbaltech.com. We may need to verify your identity before fulfilling a request.',
        ),
        LegalParagraph(
          'California residents: you may have additional rights under the California Consumer Privacy Act (CCPA), including the right to know, delete, and opt out of the "sale" or "sharing" of personal information (we do not sell personal information).',
        ),
      ],
    ),
    LegalSection(
      title: '10. Children\'s Privacy',
      blocks: [
        LegalParagraph(
          'The Service is intended for business use and is not directed to individuals under 18. We do not '
          'knowingly collect personal information from children. If we become aware that we have collected '
          'such information, we will delete it.',
        ),
      ],
    ),
    LegalSection(
      title: '11. Third-Party Links and Services',
      blocks: [
        LegalParagraph(
          'The Service may contain links to third-party websites or integrate with third-party services '
          '(e.g., payment processors, API integrations). We are not responsible for the privacy practices '
          'of those third parties. Review their privacy policies separately.',
        ),
      ],
    ),
    LegalSection(
      title: '12. Changes to This Privacy Policy',
      blocks: [
        LegalParagraph(
          'We may update this Privacy Policy from time to time. We will notify you of material changes by '
          'posting the updated policy with a new "Last updated" date, and, where required, through additional '
          'notice (e.g., email or in-app notification).',
        ),
      ],
    ),
  ],
  contactTitle: '13. Contact Us',
  contactLines: [
    'If you have questions about this Privacy Policy or our data practices, contact us at:',
    'YosbalTech',
    'Email: info@yosbaltech.com',
    'Address: Georgia, Alphareta 710 Weybridge PL',
  ],
);
