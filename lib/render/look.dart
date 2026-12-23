import 'package:flutter/material.dart';

const ink = Color(0xFF2B1B2E), paper = Color(0xFFFFF4DF), kiteRed = Color(0xFFE8503A), kiteGold = Color(0xFFFFC145), leaf = Color(0xFF3F7D58);

/// Colours of one isle, back to front.
class Look {
  const Look(this.sky, this.sun, this.far, this.mid, this.near, this.top, this.soil, this.deep, this.accent);
  final List<Color> sky;
  final Color sun, far, mid, near, top, soil, deep, accent;
}

const looks = [
  Look([Color(0xFFFFB37A), Color(0xFFFFD9A0), Color(0xFFFFF0CC)], Color(0xFFFFF7DC), Color(0xFFE9A98A), Color(0xFF8FA873), Color(0xFF55835A), Color(0xFF8CC152), Color(0xFF9B5F43), Color(0xFF5E3634), Color(0xFFE8503A)),
  Look([Color(0xFF1C1B45), Color(0xFF3B2A68), Color(0xFF7A4683)], Color(0xFFFFC46B), Color(0xFF3A2C66), Color(0xFF2C2354), Color(0xFF1E1A41), Color(0xFF4FC3A1), Color(0xFF4A3A6E), Color(0xFF241D45), Color(0xFFFFB347)),
  Look([Color(0xFF5DA9E0), Color(0xFFA5D8F0), Color(0xFFF3FBFF)], Color(0xFFFFFFFF), Color(0xFFBBDDF0), Color(0xFF86B8D8), Color(0xFF5B8FBA), Color(0xFFFFFFFF), Color(0xFF6D94BC), Color(0xFF37557F), Color(0xFFF277A0)),
  Look([Color(0xFF23263A), Color(0xFF4B4660), Color(0xFFC77B6B)], Color(0xFFFFD0A8), Color(0xFF4C4861), Color(0xFF383650), Color(0xFF282739), Color(0xFFB59BD6), Color(0xFF57506E), Color(0xFF2A2740), Color(0xFFFF7A59)),
];
