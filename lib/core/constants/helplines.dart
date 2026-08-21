class IndiaHelpline {
  final String title;
  final String number;
  final String description;
  final String iconName;

  const IndiaHelpline({
    required this.title,
    required this.number,
    required this.description,
    required this.iconName,
  });
}

class Helplines {
  static const List<IndiaHelpline> all = [
    IndiaHelpline(
      title: 'National Emergency',
      number: '112',
      description: 'Single emergency number across all Indian states (Police/Ambulance/Fire)',
      iconName: 'shield',
    ),
    IndiaHelpline(
      title: 'Women in Distress',
      number: '1091',
      description: '24x7 Women Police Helpline for immediate intervention',
      iconName: 'heart',
    ),
    IndiaHelpline(
      title: 'National Commission for Women',
      number: '7827170170',
      description: 'NCW 24x7 domestic violence and harassment helpline',
      iconName: 'account-group',
    ),
    IndiaHelpline(
      title: 'Domestic Abuse (181)',
      number: '181',
      description: 'Toll-free emergency helpline for women facing domestic violence',
      iconName: 'home-alert',
    ),
    IndiaHelpline(
      title: 'Cyber Crime Helpline',
      number: '1930',
      description: 'Reporting cyberstalking, harassment, and online abuse',
      iconName: 'laptop',
    ),
  ];
}
