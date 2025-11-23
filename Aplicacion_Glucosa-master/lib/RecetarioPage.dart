// lib/RecetarioPage.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; 
import 'global_service.dart'; 
import 'package:intl/intl.dart'; // Necesario para el formato de fecha

// Obtener la instancia del cliente Supabase
final supabase = Supabase.instance.client;

// Obtener el ID del paciente al inicio. Asumimos que está disponible.
final int? _currentPatientId = GlobalService().currentPatientId;

// Modelo simple para manejar la estructura de la receta agrupada
class Receta {
  final int idReceta;
  final String medico; // Doctor que la emitió
  final DateTime fecha; // Fecha de emisión del primer medicamento
  final String? pdfUrl; 
  final String? indicacionesGenerales; 
  final List<Medicamento> medicamentos;

  Receta({
    required this.idReceta,
    required this.medico,
    required this.fecha,
    required this.medicamentos,
    this.pdfUrl,
    this.indicacionesGenerales,
  });
}

// Modelo para cada línea de medicamento
class Medicamento {
  final String nombre;
  final String dosis; 
  final String duracion; 
  final String frecuencia; 
  final String? notas; 

  Medicamento({
    required this.nombre,
    required this.dosis,
    required this.frecuencia,
    required this.duracion,
    this.notas,
  });
}


class RecetarioPage extends StatefulWidget {
  const RecetarioPage({super.key});

  @override
  State<RecetarioPage> createState() => _RecetarioPageState();
}

class _RecetarioPageState extends State<RecetarioPage> {
  late Future<List<Receta>> _future;
  final Set<int> _expanded = {}; // índices expandidos

  @override
  void initState() {
    super.initState();
    _future = _fetchRecetas(); 
  }

  // 🎯 FUNCIÓN: Cargar y Agrupar Recetas desde Supabase
  Future<List<Receta>> _fetchRecetas() async {
    if (_currentPatientId == null) {
      // Retornar una lista vacía si no hay ID de paciente logueado
      return []; 
    }

    try {
      // 1. Consulta con JOIN implícito para obtener el nombre completo del doctor.
      // Notación: 'id_doctor(nombre_completo)' usa la relación FK.
      final List<dynamic> rawData = await supabase
          .from('receta_medica')
          .select('id_receta, nombre_medicamento, ordenes_toma, tiempo_tratamiento, created_at, id_doctor, doctor!inner(nombre_completo)')
          .eq('id_paciente', _currentPatientId!) // ⬅️ CORRECCIÓN: Usar ! para indicar que _currentPatientId no es nulo aquí
          .order('id_receta', ascending: false);
      
      if (rawData.isEmpty) return [];

      // 2. Agrupamos las líneas por id_receta
      final Map<int, List<Map<String, dynamic>>> groupedData = {};

      for (var item in rawData) {
        final int idReceta = item['id_receta'] as int;
        if (!groupedData.containsKey(idReceta)) {
          groupedData[idReceta] = [];
        }
        groupedData[idReceta]!.add(item as Map<String, dynamic>);
      }

      // 3. Mapeamos los grupos a la lista de objetos Receta
      return groupedData.entries.map((entry) {
        final int idReceta = entry.key;
        final List<Map<String, dynamic>> lines = entry.value;
        final firstLine = lines.first;
        
        // El nombre del doctor viene del JOIN implícito, es un Map anidado
        final String doctorName = firstLine['doctor']['nombre_completo'] ?? 'Doctor Desconocido';

        final List<Medicamento> medicamentos = lines.map((line) => Medicamento(
          nombre: line['nombre_medicamento'] ?? 'N/A',
          dosis: line['ordenes_toma'] ?? '1 tableta', 
          frecuencia: "Consultar etiqueta", // Simulación
          duracion: line['tiempo_tratamiento'] ?? '30 días',
          notas: null, 
        )).toList();

        return Receta(
          idReceta: idReceta,
          medico: doctorName,
          fecha: DateTime.tryParse(firstLine['created_at']) ?? DateTime.now(),
          medicamentos: medicamentos,
          indicacionesGenerales: null, 
        );
      }).toList();

    } on PostgrestException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error Supabase: ${e.message}. Revisa tus RLS para SELECT en recetas y doctor.")),
        );
      }
      return [];
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error inesperado al cargar recetas: ${e.toString()}")),
        );
      }
      return [];
    }
  }
  
  // -----------------------------------------------------------

  String _fmtFecha(DateTime f) =>
      "${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF7C4DFF),
        centerTitle: true,
        title: const Text(
          "Recetario",
          style: TextStyle(
            color: Colors.white, 
            fontWeight: FontWeight.bold, 
            fontSize: 20, 
          ),
        ),
      ),
      body: FutureBuilder<List<Receta>>(
        future: _future,
        builder: (context, snap) {
          if (_currentPatientId == null) {
              return const _ErrorState(
                errorMessage: "Inicie sesión para ver sus recetas.",
                buttonLabel: "Volver a Inicio",
                routeName: '/', 
              );
          }
          if (snap.connectionState == ConnectionState.waiting) {
            return const _LoadingList();
          }
          if (snap.hasError) {
            // Mostrar error detallado de la captura
            return _ErrorState(
              errorMessage: "Error de carga. Intente sincronizar. Error: ${snap.error}",
              onRetry: () {
                setState(() => _future = _fetchRecetas());
              },
            );
          }
          final data = snap.data ?? [];
          if (data.isEmpty) return const _EmptyState(); // ⬅️ CORRECCIÓN: _EmptyState ahora es visible

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: data.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final r = data[i];
              final isOpen = _expanded.contains(i);
              return _RecetaCard(
                receta: r,
                fechaTexto: _fmtFecha(r.fecha),
                expanded: isOpen,
                onToggle: () {
                  setState(() {
                    if (isOpen) {
                      _expanded.remove(i);
                    } else {
                      _expanded.add(i);
                    }
                  });
                },
                onPdfTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Funcionalidad de PDF no implementada"),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF7C4DFF),
        icon: const Icon(Icons.sync),
        label: const Text(
          "Sincronizar",
          style: TextStyle(
            color: Colors.white, 
            fontWeight: FontWeight.bold, 
          ),
        ),
        onPressed: () {
          setState(() => _future = _fetchRecetas());
        },
      ),
    );
  }
}

