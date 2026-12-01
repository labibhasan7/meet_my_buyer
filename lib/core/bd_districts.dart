import 'dart:math' as math;

/// One of Bangladesh's 64 districts, with its division and approximate centre.
class District {
  final String name;
  final String division;
  final double lat;
  final double lng;
  const District(this.name, this.division, this.lat, this.lng);
}

/// Names match the backend's list (app/core/bd_districts.py).
const List<District> bdDistricts = [
  // Dhaka
  District('Dhaka', 'Dhaka', 23.8103, 90.4125),
  District('Gazipur', 'Dhaka', 24.0023, 90.4264),
  District('Narayanganj', 'Dhaka', 23.6238, 90.5000),
  District('Narsingdi', 'Dhaka', 23.9322, 90.7150),
  District('Munshiganj', 'Dhaka', 23.5422, 90.5305),
  District('Manikganj', 'Dhaka', 23.8617, 90.0003),
  District('Tangail', 'Dhaka', 24.2513, 89.9167),
  District('Kishoreganj', 'Dhaka', 24.4449, 90.7766),
  District('Faridpur', 'Dhaka', 23.6070, 89.8429),
  District('Madaripur', 'Dhaka', 23.1641, 90.1897),
  District('Shariatpur', 'Dhaka', 23.2423, 90.4348),
  District('Rajbari', 'Dhaka', 23.7574, 89.6445),
  District('Gopalganj', 'Dhaka', 23.0050, 89.8266),
  // Chattogram
  District('Chattogram', 'Chattogram', 22.3569, 91.7832),
  District("Cox's Bazar", 'Chattogram', 21.4272, 92.0058),
  District('Cumilla', 'Chattogram', 23.4607, 91.1809),
  District('Brahmanbaria', 'Chattogram', 23.9571, 91.1119),
  District('Chandpur', 'Chattogram', 23.2333, 90.6713),
  District('Feni', 'Chattogram', 23.0159, 91.3976),
  District('Noakhali', 'Chattogram', 22.8696, 91.0995),
  District('Lakshmipur', 'Chattogram', 22.9447, 90.8282),
  District('Khagrachhari', 'Chattogram', 23.1193, 91.9847),
  District('Rangamati', 'Chattogram', 22.6533, 92.1750),
  District('Bandarban', 'Chattogram', 22.1953, 92.2184),
  // Rajshahi
  District('Rajshahi', 'Rajshahi', 24.3745, 88.6042),
  District('Bogura', 'Rajshahi', 24.8465, 89.3773),
  District('Pabna', 'Rajshahi', 24.0064, 89.2372),
  District('Sirajganj', 'Rajshahi', 24.4534, 89.7007),
  District('Natore', 'Rajshahi', 24.4206, 89.0003),
  District('Naogaon', 'Rajshahi', 24.8090, 88.9420),
  District('Chapainawabganj', 'Rajshahi', 24.5965, 88.2776),
  District('Joypurhat', 'Rajshahi', 25.0968, 89.0227),
  // Khulna
  District('Khulna', 'Khulna', 22.8456, 89.5403),
  District('Jashore', 'Khulna', 23.1664, 89.2081),
  District('Satkhira', 'Khulna', 22.7185, 89.0705),
  District('Bagerhat', 'Khulna', 22.6516, 89.7859),
  District('Kushtia', 'Khulna', 23.9013, 89.1205),
  District('Jhenaidah', 'Khulna', 23.5450, 89.1726),
  District('Magura', 'Khulna', 23.4873, 89.4199),
  District('Narail', 'Khulna', 23.1725, 89.5127),
  District('Chuadanga', 'Khulna', 23.6402, 88.8418),
  District('Meherpur', 'Khulna', 23.7622, 88.6318),
  // Barishal
  District('Barishal', 'Barishal', 22.7010, 90.3535),
  District('Patuakhali', 'Barishal', 22.3596, 90.3299),
  District('Bhola', 'Barishal', 22.6859, 90.6482),
  District('Pirojpur', 'Barishal', 22.5841, 89.9720),
  District('Jhalokathi', 'Barishal', 22.6406, 90.1987),
  District('Barguna', 'Barishal', 22.0953, 90.1121),
  // Sylhet
  District('Sylhet', 'Sylhet', 24.8949, 91.8687),
  District('Moulvibazar', 'Sylhet', 24.4829, 91.7774),
  District('Habiganj', 'Sylhet', 24.3745, 91.4155),
  District('Sunamganj', 'Sylhet', 25.0715, 91.3992),
  // Rangpur
  District('Rangpur', 'Rangpur', 25.7439, 89.2752),
  District('Dinajpur', 'Rangpur', 25.6217, 88.6355),
  District('Kurigram', 'Rangpur', 25.8072, 89.6295),
  District('Gaibandha', 'Rangpur', 25.3288, 89.5281),
  District('Nilphamari', 'Rangpur', 25.9318, 88.8560),
  District('Lalmonirhat', 'Rangpur', 25.9923, 89.2847),
  District('Thakurgaon', 'Rangpur', 26.0337, 88.4617),
  District('Panchagarh', 'Rangpur', 26.3411, 88.5542),
  // Mymensingh
  District('Mymensingh', 'Mymensingh', 24.7471, 90.4203),
  District('Jamalpur', 'Mymensingh', 24.9375, 89.9378),
  District('Netrokona', 'Mymensingh', 24.8835, 90.7290),
  District('Sherpur', 'Mymensingh', 25.0205, 90.0153),
];

/// The district whose centre is nearest to this point, or null when the
/// point is clearly outside Bangladesh (more than ~150 km from any centre).
/// Runs on the device; the coordinates are never sent anywhere.
District? nearestDistrict(double lat, double lng) {
  District? best;
  var bestKm = double.infinity;
  for (final d in bdDistricts) {
    final km = _distanceKm(lat, lng, d.lat, d.lng);
    if (km < bestKm) {
      bestKm = km;
      best = d;
    }
  }
  return bestKm <= 150 ? best : null;
}

double _distanceKm(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

/// Districts grouped by division, for pickers.
Map<String, List<District>> districtsByDivision() {
  final out = <String, List<District>>{};
  for (final d in bdDistricts) {
    out.putIfAbsent(d.division, () => []).add(d);
  }
  return out;
}
