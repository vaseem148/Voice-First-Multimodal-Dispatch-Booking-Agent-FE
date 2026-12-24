import 'package:latlong2/latlong.dart';
import 'package:nida_app/map/labels.dart';

/// The communities that one looks for first on a map of Dubai, for maps that come before the list of the server (`listPlaces`).
/// The most important ones stand first, because labels that would touch are left out.
const dubaiLabels = [
  MapLabel(LatLng(25.0783, 55.1409), en: 'Dubai Marina', ar: 'دبي مارينا'),
  MapLabel(LatLng(25.1183, 55.1338), en: 'Palm Jumeirah', ar: 'نخلة جميرا', water: true),
  MapLabel(LatLng(25.1948, 55.2782), en: 'Downtown', ar: 'وسط المدينة'),
  MapLabel(LatLng(25.2728, 55.3203), en: 'Deira', ar: 'ديرة'),
  MapLabel(LatLng(25.1217, 55.3855), en: 'Silicon Oasis', ar: 'واحة السيليكون'),
  MapLabel(LatLng(25.0536, 55.2755), en: 'Arabian Ranches', ar: 'المرابع العربية'),
  MapLabel(LatLng(24.9957, 55.1847), en: 'Investments Park', ar: 'مجمع الاستثمار'),
  MapLabel(LatLng(25.2218, 55.4231), en: 'Mirdif', ar: 'مردف'),
  MapLabel(LatLng(25.1396, 55.238), en: 'Al Quoz', ar: 'القوز'),
  MapLabel(LatLng(25.0995, 55.2017), en: 'Al Barsha', ar: 'البرشاء'),
  MapLabel(LatLng(25.0566, 55.208), en: 'JVC', ar: 'قرية جميرا الدائرية'),
  MapLabel(LatLng(25.1045, 55.2455), en: 'Dubai Hills', ar: 'دبي هيلز'),
  MapLabel(LatLng(25.0305, 55.1522), en: 'Al Furjan', ar: 'الفرجان'),
  MapLabel(LatLng(25.2407, 55.352), en: 'Al Garhoud', ar: 'القرهود'),
  MapLabel(LatLng(25.165, 55.41), en: 'International City', ar: 'المدينة العالمية'),
  MapLabel(LatLng(25.1795, 55.2684), en: 'Business Bay', ar: 'الخليج التجاري'),
  MapLabel(LatLng(25.2, 55.243), en: 'Jumeirah', ar: 'جميرا'),
];
