import 'package:flutter/material.dart';

class ModuleModel {
  final String title;
  final String description;
  final IconData icon;
  final String category;

  const ModuleModel({
    required this.title,
    required this.description,
    required this.icon,
    required this.category,
  });
}