import 'package:flutter/material.dart';

class PerfilPacientePage extends StatelessWidget {
  const PerfilPacientePage({super.key});

  @override
  Widget build(BuildContext context) {
    // Datos del paciente (puedes reemplazar con datos dinámicos)
    final String nombre = "Juan Pérez";
    final String edad = "30 años";
    final String correo = "juan.perez@email.com";
    final String telefono = "+52 123 456 7890";

    return Scaffold(
      appBar: AppBar(
        title: const Text("Perfil del Paciente"),
        backgroundColor: Colors.teal,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            // Imagen del paciente
            CircleAvatar(
              radius: 60,
              backgroundImage: const AssetImage('assets/cena.png'),
            ),
            const SizedBox(height: 20),
            // Información del paciente
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
              elevation: 5,
              child: ListTile(
                leading: const Icon(Icons.person, color: Colors.teal),
                title: Text(nombre,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
              elevation: 5,
              child: ListTile(
                leading: const Icon(Icons.cake, color: Colors.teal),
                title: Text(edad,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
              elevation: 5,
              child: ListTile(
                leading: const Icon(Icons.email, color: Colors.teal),
                title: Text(correo,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
              elevation: 5,
              child: ListTile(
                leading: const Icon(Icons.phone, color: Colors.teal),
                title: Text(telefono,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
