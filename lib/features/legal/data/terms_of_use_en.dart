import '../domain/legal_document.dart';

/// Contenido en inglés de los Términos de Uso / EULA de YosbalTech.
const termsOfUseEn = LegalDocument(
  lastUpdated: 'Last updated: July 7, 2026',
  intro: [
    LegalParagraph(
      'These Terms of Use, including the End User License Agreement provisions below '
      '(collectively, the "Terms"), constitute a legally binding agreement between you '
      '("User," "you," or "your") and YosbalTech ("YosbalTech," "we," "us," or "our") '
      'governing your access to and use of the YosbalTech website, web application, and '
      'mobile applications for iOS and Android (collectively, the "Service").',
    ),
    LegalParagraph(
      'By creating an account, downloading, installing, or using the Service, you agree '
      'to be bound by these Terms. If you do not agree, do not use the Service.',
    ),
  ],
  sections: [
    LegalSection(
      title: '1. Eligibility',
      blocks: [
        LegalParagraph(
          'You must be at least 18 years old and have the authority to enter into a binding '
          'agreement, whether individually or on behalf of a business, to use the Service. '
          'By using the Service on behalf of an organization, you represent that you have the '
          'authority to bind that organization to these Terms.',
        ),
      ],
    ),
    LegalSection(
      title: '2. Description of Service',
      blocks: [
        LegalParagraph(
          'YosbalTech is a business management platform that allows users to create, assign, '
          'track, and document technical and maintenance services (including painting, repair, '
          'maintenance, resurfacing, and cleaning jobs), upload photo/video evidence, manage teams, '
          'generate invoices, process related payments, and access reports and analytics, across '
          'web and mobile applications.',
        ),
      ],
    ),
    LegalSection(
      title: '3. Accounts',
      blocks: [
        LegalBulletList([
          'You must provide accurate and complete information when creating an account and keep it up to date.',
          'You are responsible for maintaining the confidentiality of your login credentials and for all activity under your account.',
          'Account administrators are responsible for managing technician/team member access, roles, and permissions within their organization\'s account.',
          'You must notify us promptly of any unauthorized use of your account.',
        ]),
      ],
    ),
    LegalSection(
      title: '4. License Grant (EULA)',
      blocks: [
        LegalParagraph(
          'Subject to your compliance with these Terms, YosbalTech grants you a limited, '
          'non-exclusive, non-transferable, revocable license to download, install, and use the '
          'mobile and web applications on devices you own or control, solely for your internal '
          'business purposes in connection with the Service.',
        ),
        LegalParagraph('This license does not permit you to:'),
        LegalBulletList([
          'Copy, modify, or create derivative works of the Service or its underlying software;',
          'Reverse engineer, decompile, or disassemble any part of the Service, except where prohibited by applicable law;',
          'Rent, lease, sell, sublicense, distribute, or otherwise transfer the Service to any third party;',
          'Remove or alter any proprietary notices or branding;',
          'Use the Service to build a competing product;',
          'Circumvent any access, security, or usage limitations of the Service.',
        ]),
        LegalParagraph('All rights not expressly granted are reserved by YosbalTech.'),
      ],
    ),
    LegalSection(
      title: '5. Subscription Plans, Fees, and Payment',
      blocks: [
        LegalBulletList([
          'YosbalTech offers a free "Starter" plan and paid subscription plans ("Pro," "Business") with features and limits as described on our pricing page, which may change over time.',
          'Paid plans are billed on a recurring basis (e.g., monthly) until canceled. By subscribing, you authorize us (or our payment processor) to charge your designated payment method.',
          'Free trials, where offered, convert to a paid subscription at the end of the trial period unless canceled beforehand, as described at signup.',
          'All fees are exclusive of applicable taxes unless stated otherwise. You are responsible for any taxes associated with your purchase.',
          'You may cancel your subscription at any time; cancellation takes effect at the end of the current billing cycle. Except as required by law, fees already paid are non-refundable.',
          'We may change subscription pricing with prior notice; continued use after the effective date constitutes acceptance of the new pricing.',
          'Payment processing is handled by a third-party payment processor. Your use of payment features is also subject to that processor\'s terms.',
        ]),
      ],
    ),
    LegalSection(
      title: '6. User Content',
      blocks: [
        LegalParagraph(
          '"User Content" means any data, text, photos, videos, files, and other materials that '
          'you or your team members upload, submit, or create through the Service (including '
          'service evidence, client information, and notes).',
        ),
        LegalBulletList([
          'You retain ownership of your User Content.',
          'You grant YosbalTech a worldwide, non-exclusive, royalty-free license to host, store, process, transmit, display, and back up your User Content solely as necessary to provide and improve the Service.',
          'You are solely responsible for the accuracy, legality, and rights associated with your User Content, including obtaining any necessary consents from clients or third parties depicted in evidence (e.g., photos/videos taken at client properties).',
          'You represent that you have the right to upload and share the User Content you submit and that it does not infringe the rights of any third party or violate applicable law.',
        ]),
      ],
    ),
    LegalSection(
      title: '7. Acceptable Use',
      blocks: [
        LegalParagraph('You agree not to use the Service to:'),
        LegalBulletList([
          'Violate any applicable law or regulation;',
          'Upload content that is unlawful, defamatory, infringing, or that violates a third party\'s privacy or intellectual property rights;',
          'Introduce viruses, malware, or other harmful code;',
          'Attempt unauthorized access to the Service, other accounts, or related systems;',
          'Interfere with or disrupt the integrity or performance of the Service;',
          'Use the Service for any purpose other than legitimate business service management.',
        ]),
        LegalParagraph(
          'We reserve the right to suspend or terminate accounts that violate this section.',
        ),
      ],
    ),
    LegalSection(
      title: '8. Third-Party Services and Integrations',
      blocks: [
        LegalParagraph(
          'The Service may integrate with third-party services (e.g., payment processors, API '
          'integrations available on the Business plan, mapping, or notification services). Your '
          'use of such integrations is subject to the applicable third party\'s terms and privacy '
          'policy, and YosbalTech is not responsible for the performance or practices of '
          'third-party services.',
        ),
      ],
    ),
    LegalSection(
      title: '9. Intellectual Property',
      blocks: [
        LegalParagraph(
          'The Service, including its software, design, graphics, trademarks, and content '
          '(excluding User Content), is owned by YosbalTech or its licensors and is protected '
          'by intellectual property laws. Nothing in these Terms transfers any ownership rights '
          'to you except the limited license granted in Section 4.',
        ),
      ],
    ),
    LegalSection(
      title: '10. Termination',
      blocks: [
        LegalBulletList([
          'You may stop using the Service and cancel your account at any time through account settings or by contacting support.',
          'We may suspend or terminate your access to the Service, in whole or in part, if you violate these Terms, fail to pay applicable fees, or for any reason with reasonable notice, except where immediate suspension is warranted (e.g., security risk or legal requirement).',
          'Upon termination, your license to use the Service ends immediately. Provisions that by their nature should survive termination (e.g., payment obligations, disclaimers, limitation of liability, governing law) will survive.',
          'We may retain and/or delete your data following termination in accordance with our Privacy Policy and applicable law.',
        ]),
      ],
    ),
    LegalSection(
      title: '11. Disclaimer of Warranties',
      blocks: [
        LegalParagraph(
          'THE SERVICE IS PROVIDED "AS IS" AND "AS AVAILABLE," WITHOUT WARRANTIES OF ANY KIND, '
          'WHETHER EXPRESS, IMPLIED, OR STATUTORY, INCLUDING WITHOUT LIMITATION IMPLIED WARRANTIES '
          'OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, TITLE, AND NON-INFRINGEMENT. '
          'YOSBALTECH DOES NOT WARRANT THAT THE SERVICE WILL BE UNINTERRUPTED, ERROR-FREE, OR '
          'SECURE, OR THAT ANY DEFECTS WILL BE CORRECTED.',
        ),
      ],
    ),
    LegalSection(
      title: '12. Limitation of Liability',
      blocks: [
        LegalParagraph(
          'TO THE MAXIMUM EXTENT PERMITTED BY LAW, YOSBALTECH AND ITS OFFICERS, DIRECTORS, '
          'EMPLOYEES, AND AGENTS WILL NOT BE LIABLE FOR ANY INDIRECT, INCIDENTAL, SPECIAL, '
          'CONSEQUENTIAL, OR PUNITIVE DAMAGES, OR ANY LOSS OF PROFITS, REVENUE, DATA, OR BUSINESS '
          'OPPORTUNITIES, ARISING OUT OF OR RELATED TO YOUR USE OF THE SERVICE, EVEN IF ADVISED '
          'OF THE POSSIBILITY OF SUCH DAMAGES. YOSBALTECH\'S TOTAL AGGREGATE LIABILITY ARISING OUT '
          'OF OR RELATED TO THESE TERMS OR THE SERVICE SHALL NOT EXCEED THE AMOUNT YOU PAID TO '
          'YOSBALTECH IN THE TWELVE (12) MONTHS PRECEDING THE CLAIM.',
        ),
        LegalParagraph(
          'Some jurisdictions do not allow certain limitations of liability, so some of the above '
          'limitations may not apply to you.',
        ),
      ],
    ),
    LegalSection(
      title: '13. Indemnification',
      blocks: [
        LegalParagraph(
          'You agree to indemnify, defend, and hold harmless YosbalTech and its affiliates from '
          'any claims, damages, liabilities, and expenses (including reasonable attorneys\' fees) '
          'arising out of your use of the Service, your User Content, or your violation of these '
          'Terms or applicable law.',
        ),
      ],
    ),
    LegalSection(
      title: '14. Modifications to the Service and Terms',
      blocks: [
        LegalParagraph(
          'We may modify or discontinue any part of the Service at any time. We may update these '
          'Terms from time to time; material changes will be notified through the Service or by '
          'email, and continued use after the effective date constitutes acceptance of the revised Terms.',
        ),
      ],
    ),
    LegalSection(
      title: '15. Governing Law and Dispute Resolution',
      blocks: [
        LegalParagraph(
          'These Terms are governed by the laws of the State of Georgia, USA, without regard to '
          'conflict-of-law principles. Any disputes arising out of or relating to these Terms or '
          'the Service shall be resolved in the state and federal courts located in Fulton County, '
          'Georgia, and you consent to the personal jurisdiction of such courts.',
        ),
      ],
    ),
    LegalSection(
      title: '16. General Provisions',
      blocks: [
        LegalBulletList([
          'Entire Agreement: These Terms, together with the Privacy Policy, constitute the entire agreement between you and YosbalTech regarding the Service.',
          'Severability: If any provision is found unenforceable, the remaining provisions will remain in full effect.',
          'No Waiver: Failure to enforce any right or provision will not be deemed a waiver.',
          'Assignment: You may not assign these Terms without our prior written consent. We may assign these Terms in connection with a merger, acquisition, or sale of assets.',
          'Export Compliance: You agree to comply with all applicable export and re-export control laws and regulations.',
          'Apple/Google App Store Terms: If you download the mobile app from the Apple App Store or Google Play Store, your use is also subject to that platform\'s standard terms, and this EULA is between you and YosbalTech, not the platform provider (except that the platform provider is a third-party beneficiary of certain provisions as required by that platform\'s terms).',
        ]),
      ],
    ),
  ],
  contactTitle: '17. Contact Us',
  contactLines: [
    'If you have questions about these Terms, contact us at:',
    'YosbalTech',
    'Email: info@yosbaltech.com',
    'Address: Georgia, Alphareta 710 Weybridge PL',
  ],
);
