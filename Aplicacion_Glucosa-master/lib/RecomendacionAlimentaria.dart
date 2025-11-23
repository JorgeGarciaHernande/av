import 'package:flutter/material.dart';

class RecomendacionAlimentariaPage extends StatefulWidget {
  const RecomendacionAlimentariaPage({super.key});

  @override
  State<RecomendacionAlimentariaPage> createState() => _RecomendacionAlimentariaPageState();
}

class _RecomendacionAlimentariaPageState extends State<RecomendacionAlimentariaPage> {
  // Lista de recomendaciones
  final List<Map<String, dynamic>> recomendaciones = [
    {
      'title': 'Frutas y Verduras',
      'icon': Icons.local_florist,
      'description': 'Incluye frutas frescas y vegetales variados en cada comida. Prefiere las de bajo índice glucémico como manzana, pera, zanahoria y espinaca.'
    },
    {
      'title': 'Cereales Integrales',
      'icon': Icons.grain,
      'description': 'Opta por avena, arroz integral, pan integral y quinoa para mantener energía estable durante el día.'
    },
    {
      'title': 'Hidratación',
      'icon': Icons.water,
      'description': 'Bebe suficiente agua durante el día, evita refrescos y bebidas azucaradas.'
    },
    {
      'title': 'Proteínas Magras',
      'icon': Icons.restaurant,
      'description': 'Incorpora pollo, pescado, huevo o legumbres en tus comidas principales para mantener músculos saludables.'
    },
    {
      'title': 'Evita Azúcares Refinados',
      'icon': Icons.no_food,
      'description': 'Reduce consumo de pasteles, dulces y alimentos ultraprocesados para evitar picos de glucosa.'
    },
  ];

  int selectedIndex = 0; // Índice de la recomendación seleccionada

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recomendaciones Alimentarias'),
        backgroundColor: Colors.orangeAccent,
      ),
      body: Column(
        children: [
          const SizedBox(height: 16),
          // Lista horizontal de viñetas
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: recomendaciones.length,
              itemBuilder: (context, index) {
                bool isSelected = index == selectedIndex;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedIndex = index;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color.fromARGB(255, 236, 191, 122) : Colors.green[100],
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: isSelected
                          ? [BoxShadow(color: const Color.fromARGB(255, 236, 182, 120).withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 4))]
                          : [],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(recomendaciones[index]['icon'], size: 36, color: const Color.fromARGB(255, 199, 150, 76)),
                        const SizedBox(height: 8),
                        Text(
                          recomendaciones[index]['title'],
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: const Color.fromARGB(255, 139, 85, 4),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          // Tarjeta de información de la recomendación seleccionada
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 5,
                color: Colors.green[50],
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(recomendaciones[selectedIndex]['icon'], size: 50, color: const Color.fromARGB(255, 199, 150, 76)),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              recomendaciones[selectedIndex]['title'],
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: const Color.fromARGB(255, 0, 0, 0),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        recomendaciones[selectedIndex]['description'],
                        style: const TextStyle(fontSize: 18, color: Colors.black87, height: 1.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
