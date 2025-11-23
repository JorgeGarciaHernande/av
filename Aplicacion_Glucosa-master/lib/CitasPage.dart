import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // Para mostrar el mes en letras
import 'package:intl/date_symbol_data_local.dart'; // Para inicializar locales

class CitasPage extends StatefulWidget {
  const CitasPage({super.key});

  @override
  State<CitasPage> createState() => _CitasPageState();
}

class _CitasPageState extends State<CitasPage> {
  DateTime _currentMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selectedDate;

  final Map<DateTime, List<String>> _citasPredeterminadas = {
    DateTime(2025, 10, 16): ['09:01 AM', '02:00 PM'],
    DateTime(2025, 10, 18): ['11:30 AM'],
    DateTime(2025, 10, 20): ['08:00 AM', '01:00 PM', '03:30 PM'],
  };

  bool _localeInitialized = false;

  @override
  void initState() {
    super.initState();
    _initLocale();
  }

  Future<void> _initLocale() async {
    await initializeDateFormatting('es_ES', null);
    setState(() {
      _localeInitialized = true;
    });
  }

  void _previousMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_localeInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final daysInMonth =
        DateUtils.getDaysInMonth(_currentMonth.year, _currentMonth.month);
    final monthName = DateFormat.MMMM('es_ES').format(_currentMonth);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Calendario de citas"),
        backgroundColor: Colors.teal,
      ),
      body: Column(
        children: [
          const SizedBox(height: 10),
          // Cabecera del mes
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios),
                onPressed: _previousMonth,
              ),
              Text(
                "$monthName ${_currentMonth.year}",
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.teal),
              ),
              IconButton(
                icon: const Icon(Icons.arrow_forward_ios),
                onPressed: _nextMonth,
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Días de la semana
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: const [
              Text("L", style: TextStyle(fontWeight: FontWeight.bold)),
              Text("M", style: TextStyle(fontWeight: FontWeight.bold)),
              Text("M", style: TextStyle(fontWeight: FontWeight.bold)),
              Text("J", style: TextStyle(fontWeight: FontWeight.bold)),
              Text("V", style: TextStyle(fontWeight: FontWeight.bold)),
              Text("S", style: TextStyle(fontWeight: FontWeight.bold)),
              Text("D", style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 5),
          // Calendario
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(10),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7, mainAxisSpacing: 6, crossAxisSpacing: 6),
              itemCount: daysInMonth,
              itemBuilder: (context, index) {
                final day = index + 1;
                final date =
                    DateTime(_currentMonth.year, _currentMonth.month, day);
                final hasCita = _citasPredeterminadas.keys.any((d) =>
                    d.year == date.year &&
                    d.month == date.month &&
                    d.day == date.day);

                return GestureDetector(
                  onTap: hasCita
                      ? () {
                          setState(() {
                            _selectedDate = date;
                          });
                        }
                      : null,
                  child: Container(
                    decoration: BoxDecoration(
                      color: _selectedDate != null &&
                              _selectedDate!.year == date.year &&
                              _selectedDate!.month == date.month &&
                              _selectedDate!.day == date.day
                          ? Colors.teal
                          : hasCita
                              ? Colors.orangeAccent
                              : Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.3),
                          spreadRadius: 2,
                          blurRadius: 4,
                          offset: const Offset(2, 3),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      day.toString(),
                      style: TextStyle(
                        color: hasCita || (_selectedDate != null &&
                                _selectedDate!.year == date.year &&
                                _selectedDate!.month == date.month &&
                                _selectedDate!.day == date.day)
                            ? Colors.white
                            : Colors.black87,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_selectedDate != null)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                children: [
                  Text(
                    "Citas el ${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}:",
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  ...?_citasPredeterminadas[_selectedDate!]?.map(
                    (hora) => ListTile(
                      leading: const Icon(Icons.medical_services),
                      title: Text(hora),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
