import 'package:flutter/material.dart';


class FarmaciasPage extends StatelessWidget {
  const FarmaciasPage({super.key});

  final List<Map<String, String>> farmacias = const [
    {
      "nombre": "Farmacia Vida Saludable",
      "direccion": "Av. Reforma 123, Ciudad",
      "telefono": "55-1234-5678",
    },
    {
      "nombre": "Farmacia Bienestar",
      "direccion": "Calle del Sol 45, Ciudad",
      "telefono": "55-9876-5432",
    },
    {
      "nombre": "Farmacia GlucosaCare",
      "direccion": "Av. Central 78, Ciudad",
      "telefono": "55-1122-3344",
    },
    {
      "nombre": "Farmacia Salud Total",
      "direccion": "Calle Luna 12, Ciudad",
      "telefono": "55-5566-7788",
    },
    {
      "nombre": "Farmacia Farmavida",
      "direccion": "Av. Salud 200, Ciudad",
      "telefono": "55-9988-7766",
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Farmacias Cercanas",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.redAccent,
        centerTitle: true,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFFF0F0), Color(0xFFE0F7FA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: farmacias.length,
          itemBuilder: (context, index) {
            final farmacia = farmacias[index];
            return Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              margin: const EdgeInsets.symmetric(vertical: 12),
              elevation: 6,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF6F61), Color(0xFF42A5F5)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.local_pharmacy,
                              color: Colors.white, size: 50),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              farmacia["nombre"]!,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(Icons.location_on,
                              color: Colors.white70, size: 28),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              farmacia["direccion"]!,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 16),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.phone, color: Colors.white70, size: 28),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              farmacia["telefono"]!,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 16),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.redAccent,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12, horizontal: 20),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.directions),
                            label: const Text(
                              "Cómo llegar",
                              style: TextStyle(fontSize: 16),
                            ),
                            onPressed: () {
                              // Acción para abrir mapa
                            },
                          ),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.redAccent,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12, horizontal: 20),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.call),
                            label: const Text(
                              "Llamar",
                              style: TextStyle(fontSize: 16),
                            ),
                            onPressed: () {
                              // Acción para llamar
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
