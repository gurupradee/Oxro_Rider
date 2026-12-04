class PartnerTermsRule {
  const PartnerTermsRule(this.heading, this.body);

  final String heading;
  final String body;
}

class PartnerTermsTopic {
  const PartnerTermsTopic({
    required this.title,
    required this.rules,
    this.showFareTable = false,
  });

  final String title;
  final List<PartnerTermsRule> rules;
  final bool showFareTable;
}

// Plain-language copy for the existing demo terms (v0.2).
const partnerTermsTopics = [
  PartnerTermsTopic(
    title: 'Account & documents',
    rules: [
      PartnerTermsRule(
        'Use your own account',
        'Use your verified rider account. Keep your name, documents, vehicle and payout details up to date.',
      ),
      PartnerTermsRule(
        'Keep the required documents valid',
        'Keep your driving licence, vehicle documents and insurance valid wherever required. Follow the traffic and delivery rules that apply to you.',
      ),
      PartnerTermsRule(
        'Protect your login',
        'Keep your login details private. In the demo, use Edit Profile to update your mobile number. Use a number you control. Live account changes will follow the approved verification process.',
      ),
    ],
  ),
  PartnerTermsTopic(
    title: 'Shifts & online time',
    rules: [
      PartnerTermsRule(
        'Check your slot',
        'Check the date and time before booking. Avoid overlapping slots. Go online when you are ready for orders.',
      ),
      PartnerTermsRule(
        'Online time counts toward attendance',
        'Recorded online sessions count toward attendance and shift completion. When you go offline, offers and online time stop. You can go online again during your booked shift. Report incorrect attendance in Help & Support.',
      ),
      PartnerTermsRule(
        'Cancel a slot if you cannot work',
        'Cancel the booking when the option is available. Take a break whenever safety requires it. Work at a safe pace.',
      ),
    ],
  ),
  PartnerTermsTopic(
    title: 'Pickup & delivery',
    rules: [
      PartnerTermsRule(
        'Pick up the correct order',
        'Check the order ID, restaurant and customer address. Follow pickup and handover instructions. Keep the food packaging safe.',
      ),
      PartnerTermsRule(
        'Complete the order after handover',
        'Hand over the order and complete the required verification. Enter the customer’s OTP when the app asks for it. Then mark the order delivered.',
      ),
      PartnerTermsRule(
        'Get help if delivery is blocked',
        'Use order Help if the restaurant is closed, the customer is unavailable or you cannot deliver safely.',
      ),
    ],
  ),
  PartnerTermsTopic(
    title: 'Distance pay & limits',
    showFareTable: true,
    rules: [
      PartnerTermsRule(
        'How distance pay works',
        'Distance pay uses the route from the restaurant to the customer. The trip to the restaurant is excluded. The pay quote stays fixed from order acceptance through completion.',
      ),
      PartnerTermsRule(
        'Tier 2 rates',
        'Tier 2 uses its existing test rates in the demo while a separate rate card awaits approval.',
      ),
      PartnerTermsRule(
        'Bonuses and tips',
        'Eligible order bonuses and customer tips are listed separately from distance pay. The incentive and COD rules on this page also apply.',
      ),
    ],
  ),
  PartnerTermsTopic(
    title: 'COD, cash & UPI',
    rules: [
      PartnerTermsRule(
        'Collect the exact amount',
        'COD means payment on delivery. Collect only the amount due shown in the app. For cash, both entries of the amount received must match the bill. For prepaid orders, the customer has already paid.',
      ),
      PartnerTermsRule(
        'Use OXRO’s payment option',
        'Use the authorised OXRO payment option. Confirm UPI only after the payment is received. Keep personal QR codes and extra charges out of the transaction.',
      ),
      PartnerTermsRule(
        'Settle cash collected for orders',
        'Cash collected goes toward the order settlement. Your delivery earnings are tracked separately. Check the COD balance and deposit or settle it through the authorised process.',
      ),
      PartnerTermsRule(
        'Cash limit and payment issues',
        'The app may limit new COD orders when you reach the cash limit. If the amount is wrong or payment is pending, report it through order Help and confirm payment after it clears.',
      ),
    ],
  ),
  PartnerTermsTopic(
    title: 'Earnings & weekly payouts',
    rules: [
      PartnerTermsRule(
        'Check earnings and the statement',
        'Review delivery pay, incentives and the settlement statement. The customer’s bill and your earnings are recorded separately.',
      ),
      PartnerTermsRule(
        'Weekly cutoff in the demo',
        'The demo week closes at midnight as Monday begins, India time. The settlement includes cash owed and recorded credits. A pending payout means the bank transfer is still unconfirmed.',
      ),
      PartnerTermsRule(
        'Change your payout account',
        'Request a bank account change through support. The current account stays active until the new one is verified and approved. Keep banking passwords and OTPs private.',
      ),
      PartnerTermsRule(
        'Report a missing payout',
        'Send the order ID or settlement reference to support if your earnings look wrong. Live payout timing, deductions and taxes will follow the approved agreement.',
      ),
    ],
  ),
  PartnerTermsTopic(
    title: 'Incentives',
    rules: [
      PartnerTermsRule(
        'Check the offer',
        'Daily incentives depend on eligible completed orders, recorded online time and the offer’s conditions. Offers can vary by campaign. Check the conditions before booking and report differences to support.',
      ),
      PartnerTermsRule(
        'Demo attendance windows',
        'Part-time requires at least 4 hours 30 minutes online between 6 PM and 11 PM. Full-time also requires at least 3 hours 45 minutes online between 11 AM and 3 PM.',
      ),
      PartnerTermsRule(
        'Daily limits and reward amount',
        'The demo permits up to one cancelled booking, one incomplete shift and one rejected order per day for eligibility. The highest qualifying reward is credited once. Ride safely even when an incentive is close.',
      ),
    ],
  ),
  PartnerTermsTopic(
    title: 'Safety & conduct',
    rules: [
      PartnerTermsRule(
        'Ride safely',
        'Use a suitable helmet where required. Follow traffic rules. Park somewhere safe before using your phone.',
      ),
      PartnerTermsRule(
        'Respect customers and staff',
        'Treat customers, restaurant staff and other riders with respect. Avoid harassment, threats, discrimination and unsafe driving.',
      ),
      PartnerTermsRule(
        'Stop when it is unsafe to ride',
        'Avoid riding under the influence or when too tired to drive safely. In an emergency, move to safety and contact local emergency services.',
      ),
    ],
  ),
  PartnerTermsTopic(
    title: 'Privacy & fair use',
    rules: [
      PartnerTermsRule(
        'Use customer details for delivery',
        'Use customer names, numbers, addresses and order details for the assigned delivery. Keep them private and avoid saving them for personal use.',
      ),
      PartnerTermsRule(
        'Keep passwords and OTPs private',
        'Keep login OTPs, passwords and sensitive banking information private, including when someone claims to be from support. Use the official account and help screens.',
      ),
      PartnerTermsRule(
        'Keep delivery and payment records accurate',
        'Keep deliveries, attendance, location and payment records genuine. Use your own rider account.',
      ),
    ],
  ),
  PartnerTermsTopic(
    title: 'Support & disputes',
    rules: [
      PartnerTermsRule(
        'Include the relevant reference',
        'Use Help & Support for order, payment, attendance, account or safety concerns. Include the relevant order or settlement reference and explain what happened.',
      ),
      PartnerTermsRule(
        'How concerns are reviewed',
        'Authorised support reviews disputed records and suspected misuse. This demo draft is for information. Penalties or account restrictions require an approved process.',
      ),
    ],
  ),
];
