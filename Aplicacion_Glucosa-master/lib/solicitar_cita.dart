import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // Importar Supabase
import 'global_service.dart'; // Importar el servicio global para el ID del paciente

// Obtener la instancia del cliente Supabase
final supabase = Supabase.instance.client;

// Modelo simple para los datos del doctor (basado en la tabla 'doctor')
class Doctor {
  final int id;
  final String nombre;

  Doctor({required this.id, required this.nombre});
}

class SolicitarCitaPage extends StatefulWidget {
  const SolicitarCitaPage({super.key});

  @override
  State<SolicitarCitaPage> createState() => _SolicitarCitaPageState();
}

class _SolicitarCitaPageState extends State<SolicitarCitaPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _motivoController = TextEditingController();
  DateTime? _fechaSeleccionada;
  TimeOfDay? _horaSeleccionada;
  bool _enviando = false;

  // ESTADOS para la selección del doctor
  List<Doctor> _doctoresDisponibles = [];
  Doctor? _doctorSeleccionado;
  bool _isLoadingDoctors = true;

  final int? _currentPatientId = GlobalService().currentPatientId;
  
  @override
  void initState() {
    super.initState();
    initializeDateFormatting('es_ES', null); 
    _cargarDoctores(); // Iniciar la carga de doctores
  }

  // 🎯 FUNCIÓN: Cargar la lista de doctores desde Supabase
  Future<void> _cargarDoctores() async {
    try {
      // Usamos la tabla 'doctor' para obtener el ID y el nombre completo
      final response = await supabase
          .from('doctor')
          .select('id_doctor, nombre_completo')
          .order('nombre_completo', ascending: true);

      if (mounted) {
        setState(() {
          _doctoresDisponibles = response.map((doc) => Doctor(
            id: doc['id_doctor'] as int,
            nombre: doc['nombre_completo'] as String,
          )).toList();
          _isLoadingDoctors = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar doctores: ${e.toString()}. Revisa permisos de SELECT en la tabla doctor.')),
        );
        setState(() {
          _isLoadingDoctors = false;
        });
      }
    }
  }

  Future<void> _seleccionarFecha() async {
    final DateTime? fecha = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
      locale: const Locale('es', 'ES'),
    );
    if (fecha != null) {
      setState(() => _fechaSeleccionada = fecha);
    }
  }

  Future<void> _seleccionarHora() async {
    final TimeOfDay? hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (BuildContext context, Widget? child) {
        return Localizations.override(
          context: context,
          locale: const Locale('en', 'US'),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
            child: child!,
          ),
        );
      },
    );

    if (hora != null) {
      setState(() => _horaSeleccionada = hora);
    }
  }

  String _formatHora12(TimeOfDay tod) {
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, tod.hour, tod.minute);
    return DateFormat('hh:mm a', 'en_US').format(dt);
  }

  // 🎯 LÓGICA PRINCIPAL: Solicitar y guardar la cita en Supabase
  void _solicitarCita() async {
    if (_currentPatientId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ Error: ID de paciente no encontrado. Vuelva a iniciar sesión.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
    }
    
    // Validar selección de doctor
    if (_doctorSeleccionado == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ Por favor, selecciona un doctor.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
    }
    
    if (_formKey.currentState!.validate() &&
        _fechaSeleccionada != null &&
        _horaSeleccionada != null) {
      
      setState(() => _enviando = true);

      // 1. Combinar fecha y hora para el formato de DB
      final DateTime fechaCita = DateTime(
        _fechaSeleccionada!.year,
        _fechaSeleccionada!.month,
        _fechaSeleccionada!.day,
        _horaSeleccionada!.hour,
        _horaSeleccionada!.minute,
      );
      
      final String fechaOnly = DateFormat('yyyy-MM-dd').format(fechaCita);
      final String horaOnly = DateFormat('HH:mm:ss').format(fechaCita);
      
      // NOTA: Asumiendo que la tabla 'citas' no tiene la columna 'motivo',
      // ya que no aparece en el esquema. Solo enviamos los campos obligatorios.
      final Map<String, dynamic> citaData = {
          'id_paciente': _currentPatientId,
          'id_doctor': _doctorSeleccionado!.id, // ENVIAMOS el ID del doctor
          'fecha_cita': fechaOnly,
          'hora_cita': horaOnly,
          // 'motivo' no se incluye a menos que se añada la columna a la DB.
      };

      try {
        // 2. Insertar en Supabase
        await supabase.from('citas').insert(citaData);
        
        // 3. Éxito
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Cita solicitada correctamente.'),
            backgroundColor: Colors.green,
          ),
        );

        // 4. Resetear formulario
        _motivoController.clear();
        setState(() {
            _fechaSeleccionada = null;
            _horaSeleccionada = null;
            _doctorSeleccionado = null;
        });
        
      } on PostgrestException catch (e) {
        // Manejar errores de RLS o DB (Ej: si la tabla 'citas' no permite INSERT)
         ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error al solicitar cita (DB): ${e.message}'),
            backgroundColor: Colors.red,
          ),
        );
      } catch (e) {
        // Manejar otros errores
         ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error inesperado: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        setState(() => _enviando = false);
      }
      
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Completa todos los campos antes de continuar.'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    
    // Widget para la selección del doctor
    Widget doctorSelector;
    if (_isLoadingDoctors) {
      doctorSelector = const Center(child: CircularProgressIndicator());
    } else if (_doctoresDisponibles.isEmpty) {
      doctorSelector = const Padding(
        padding: EdgeInsets.all(16.0),
        child: Text("No hay doctores disponibles.", style: TextStyle(color: Colors.red)),
      );
    } else {
      doctorSelector = DropdownButtonFormField<Doctor>(
        decoration: InputDecoration(
          labelText: "Doctor a seleccionar",
          prefixIcon: const Icon(Icons.person_pin_outlined),
          filled: true,
          fillColor: Colors.teal.shade50,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        value: _doctorSeleccionado,
        hint: const Text('Selecciona un doctor'),
        onChanged: (Doctor? newValue) {
          setState(() {
            _doctorSeleccionado = newValue;
          });
        },
        items: _doctoresDisponibles.map((Doctor doctor) {
          return DropdownMenuItem<Doctor>(
            value: doctor,
            child: Text(doctor.nombre),
          );
        }).toList(),
        validator: (value) => value == null ? 'Selecciona un doctor' : null,
      );
    }


    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Solicitar Cita Médica",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.teal.shade400,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              Text(
                "Rellena los datos para solicitar tu cita médica.",
                style: tema.textTheme.titleMedium!
                    .copyWith(color: Colors.grey.shade700),
              ),
              const SizedBox(height: 25),

              // Campo de Selección de Doctor
              doctorSelector,
              const SizedBox(height: 20),

              // Fecha
              GestureDetector(
                onTap: _seleccionarFecha,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.teal.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today, color: Colors.teal),
                      const SizedBox(width: 10),
                      Text(
                        _fechaSeleccionada == null
                            ? "Seleccionar fecha"
                            : DateFormat('dd/MM/yyyy')
                                .format(_fechaSeleccionada!),
                        style: const TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Hora (usa nuestro formateo 12h con AM/PM)
              GestureDetector(
                onTap: _seleccionarHora,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.teal.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.access_time, color: Colors.teal),
                      const SizedBox(width: 10),
                      Text(
                        _horaSeleccionada == null
                            ? "Seleccionar hora"
                            : _formatHora12(_horaSeleccionada!),
                        style: const TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Motivo (Se mantiene por el validador, pero no se guarda en la tabla 'citas' actual)
              TextFormField(
                controller: _motivoController,
                decoration: InputDecoration(
                  labelText: "Motivo de la cita",
                  prefixIcon: const Icon(Icons.note_alt_rounded),
                  filled: true,
                  fillColor: Colors.teal.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (valor) =>
                    valor == null || valor.isEmpty ? "Ingrese un motivo" : null,
                maxLines: 3,
              ),
              const SizedBox(height: 30),

              // Botón
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _enviando || _isLoadingDoctors ? null : _solicitarCita,
                  icon: _enviando || _isLoadingDoctors
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(
                    _enviando ? "Enviando..." : "Solicitar Cita",
                    style: const TextStyle(fontSize: 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade400,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 3,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(height: 30),
              Center(
                child: Text(
                  "si te mueres nosostros ganamos",
                  style: TextStyle(
                      fontStyle: FontStyle.italic,
                      color: Colors.grey.shade600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}