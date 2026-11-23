import 'package:flutter/material.dart';

class ServiceCategory {
  final String name;
  final IconData icon;
  final int basePrice; // harga paket Basic
  const ServiceCategory(this.name, this.icon, this.basePrice);

  static const all = [
    ServiceCategory('Desain Grafis', Icons.palette, 25000),
    ServiceCategory('Fotografi', Icons.camera_alt, 100000),
    ServiceCategory('Edit Video', Icons.videocam, 50000),
    ServiceCategory('Buat Web', Icons.language, 300000),
    ServiceCategory('Percetakan', Icons.print, 15000),
    ServiceCategory('Les Privat', Icons.school, 75000),
  ];
}
