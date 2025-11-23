import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; 
import 'global_service.dart'; // ⬅️ Servicio para obtener el ID del paciente
import 'package:intl/intl.dart'; // Para el formato de fechas

// Obtenemos la instancia del cliente Supabase
final supabase = Supabase.instance.client;

// Definición de filtros
enum FilterType { semanal, mensual, anual, personalizado }

// Extensión para obtener el nombre legible del filtro
extension FilterTypeExtension on FilterType {
  String get name {
    switch (this) {
      case FilterType.semanal:
        return 'Últimos 7 Días';
      case FilterType.mensual:
        return 'Últimos 30 Días';
      case FilterType.anual:
        return 'Último Año';
      case FilterType.personalizado:
        return 'Rango Personalizado';
    }
  }
}

class GlucosaPage extends StatefulWidget {
  const GlucosaPage({super.key});

  @override
  State<GlucosaPage> createState() => _GlucosaPageState();
}

class _GlucosaPageState extends State<GlucosaPage> {
  // Obtenemos el ID del paciente del servicio global.
  final int? _currentPatientId = GlobalService().currentPatientId;
  List<Map<String, dynamic>> mediciones = [];
  bool _isLoading = true;

  // ESTADOS DE FILTRO
  FilterType _selectedFilter = FilterType.anual;
  DateTime? _customStartDate;
  DateTime? _customEndDate;

  @override
  void initState() {
    super.initState();
    _cargarMediciones();
  }

  // 🔄 Carga mediciones desde Supabase (filtrado por paciente Y FECHA)
  Future<void> _cargarMediciones() async {
    if (_currentPatientId == null) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      return;
    }
    
    setState(() => _isLoading = true);

    // 2. Lógica de cálculo de fechas de filtro
    DateTime now = DateTime.now();
    DateTime endDate = now; 
    DateTime startDate;

    switch (_selectedFilter) {
      case FilterType.semanal:
        startDate = now.subtract(const Duration(days: 7));
        break;
      case FilterType.mensual:
        startDate = now.subtract(const Duration(days: 30));
        break;
      case FilterType.anual:
        startDate = DateTime(now.year - 1, now.month, now.day);
        break;
      case FilterType.personalizado:
        if (_customStartDate != null && _customEndDate != null) {
          startDate = _customStartDate!;
          // El final es el final del día seleccionado
          endDate = DateTime(_customEndDate!.year, _customEndDate!.month, _customEndDate!.day, 23, 59, 59);
        } else {
          // Si es personalizado pero no hay fechas, mostramos el último año como fallback
          startDate = DateTime(now.year - 1, now.month, now.day); 
        }
        break;
    }
    // Aseguramos que la fecha de inicio es el comienzo del día
    startDate = DateTime(startDate.year, startDate.month, startDate.day);
    // Fin de cálculo de fechas