/* ==================== UI Widgets ==================== */

class _RecetaCard extends StatelessWidget {
  final Receta receta;
  final String fechaTexto;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onPdfTap;

  const _RecetaCard({
    required this.receta,
    required this.fechaTexto,
    required this.expanded,
    required this.onToggle,
    required this.onPdfTap,
  });

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme;
    final meds = receta.medicamentos;
    final medsCount = meds.length;

    // Resumen colapsado (centro):
    String titleCenter;
    String subtitleCenter = "";
    if (medsCount == 1) {
      titleCenter = meds.first.nombre;
      subtitleCenter =
          "${meds.first.dosis} • ${meds.first.frecuencia} • ${meds.first.duracion}";
    } else {
      titleCenter = "$medsCount medicamentos";
      final nombres = meds.take(2).map((m) => m.nombre).join(", ");
      final restantes = medsCount - 2;
      subtitleCenter = restantes > 0 ? "$nombres +$restantes más" : nombres;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: const Color(0xFFF7F3FF),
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
                // Fecha (arriba)
                Row(
                  children: [
                    const Icon(Icons.event, size: 18, color: Colors.grey),
                    const SizedBox(width: 6),
                    Text(
                      fechaTexto,
                      style: base.labelMedium?.copyWith(
                        color: Colors.grey[700],
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.picture_as_pdf),
                      onPressed: onPdfTap,
                      tooltip: "Ver PDF",
                    ),
                  ],
                ),
                const SizedBox(height: 4),

                // Medicamentos (centro)
                Text(
                  titleCenter,
                  style: base.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: Colors.black87,
                  ),
                ),
                if (subtitleCenter.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitleCenter,
                    style: base.bodyMedium?.copyWith(color: Colors.black54),
                  ),
                ],

                // Doctor (abajo a la derecha)
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Spacer(),
                    Text(
                      receta.medico,
                      style: base.bodySmall?.copyWith(
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),

                // Contenido expandido (lista completa de medicamentos + indicaciones)
                AnimatedCrossFade(
                  firstChild: const SizedBox.shrink(),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Divider(height: 18),

                        // Lista de medicamentos en columnas clave:valor
                        ...meds.map((m) => _MedBlock(m: m)).toList(),

                        if (receta.indicacionesGenerales != null &&
                            receta.indicacionesGenerales!
                                .trim()
                                .isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            "Indicaciones",
                            style: base.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            receta.indicacionesGenerales!,
                            style: base.bodyMedium,
                          ),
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
}

class _MedBlock extends StatelessWidget {
  final Medicamento m;
  const _MedBlock({required this.m});

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme;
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
            // Nombre
            Text(
              m.nombre,
              style: base.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            _kv("Dosis/Uso", m.dosis), 
            _kv("Frecuencia", m.frecuencia),
            _kv("Duración", m.duracion),
            if (m.notas != null && m.notas!.trim().isNotEmpty)
              _kv("Notas", m.notas!),
          ],
        ),
      ),
    );
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              k,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
          ),
          Expanded(child: Text(v)),
        ],
      ),
    );
  }
}

// ==================== WIDGETS DE ESTADO (Fuera del scope de la clase principal) ====================

class _LoadingList extends StatelessWidget {
  const _LoadingList();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 3,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => _skeleton(),
    );
  }

  Widget _skeleton() {
    return Container(
      height: 92,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.receipt_long, size: 80, color: Colors.grey),
            SizedBox(height: 12),
            Text(
              "Sin recetas por ahora",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 6),
            Text(
              "Cuando tu médico emita una receta,\naparecerá aquí automáticamente.",
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback? onRetry;
  final String errorMessage;
  final String? buttonLabel;
  final String? routeName;
  
  const _ErrorState({
    this.onRetry, 
    this.errorMessage = "No se pudieron cargar los datos.",
    this.buttonLabel = "Reintentar",
    this.routeName,
  });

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
            Text(
              errorMessage,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            if (onRetry != null || routeName != null)
              ElevatedButton.icon(
                onPressed: () {
                  if (routeName != null) {
                    Navigator.pushReplacementNamed(context, routeName!);
                  } else {
                    onRetry?.call();
                  }
                },
                icon: Icon(routeName != null ? Icons.home : Icons.refresh),
                label: Text(buttonLabel!),
              ),
          ],
        ),
      ),
    );
  }
}