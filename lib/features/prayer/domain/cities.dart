/// Small offline city list for manual location entry (no network geocoding).
class CityOption {
  const CityOption(this.name, this.lat, this.lng);
  final String name;
  final double lat;
  final double lng;
}

const offlineCities = <CityOption>[
  CityOption('Makkah, Saudi Arabia', 21.4225, 39.8262),
  CityOption('Madinah, Saudi Arabia', 24.5247, 39.5692),
  CityOption('Riyadh, Saudi Arabia', 24.7136, 46.6753),
  CityOption('Jeddah, Saudi Arabia', 21.4858, 39.1925),
  CityOption('Doha, Qatar', 25.2854, 51.5310),
  CityOption('Dubai, UAE', 25.2048, 55.2708),
  CityOption('Abu Dhabi, UAE', 24.4539, 54.3773),
  CityOption('Chennai, India', 13.0827, 80.2707),
  CityOption('Madurai, India', 9.9252, 78.1198),
  CityOption('Tiruchirappalli, India', 10.7905, 78.7047),
  CityOption('Coimbatore, India', 11.0168, 76.9558),
  CityOption('Hyderabad, India', 17.3850, 78.4867),
  CityOption('Mumbai, India', 19.0760, 72.8777),
  CityOption('Delhi, India', 28.7041, 77.1025),
  CityOption('Colombo, Sri Lanka', 6.9271, 79.8612),
  CityOption('Kandy, Sri Lanka', 7.2906, 80.6337),
  CityOption('Kuala Lumpur, Malaysia', 3.1390, 101.6869),
  CityOption('Singapore', 1.3521, 103.8198),
  CityOption('Jakarta, Indonesia', -6.2088, 106.8456),
  CityOption('Karachi, Pakistan', 24.8607, 67.0011),
  CityOption('Lahore, Pakistan', 31.5820, 74.3294),
  CityOption('Dhaka, Bangladesh', 23.8103, 90.4125),
  CityOption('London, UK', 51.5074, -0.1278),
  CityOption('Birmingham, UK', 52.4862, -1.8904),
  CityOption('Toronto, Canada', 43.6532, -79.3832),
  CityOption('New York, USA', 40.7128, -74.0060),
  CityOption('Chicago, USA', 41.8781, -87.6298),
  CityOption('Sydney, Australia', -33.8688, 151.2093),
];
