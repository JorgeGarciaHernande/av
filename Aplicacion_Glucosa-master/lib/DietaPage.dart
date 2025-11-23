import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // ⬅️ Importar Supabase
import 'global_service.dart'; // ⬅️ Servicio para obtener el ID del paciente

// Obtener la instancia del cliente Supabase
final supabase = Supabase.instance.client;
final int? _currentPatientId = GlobalService().currentPatientId;

class DietaPage extends StatefulWidget {
  const DietaPage({super.key});

  @override
  State<DietaPage> createState() => _DietaPageState();
}

class _DietaPageState extends State<DietaPage> with SingleTickerProviderStateMixin {
  late Future<List<Dieta>> _future;
  final Set<int> _expanded = {};
  late AnimationController _logoController;

  @override
  void initState() {
    super.initState();
    _future = _fetchDietas(); // Usar la función de Supabase

    // Animación del logo
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _logoController.dispose();
    super.dispose();
  }

  // 🎯 FUNCIÓN: Cargar Dietas desde Supabase
  Future<List<Dieta>> _fetchDietas() async {
    if (_currentPatientId == null) {
      return []; 
    }

    try {
      // 1. Consulta: Seleccionamos los campos de dieta y el nombre del doctor por JOIN
      final List<dynamic> rawData = await supabase
          .from('dietas')
          .select('*, doctor!inner(nombre_completo)')
          .eq('id_paciente', _currentPatientId!)
          .order('fecha_asignacion', ascending: false);
      
      if (rawData.isEmpty) return [];

      // 2. Mapeamos la data de Supabase a los objetos Dieta
      return rawData.map((item) {
        final String especialista = item['doctor']['nombre_completo'] ?? 'Doctor/Nutriólogo Desconocido';
        final DateTime fechaAsignacion = DateTime.tryParse(item['fecha_asignacion']) ?? DateTime.now();

        final List<Comida> comidas = [];

        // Mapeo de Desayuno
        if (item['desayuno'] != null && item['desayuno'].isNotEmpty) {
            comidas.add(Comida(tipo: "Desayuno", items: (item['desayuno'] as String).split('\n').where((s) => s.trim().isNotEmpty).toList()));
        }
        // Colación (Simulación)
        comidas.add(Comida(tipo: "Colación", items: ["Fruta de estación o nueces (Simulado)"])); 

        // Mapeo de Comida
        if (item['comida'] != null && item['comida'].isNotEmpty) {
            comidas.add(Comida(tipo: "Comida", items: (item['comida'] as String).split('\n').where((s) => s.trim().isNotEmpty).toList()));
        }

        // Mapeo de Cena
        if (item['cena'] != null && item['cena'].isNotEmpty) {
            comidas.add(Comida(tipo: "Cena", items: (item['cena'] as String).split('\n').where((s) => s.trim().isNotEmpty).toList()));
        }

        // Simulación de valores dinámicos que no existen en tu esquema
        final int caloriasSimuladas = (2000 - fechaAsignacion.day * 10).clamp(1500, 2000);
        final Macros macrosSimulados = Macros(proteinas: 100, carbohidratos: 200, grasas: 50);


        return Dieta(
          fecha: fechaAsignacion,
          especialista: especialista,
          calorias: caloriasSimuladas, 
          macros: macrosSimulados, 
          comidas: comidas,
          notasGenerales: "Plan asignado por ${especialista}. Sigue las porciones indicadas.",
        );
      }).toList();

    } on PostgrestException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error Supabase: ${e.message}. Revisa tus RLS y el JOIN con doctor.")),
        );
      }
      return Future.error(e.message); // Enviar error al FutureBuilder
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error inesperado al cargar dietas: ${e.toString()}")),
        );
      }
      return Future.error("Error de conexión/datos: ${e.toString()}"); // Enviar error al FutureBuilder
    }
  }

  String _fmtFecha(DateTime f) =>
      "${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F8F3),
      body: Stack(
        children: [
          // Encabezado curvo con logo animado (ola más pequeña y verde)
          ClipPath(
            clipper: _HeaderCurvedClipper(),
            child: Container(
              height: 120, // altura más pequeña
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [const Color.fromARGB(255, 18, 163, 62), const Color.fromARGB(255, 18, 163, 62)], // verde agradable
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Center(
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.9, end: 1.1).animate(
                    CurvedAnimation(parent: _logoController, curve: Curves.easeInOut),
                  ),
                  child: const Icon(Icons.local_dining, size: 64, color: Color.fromARGB(255, 241, 241, 241)),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Botón de regresar
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ),
                // Lista de dietas (viñetas justo debajo de la ola)
                Expanded(
                  child: FutureBuilder<List<Dieta>>(
                    future: _future,
                    builder: (context, snap) {
                      if (_currentPatientId == null) {
                            return const _FixedErrorState(
                              errorMessage: "Inicie sesión para ver su plan de dieta.",
                              buttonLabel: "Volver a Inicio",
                              routeName: '/', 
                            );
                      }
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const _LoadingList();
                      }
                      if (snap.hasError) {
                        // ⬅️ CORRECCIÓN: Usando el constructor original de _ErrorState
                        return _ErrorState(
                          onRetry: () => setState(() => _future = _fetchDietas()),
                        );
                      }
                      final data = snap.data ?? [];
                      if (data.isEmpty) return const _EmptyState();

                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 80, 16, 80),
                        itemCount: data.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, i) {
                          final d = data[i];
                          final isOpen = _expanded.contains(i);
                          final resumen = _resumenComidas(d.comidas);
                          return _DietaCard(
                            fechaTexto: _fmtFecha(d.fecha),
                            especialista: d.especialista,
                            calorias: d.calorias,
                            macros: d.macros,
                            comidas: d.comidas,
                            notasGenerales: d.notasGenerales,
                            expanded: isOpen,
                            onToggle: () {
                              setState(() {
                                if (isOpen) _expanded.remove(i);
                                else _expanded.add(i);
                              });
                            },
                            resumen: resumen,
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF66BB6A),
        icon: const Icon(Icons.sync, color: Colors.white),
        label: const Text(
          "Sincronizar",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        onPressed: () {
          setState(() => _future = _fetchDietas());
        },
      ),
    );
  }

  String _resumenComidas(List<Comida> comidas) {
    final nombres = comidas.map((c) => c.tipo).toList();
    if (nombres.isEmpty) return "";
    if (nombres.length <= 3) return nombres.join(" • ");
    return "${nombres.take(3).join(" • ")} +${nombres.length - 3} más";
  }
}

/* ==================== Clip Curvo ==================== */
class _HeaderCurvedClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 50);
    path.quadraticBezierTo(size.width / 2, size.height + 50, size.width, size.height - 50);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/* ==================== Tarjeta de Dieta ==================== */

