class SafeHub {
  final String id;
  final String name;
  final String building;
  final double latitude;
  final double longitude;
  final int radiusMeters;
  final String verifiedStaff;

  const SafeHub({
    required this.id,
    required this.name,
    required this.building,
    required this.latitude,
    required this.longitude,
    this.radiusMeters = 75,
    required this.verifiedStaff,
  });

  static const List<SafeHub> mvsrHubs = [
    SafeHub(
      id: 'HUB-LIB',
      name: 'Central Library Safe Hub',
      building: 'Main Library 1st Floor Desk',
      latitude: 17.3005,
      longitude: 78.5320,
      radiusMeters: 75,
      verifiedStaff: 'Mr. N. Rao (Staff In-Charge)',
    ),
    SafeHub(
      id: 'HUB-IT',
      name: 'IT Block Lobby Hub',
      building: 'IT Department Ground Floor',
      latitude: 17.3012,
      longitude: 78.5325,
      radiusMeters: 75,
      verifiedStaff: 'K. Sunita (Lab Asst.)',
    ),
    SafeHub(
      id: 'HUB-INNOV',
      name: 'Innovation Lab Desk',
      building: 'R&D Innovation Center',
      latitude: 17.3008,
      longitude: 78.5315,
      radiusMeters: 75,
      verifiedStaff: 'Dr. V. Sharma (Faculty Lead)',
    ),
    SafeHub(
      id: 'HUB-STUDENT',
      name: 'Student Center Hub',
      building: 'Campus Cafeteria & Activity Area',
      latitude: 17.3018,
      longitude: 78.5322,
      radiusMeters: 75,
      verifiedStaff: 'Student Council Desk',
    ),
  ];
}
