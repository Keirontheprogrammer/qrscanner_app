class Lab {
  final String id;
  final String name;
  final double lat, lng;
  final int radiusM;
  final String lunchStart, lunchEnd;
  Lab({required this.id, required this.name, required this.lat, required this.lng,
       required this.radiusM, required this.lunchStart, required this.lunchEnd});
  factory Lab.fromMap(Map m) => Lab(
    id: m['id'], name: m['name'],
    lat: (m['lat'] as num).toDouble(),
    lng: (m['lng'] as num).toDouble(),
    radiusM: m['radius_m'],
    lunchStart: m['lunch_start'],
    lunchEnd: m['lunch_end'],
  );
}
