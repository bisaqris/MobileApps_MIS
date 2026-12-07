class ProfileOptions {
  const ProfileOptions({required this.skills, required this.positions, required this.banks});

  static const empty = ProfileOptions(skills: [], positions: [], banks: []);

  final List<String> skills;
  final List<String> positions;
  final List<String> banks;
}
