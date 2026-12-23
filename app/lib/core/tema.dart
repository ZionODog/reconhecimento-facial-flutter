import 'package:flutter/material.dart';

const Color corErro = Color(0xFFD64545);
const Color corDestaque = Color(0xFF2A9D8F);
const Color corClara = Colors.white;

/// Fundo padrão das telas.
const BoxDecoration fundo = BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0B1D2A), Color(0xFF16384F)],
  ),
);
