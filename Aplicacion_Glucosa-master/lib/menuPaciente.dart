import 'package:esos4/FarmaciasPage.dart';
import 'package:esos4/solicitar_cita.dart';
import 'package:esos4/RecomendacionAlimentaria.dart';
import 'package:esos4/RecetarioPage.dart';
import 'package:esos4/DietaPage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:hive_flutter/hive_flutter.dart'; // Mantenemos el import de Hive
// ⬅️ NUEVOS IMPORTS para Supabase
import 'package:supabase_flutter/supabase_flutter.dart'; 
import 'global_service.dart';

// Obtener la instancia del cliente Supabase
final supabase = Supabase.instance.client;

class MenuPaciente extends StatefulWidget {
  const MenuPaciente({super.key});

  @override
  State<MenuPaciente> createState() => _MenuPacienteState();
}

class _MenuPacienteState extends State<MenuPaciente> {
  int _selectedIndex = 1;
  List<Map<String, dynamic>> mediciones = [];
  // ⬅️ Obtener el ID del paciente del servicio global
  final int? _currentPatientId = GlobalService().currentPatientId; 

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _cargarMediciones();
  }

  // 🔄 CARGA LAS MEDICIONES DESDE SUPABASE PARA LA GRÁFICA
  Future<void> _cargarMediciones() async {
    if (_currentPatientId == null) {
      // No hacer nada si no hay ID de paciente logueado
      return;
    }

    try {
      // 1. Consultar Supabase: Solicitamos glucosa, peso y fecha
      final data = await supabase
          .from('mediciones')
          .select('glucosa, peso, fecha_registro')
          .eq('id_paciente', _currentPatientId) // Filtramos por paciente
          .order('fecha_registro', ascending: true); // Orden ascendente es vital para que la gráfica se dibuje en orden cronológico (izquierda a derecha)

      if (mounted) {
        setState(() {
          // 2. Mapear la respuesta de Supabase a la estructura que espera la gráfica
          mediciones = data.map((item) {
            final double glucosaValue = item["glucosa"] is num ? item["glucosa"].toDouble() : 0.0; 
            final double? pesoValue = item["peso"] is num ? item["peso"].toDouble() : null;

            return {
              "glucosa": glucosaValue,
              "peso": pesoValue,
              // Convertimos la cadena de texto de la base de datos a DateTime
              "fecha": DateTime.tryParse(item["fecha_registro"] ?? '') ?? DateTime.now(), 
            };
          }).toList();
        });
      }
    } on PostgrestException catch (e) {
      print("Supabase Error loading graph data: ${e.message}");
      if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Error al cargar datos del gráfico: ${e.message}")),
           );
      }
    } catch (e) {
        print("General Error loading graph data: $e");
    }
  }

  void _onItemTapped(int index) async {
    if (index == 0) {
      // Salir de la app
      bool? salir = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Salir de la aplicación"),
          content: const Text("¿Seguro que quieres salir de la aplicación?"),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Cancelar")),
            TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("Salir")),
          ],
        ),
      );
      if (salir ?? false) {
        SystemNavigator.pop();
      }
    } else if (index == 1) {
      // Perfil
      setState(() {
        _selectedIndex = index;
      });
      Navigator.pushNamed(context, '/perfil'); // Abre perfil
    } else if (index == 2) {
      // Citas
      setState(() {
        _selectedIndex = index;
      });
      Navigator.pushNamed(context, '/citas'); // Abre citas
    }
  }

  String _formatearFecha(DateTime fecha) {
    int hour = fecha.hour;
    String ampm = hour >= 12 ? "PM" : "AM";
    hour = hour % 12 == 0 ? 12 : hour % 12;
    String minuto = fecha.minute.toString().padLeft(2, '0');
    return "${fecha.day.toString().padLeft(2, '0')}/"
        "${fecha.month.toString().padLeft(2, '0')}/"
        "${fecha.year} – $hour:$minuto $ampm";
  }

  @override
  Widget build(BuildContext context) {
    final bottomNavHeight = 110.0;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF0F2A6B),
              Color(0xFFB3E5FC),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomNavHeight),
              child: Column(
                children: [
                  const SizedBox(height: 10),

                  // Gráfica de glucosa
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      elevation: 6,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        height: 190,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: mediciones.isEmpty
                                  ? Center(
                                      child: Text(
                                        "Sin mediciones",
                                        style: TextStyle(
                                          color: Colors.grey[500],
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    )
                                  : LineChart(
                                      LineChartData(
                                        // Asegurarse de que mediciones no esté vacío antes de llamar a reduce
                                        minY: mediciones.isEmpty ? 0 : mediciones
                                                .map((m) => m["glucosa"].toDouble())
                                                .reduce((a, b) => a < b ? a : b) - 20,
                                        maxY: mediciones.isEmpty ? 200 : mediciones
                                                .map((m) => m["glucosa"].toDouble())
                                                .reduce((a, b) => a > b ? a : b) + 20,
                                        lineBarsData: [
                                          LineChartBarData(
                                            spots: mediciones
                                                .asMap()
                                                .entries
                                                .map((e) => FlSpot(
                                                      e.key.toDouble(),
                                                      e.value["glucosa"].toDouble(),
                                                    ))
                                                .toList(),
                                            isCurved: true,
                                            barWidth: 3,
                                            dotData: FlDotData(
                                              show: true,
                                              getDotPainter: (spot, percent, barData, index) {
                                                double value = spot.y;
                                                Color dotColor;
                                                if (value <= 140) {
                                                  dotColor = Colors.green;
                                                } else if (value <= 180) {
                                                  dotColor = Colors.yellow;
                                                } else {
                                                  dotColor = Colors.red;
                                                }
                                                return FlDotCirclePainter(
                                                  radius: 4,
                                                  color: dotColor,
                                                  strokeWidth: 1,
                                                  strokeColor: Colors.black26,
                                                );
                                              },
                                            ),
                                            color: Colors.blueAccent,
                                          ),
                                        ],
                                        titlesData: FlTitlesData(
                                          leftTitles: AxisTitles(
                                              sideTitles: SideTitles(showTitles: false)),
                                          bottomTitles: AxisTitles(
                                              sideTitles: SideTitles(showTitles: false)),
                                          rightTitles: AxisTitles(
                                              sideTitles: SideTitles(showTitles: false)),
                                          topTitles: AxisTitles(
                                              sideTitles: SideTitles(showTitles: false)),
                                        ),
                                        gridData: FlGridData(
                                          show: true,
                                          drawHorizontalLine: true,
                                          drawVerticalLine: false,
                                          getDrawingHorizontalLine: (value) => FlLine(
                                            color: Colors.grey[300],
                                            strokeWidth: 0.8,
                                          ),
                                        ),
                                        borderData: FlBorderData(show: false),
                                        lineTouchData: LineTouchData(
                                          touchTooltipData: LineTouchTooltipData(
                                            getTooltipItems: (touchedSpots) {
                                              return touchedSpots.map((spot) {
                                                var m = mediciones[spot.x.toInt()];
                                                DateTime fecha = m['fecha'] is DateTime
                                                    ? m['fecha'] as DateTime
                                                    : DateTime.parse(m['fecha'].toString());
                                                return LineTooltipItem(
                                                  'Glucosa: ${m["glucosa"]}\nPeso: ${m["peso"] ?? "—"} kg\nFecha: ${_formatearFecha(fecha)}',
                                                  const TextStyle(color: Colors.white),
                                                );
                                              }).toList();
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                            const SizedBox(height: 8),
                            // Niveles de riesgo
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _nivelRiesgo(Colors.green, "Sano"),
                                _nivelRiesgo(Colors.yellow, "Cuidado"),
                                _nivelRiesgo(Colors.red, "Peligro"),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  // Menús
                  _menuGrid(),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _customBottomNav(),
    );
  }

  Widget _menuGrid() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _menuCard(
              icon: Icons.water_drop,
              title: "Registrar Glucosa",
              color: const Color.fromARGB(255, 255, 82, 82),
              onTap: () => Navigator.pushNamed(context, '/glucosa'),
            ),
            _menuCard(
              icon: Icons.mail,
              title: "Solicitud",
              color: Colors.blueAccent,
              onTap: () {
                Navigator.push(
                context,
                 MaterialPageRoute(builder: (context) => const SolicitarCitaPage()));
              },
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _menuCard(
              icon: Icons.local_pharmacy,
              title: "Farmacias",
              color: const Color.fromRGBO(17, 88, 121, 0.722),
              onTap: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const FarmaciasPage()));
              },
            ),
            _menuCard(
              icon: Icons.assignment_sharp,
              title: "Recetario",
              color: const Color.fromARGB(255, 166, 99, 190),
              onTap: () {
              Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const RecetarioPage ()));
              },
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _menuCard(
              icon: Icons.dining_outlined,
              title: "Dieta",
              color: const Color.fromARGB(255, 18, 163, 62),
              onTap: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const DietaPage()));},
            ),
            _menuCard(
              icon: Icons.restaurant_menu,
              title: "Recomendación Alimenticia",
              color: Colors.orangeAccent,
              onTap: () {Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const RecomendacionAlimentariaPage ()));},
            ),
          ],
        ),
      ],
    );
  }

  Widget _customBottomNav() {
    return Container(
      height: 110,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(35),
          topRight: Radius.circular(35),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 3,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(Icons.logout, "Salr", 0),
          _navItem(Icons.person, "Perfil", 1),
          _navItem(Icons.event_note_rounded, "Citas", 2),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => _onItemTapped(index),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 38, color: isSelected ? Colors.blueAccent : Colors.grey),
          const SizedBox(height: 5),
          Text(
            label,
            style: TextStyle(
              color: Colors.black,
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuCard({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      elevation: 8,
      color: color.withOpacity(0.9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          width: 135,
          height: 135,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 46, color: Colors.white),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _nivelRiesgo(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}