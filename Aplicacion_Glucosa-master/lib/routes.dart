import 'package:flutter/material.dart';
import 'main.dart';
import 'package:esos4/menupaciente.dart';
import 'package:esos4/glucossa.dart';
import 'package:esos4/citaspage.dart';
import 'package:esos4/PerfilPacientePage.dart'; 

final Map<String, WidgetBuilder> appRoutes = {
  '/': (context) => const LoginScreen(),
  '/menuPaciente': (context) => const MenuPaciente(),
  '/glucosa': (context) => const GlucosaPage(),
  '/citas': (context) => const CitasPage(), 
  '/perfil': (context) => const PerfilPacientePage(), 

};