class _DietaCard extends StatelessWidget {
  final String fechaTexto;
  final String especialista;
  final int calorias;
  final Macros macros;
  final List<Comida> comidas;
  final String? notasGenerales;
  final bool expanded;
  final VoidCallback onToggle;
  final String resumen;

  const _DietaCard({
    required this.fechaTexto,
    required this.especialista,
    required this.calorias,
    required this.macros,
    required this.comidas,
    required this.expanded,
    required this.onToggle,
    required this.resumen,
    this.notasGenerales,
  });

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 226, 225, 226),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.event, size: 18, color: Colors.green),
                    const SizedBox(width: 6),
                    Text(
                      fechaTexto,
                      style: base.labelMedium?.copyWith(
                        color: Colors.grey[700],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  "Plan de dieta",
                  style: base.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: Colors.black87,
                  ),
                ),
                if (resumen.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    resumen,
                    style: base.bodyMedium?.copyWith(color: Colors.black54),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Spacer(),
                    Text(
                      especialista,
                      style: base.bodySmall?.copyWith(
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                AnimatedCrossFade(
                  firstChild: const SizedBox.shrink(),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Divider(height: 18),
                        Row(
                          children: [
                            _chipInfo(Icons.local_fire_department, "$calorias kcal", Colors.orange),
                            const SizedBox(width: 8),
                            _chipInfo(
                              Icons.fitness_center,
                              "P ${macros.proteinas}g • C ${macros.carbohidratos}g • G ${macros.grasas}g",
                              Colors.green,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ...comidas.map((c) => _ComidaBlock(c: c)).toList(),
                        if (notasGenerales != null && notasGenerales!.trim().isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            "Notas",
                            style: base.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(notasGenerales!, style: base.bodyMedium),
                        ],
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: onToggle,
                            icon: const Icon(Icons.expand_less),
                            label: const Text("Minimizar"),
                          ),
                        ),
                      ],
                    ),
                  ),
                  crossFadeState: expanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 160),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chipInfo(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.black12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(color: Colors.black87)),
        ],
      ),
    );
  }
}

/* ==================== Bloque de Comidas ==================== */

class _ComidaBlock extends StatelessWidget {
  final Comida c;
  const _ComidaBlock({required this.c});

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme;
    const bulletColor = Color(0xFF81C784); // verde claro alegre
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              c.tipo,
              style: base.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            ...c.items.map(
              (it) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("•  ", style: TextStyle(color: bulletColor, fontWeight: FontWeight.bold)),
                  Expanded(child: Text(it)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* ==================== Estados Vacío / Error / Carga (Definición Corregida) ==================== */

class _LoadingList extends StatelessWidget {
  const _LoadingList();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 3,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => Container(
        height: 92,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}

// 🎯 CORRECCIÓN: Nuevo widget para manejar el estado de login nulo
class _FixedErrorState extends StatelessWidget {
  final String errorMessage;
  final String buttonLabel;
  final String routeName;
  
  const _FixedErrorState({
    required this.errorMessage,
    required this.buttonLabel,
    required this.routeName,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 80, color: Colors.red),
            const SizedBox(height: 12),
            Text(
              errorMessage,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pushReplacementNamed(context, routeName);
              },
              icon: const Icon(Icons.home),
              label: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }
}

// 🎯 CORRECCIÓN: Modificación de _ErrorState para ser compatible con la llamada de FutureBuilder
class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off, size: 80, color: Colors.grey),
            const SizedBox(height: 12),
            const Text(
              "No se pudo sincronizar",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              "Revisa tu conexión o intenta de nuevo.",
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text("Reintentar"),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.restaurant_menu, size: 80, color: Colors.grey),
            SizedBox(height: 12),
            Text(
              "Aún no hay planes de dieta",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 6),
            Text(
              "Cuando se asigne un plan, aparecerá aquí.",
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/* ==================== Modelos ==================== */

class Dieta {
  final DateTime fecha;
  final String especialista;
  final int calorias;
  final Macros macros;
  final List<Comida> comidas;
  final String? notasGenerales;

  Dieta({
    required this.fecha,
    required this.especialista,
    required this.calorias,
    required this.macros,
    required this.comidas,
    this.notasGenerales,
  });
}

class Macros {
  final int proteinas;
  final int carbohidratos;
  final int grasas;

  Macros({
    required this.proteinas,
    required this.carbohidratos,
    required this.grasas,
  });
}

class Comida {
  final String tipo;
  final List<String> items;

  Comida({required this.tipo, required this.items});
}