    try {
      final dataQuery = supabase
          .from('mediciones')
          .select('id_medicion, glucosa, peso, fecha_registro')
          .eq('id_paciente', _currentPatientId)
          // Aplicar filtros de fecha: >= fecha de inicio y <= fecha de fin
          .gte('fecha_registro', startDate.toIso8601String()) 
          .lte('fecha_registro', endDate.toIso8601String())   
          .order('fecha_registro', ascending: false);

      final data = await dataQuery;

      if (mounted) {
        setState(() {
          mediciones = data.map((item) {
            final pesoValue = item["peso"] is num ? item["peso"].toDouble() : null;
            
            return {
              "id_medicion": item["id_medicion"] as int,
              "glucosa": item["glucosa"] is num ? item["glucosa"].toDouble() : 0.0,
              "peso": pesoValue,
              "fecha": DateTime.tryParse(item["fecha_registro"] ?? '') ?? DateTime.now(),
            };
          }).toList();
        });
      }
    } on PostgrestException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error Supabase: ${e.message}")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error al cargar mediciones: ${e.toString()}")),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // 3. Lógica para el diálogo de filtro
  Future<void> _showFilterDialog() async {
    FilterType? newFilter = _selectedFilter;
    DateTime? tempStartDate = _customStartDate;
    DateTime? tempEndDate = _customEndDate;
    final DateTime now = DateTime.now();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setStateModal) {
            return Container(
              padding: const EdgeInsets.all(20),
              height: 480, // Altura fija para el modal
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Filtrar Historial", style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 20),
                  
                  Wrap(
                    spacing: 8.0,
                    children: FilterType.values.map((filter) {
                      return ChoiceChip(
                        label: Text(filter.name),
                        selected: newFilter == filter,
                        onSelected: (selected) {
                          if (selected) {
                            setStateModal(() => newFilter = filter);
                          }
                        },
                      );
                    }).toList(),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  if (newFilter == FilterType.personalizado)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Rango Personalizado:", style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 10),
                        
                        // Selector de Fecha de Inicio
                        GestureDetector(
                          onTap: () => _selectDate(context, true, setStateModal, now: now, initialDate: tempStartDate, endDate: tempEndDate),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
                            child: Row(
                              children: [
                                const Icon(Icons.date_range),
                                const SizedBox(width: 10),
                                Text(tempStartDate == null ? "Fecha de Inicio" : "Inicio: ${DateFormat('dd/MM/yyyy').format(tempStartDate)}"),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        
                        // Selector de Fecha de Fin
                        GestureDetector(
                          onTap: () => _selectDate(context, false, setStateModal, now: now, initialDate: tempEndDate, startDate: tempStartDate),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
                            child: Row(
                              children: [
                                const Icon(Icons.date_range),
                                const SizedBox(width: 10),
                                Text(tempEndDate == null ? "Fecha de Fin" : "Fin: ${DateFormat('dd/MM/yyyy').format(tempEndDate)}"),
                              ],
                            ),
                          ),
                        ),
                        if (tempStartDate != null && tempEndDate != null && tempStartDate.isAfter(tempEndDate))
                          const Padding(
                            padding: EdgeInsets.only(top: 8.0),
                            child: Text("La fecha de inicio no puede ser posterior a la de fin.", style: TextStyle(color: Colors.red)),
                          ),
                      ],
                    ),
                  
                  const SizedBox(height: 20),
                  
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          // Validar rango personalizado antes de aplicar
                          if (newFilter == FilterType.personalizado) {
                            if (tempStartDate == null || tempEndDate == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Selecciona ambas fechas para el filtro personalizado.")),
                              );
                              return;
                            }
                            if (tempStartDate!.isAfter(tempEndDate!)) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Rango de fechas inválido.")),
                              );
                              return;
                            }
                          }

                          // Aplicar filtros al estado principal
                          setState(() {
                            _selectedFilter = newFilter!;
                            _customStartDate = tempStartDate;
                            _customEndDate = tempEndDate;
                          });
                          _cargarMediciones();
                          Navigator.pop(context);
                        },
                        child: const Text('Aplicar Filtro'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
  
  // 4. Helper para seleccionar fecha
  Future<void> _selectDate(BuildContext context, bool isStart, StateSetter setStateModal, {required DateTime now, DateTime? initialDate, DateTime? startDate, DateTime? endDate}) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      // Usar la fecha opuesta como límite si está disponible
      initialDate: initialDate ?? (isStart ? (endDate ?? now).subtract(const Duration(days: 7)) : (startDate ?? now)),
      firstDate: DateTime(2000), // Límite inferior
      lastDate: now, // NO puede exceder la fecha presente
    );

    if (picked != null) {
      setStateModal(() {
        if (isStart) {
          _customStartDate = picked;
        } else {
          _customEndDate = picked;
        }
      });
    }
  }

  void _agregarMedicion() {
    _mostrarDialogoMedicion();
  }

  // 🔄 Guarda (INSERT) o edita (UPDATE) una medición en Supabase
  void _guardarMedicionEnSupabase({
    required double glucosa,
    required double? peso,
    required DateTime fecha,
    int? idMedicion, // Para identificar el registro a editar
  }) async {
    if (_currentPatientId == null) return;

    final Map<String, dynamic> dataToInsert = {
      "glucosa": glucosa,
      "peso": peso,
      "id_paciente": _currentPatientId,
      "fecha_registro": fecha.toIso8601String(),
    };
    
    // Solo para la actualización, solo enviamos los campos a cambiar
    final Map<String, dynamic> dataToUpdate = {
        "glucosa": glucosa,
        "peso": peso,
    };

    try {
      if (idMedicion == null) {
        // INSERTAR
        await supabase.from('mediciones').insert(dataToInsert);
      } else {
        // EDITAR
        await supabase.from('mediciones').update(dataToUpdate).eq('id_medicion', idMedicion);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Medición ${idMedicion == null ? 'guardada' : 'actualizada'} con éxito.")),
        );
      }

      // Recargar datos y cerrar diálogo
      await _cargarMediciones();
      if(mounted) Navigator.pop(context);

    } on PostgrestException catch (e) {
      // Manejar errores específicos de la base de datos (Ej. RLS, o faltan columnas)
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error de Supabase (RLS?): ${e.message}")),
        );
      }
    } catch (e) {
      // Otros errores
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error al guardar: ${e.toString()}")),
        );
      }
    }
  }

  void _mostrarDialogoMedicion({Map<String, dynamic>? registro, int? index}) {
    final int? idMedicionParaEditar = registro?["id_medicion"];
    
    final glucosaController = TextEditingController(
        text: registro != null ? registro["glucosa"].toString() : "");
    final pesoController = TextEditingController(
        text: registro != null && registro["peso"] != null
            ? registro["peso"].toString()
            : "");

    String? errorGlucosa;
    String? errorPeso;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
              title: Text(registro == null ? "Nueva Medición" : "Editar Medición",
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: glucosaController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Nivel de glucosa (mg/dL)",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      errorText: errorGlucosa,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: pesoController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Peso (kg, opcional)",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      errorText: errorPeso,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancelar"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    final glucosa = double.tryParse(glucosaController.text);
                    final peso = pesoController.text.isNotEmpty
                        ? double.tryParse(pesoController.text)
                        : null;
                    
                    final DateTime fechaRegistro = registro != null 
                        ? registro["fecha"] as DateTime // Usar fecha original para edición
                        : DateTime.now(); // Nueva fecha para nuevo registro

                    bool hayError = false;

                    if (glucosa == null || glucosa < 0) {
                      setStateDialog(() {
                        errorGlucosa = "No se aceptan valores negativos";
                      });
                      hayError = true;
                    } else {
                      setStateDialog(() {
                        errorGlucosa = null;
                      });
                    }

                    if (peso != null && peso < 0) {
                      setStateDialog(() {
                        errorPeso = "No se aceptan valores negativos";
                      });
                      hayError = true;
                    } else {
                      setStateDialog(() {
                        errorPeso = null;
                      });
                    }

                    if (!hayError) {
                      _guardarMedicionEnSupabase(
                        glucosa: glucosa!,
                        peso: peso,
                        fecha: fechaRegistro,
                        idMedicion: idMedicionParaEditar,
                      );
                    }
                  },
                  child: const Text("Guardar"),
                ),
              ],
            );
          },
        );
      },
    );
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

  Future<bool> _confirmarEdicion() async {
    bool primera = await showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text("Atención"),
            content: const Text("Estás a punto de modificar la información."),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text("Cancelar")),
              TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text("Continuar")),
            ],
          );
        });
    if (!primera) return false;

    bool segunda = await showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text("Confirmación"),
            content: const Text("Esta acción cambiará el registro. ¿Deseas continuar?"),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text("Cancelar")),
              TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text("Continuar")),
            ],
          );
        });

    return segunda;
  }

  @override
  Widget build(BuildContext context) {
    String fechaFormateada = mediciones.isNotEmpty
        ? _formatearFecha(mediciones.first["fecha"] as DateTime)
        : "Sin registro";
    
    // Si no hay paciente ID, o está cargando, mostramos un estado.
    if (_currentPatientId == null || _isLoading) {
       return Scaffold(
        appBar: AppBar(title: const Text("Glucosa")),
        body: Center(
          child: _isLoading
            ? const CircularProgressIndicator()
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 12),
                  const Text("ERROR: ID de paciente no cargado.", style: TextStyle(fontWeight: FontWeight.bold)),
                  const Text("Asegúrese de haber iniciado sesión correctamente."),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: const Text("Volver a cargar"),
                    onPressed: _cargarMediciones,
                  ),
                ],
              )
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          ClipPath(
            clipper: WaveClipper(),
            child: Container(
              height: 90,
              color: const Color.fromARGB(255, 255, 82, 82),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    top: 0,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 30),
                      onPressed: () {
                        Navigator.pushReplacementNamed(context, '/menuPaciente');
                      },
                    ),
                  ),
                  const Center(
                    child: Text(
                      "Glucosa",
                      style: TextStyle(
                          color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    top: 0,
                    // ⬅️ Botón de filtro en la posición del icono existente
                    child: IconButton( 
                        icon: const Icon(Icons.filter_list, color: Colors.white, size: 30),
                        onPressed: _showFilterDialog,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding:
                const EdgeInsets.only(top: 85, left: 16, right: 16, bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, // ⬅️ Alineación a la izquierda
              children: [
                // 5. INDICADOR DE FILTRO SELECCIONADO
                Padding(
                    padding: const EdgeInsets.only(top: 8.0, bottom: 8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Filtro: ${_selectedFilter.name}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                        if (_selectedFilter == FilterType.personalizado && _customStartDate != null && _customEndDate != null)
                           Text("${DateFormat('dd/MM/yy').format(_customStartDate!)} - ${DateFormat('dd/MM/yy').format(_customEndDate!)}", style: const TextStyle(fontSize: 14, color: Colors.grey)),
                      ],
                    ),
                ),
                
                Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 3,
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color.fromARGB(255, 207, 65, 65),
                          Color.fromARGB(255, 36, 164, 187)
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                          mediciones.isNotEmpty
                              ? "Última glucosa: ${mediciones.first["glucosa"].toStringAsFixed(1)} mg/dL"
                              : "Aún no hay mediciones",
                          style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          mediciones.isNotEmpty
                              ? "Peso: ${mediciones.first["peso"] != null ? (mediciones.first["peso"] as double).toStringAsFixed(1) + " kg" : "—"}"
                              : "",
                          style: const TextStyle(
                              fontSize: 14, color: Colors.white70),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "Fecha y hora: $fechaFormateada",
                          style: const TextStyle(
                              fontSize: 14, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: RefreshIndicator( // Añadir RefreshIndicator para forzar la recarga
                    onRefresh: _cargarMediciones,
                    child: mediciones.isEmpty
                        ? const Center(child: Text("Sin historial aún"))
                        : ListView.builder(
                            itemCount: mediciones.length,
                            itemBuilder: (context, index) {
                              final m = mediciones[index];
                              return Card(
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                margin:
                                    const EdgeInsets.symmetric(vertical: 6),
                                elevation: 2,
                                child: Container(
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Color.fromARGB(255, 49, 160, 204),
                                        Color.fromARGB(255, 255, 82, 82)
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.all(Radius.circular(12)),
                                  ),
                                  child: ListTile(
                                    contentPadding:
                                        const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                    title: Text(
                                        "Glucosa: ${m["glucosa"].toStringAsFixed(1)} mg/dL",
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white)),
                                    subtitle: Text(
                                      "Peso: ${m["peso"] != null ? (m["peso"] as double).toStringAsFixed(1) + " kg" : "—"}",
                                      style:
                                          const TextStyle(color: Colors.white70),
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.calendar_today,
                                              color: Colors.white),
                                          onPressed: () {
                                            showDialog(
                                              context: context,
                                              builder: (context) {
                                                return AlertDialog(
                                                  shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(15)),
                                                  title: const Text("Fecha y Hora"),
                                                  content: Text(
                                                      _formatearFecha(m["fecha"] as DateTime),
                                                      style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold)),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.pop(context),
                                                      child:
                                                          const Text("Cerrar"),
                                                    ),
                                                  ],
                                                );
                                              },
                                            );
                                          },
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.edit,
                                              color: Colors.white),
                                          onPressed: () async {
                                            bool continuar =
                                                await _confirmarEdicion();
                                            if (continuar) {
                                              _mostrarDialogoMedicion(
                                                  registro: m, index: index); 
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        height: 85,
        decoration: BoxDecoration(
          color: Colors.blueAccent,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(25),
            topRight: Radius.circular(25),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Center(
          child: IconButton(
            icon: const Icon(Icons.add_circle_outline, color: Colors.white, size: 60),
            onPressed: _agregarMedicion,
          ),
        ),
      ),
    );
  }
}

class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 5);
    path.quadraticBezierTo(
        size.width / 4, size.height - 15, size.width / 2, size.height - 5);
    path.quadraticBezierTo(
        3 * size.width / 4, size.height + 5, size.width, size.height - 5);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}