import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; // 🔹 Import necesario
import 'routes.dart';

// 🔹 Librerías Hive
import 'package:hive_flutter/hive_flutter.dart';
// 🔹 Importar Supabase
import 'package:supabase_flutter/supabase_flutter.dart';
// 🔹 Importar el servicio global para guardar el ID del paciente
import 'global_service.dart';

// 🔹 Constantes de Supabase
const SUPABASE_URL = 'https://lxbjjvfrankabciuizsu.supabase.co';
const SUPABASE_ANON_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imx4YmpqdmZyYW5rYWJjaXVpenN1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTg2NjU3NDIsImV4cCI6MjA3NDI0MTc0Mn0.2ZFjxl3LAeCoTd6_Th96ob_CuoFgo-o307VRjg28Qmo';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializamos Hive
  await Hive.initFlutter();
  await Hive.openBox('glucosa'); // Caja para guardar registros de glucosa

  // Inicializamos Supabase
  await Supabase.initialize(
    url: SUPABASE_URL,
    anonKey: SUPABASE_ANON_KEY,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Login App',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFA7E8F6),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),

      // ✅ Localizaciones necesarias para showDatePicker y showTimePicker
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('es', 'ES'), // Español
        Locale('en', 'US'), // Inglés
      ],
      locale: const Locale('es', 'ES'),

      initialRoute: '/', // LoginScreen será la primera
      routes: appRoutes,
    );
  }
}

// ================= PANTALLA DE LOGIN =================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _remember = false;
  bool _isLoggingIn = false; // Estado para el spinner

  bool _showForgotPassword = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  // Obtenemos la instancia del cliente Supabase
  final supabase = Supabase.instance.client;

  void _login() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    setState(() {
      _isLoggingIn = true;
      _showForgotPassword = false;
    });

    try {
      // 🔄 CÓDIGO CORREGIDO: Se eliminó .execute()
      final response = await supabase
          .from('paciente') 
          .select('id_paciente') // ⬅️ Solicitamos el ID para guardarlo globalmente
          .eq('correo', _emailCtrl.text.trim())
          .eq('password_hash', _passCtrl.text)
          .limit(1); 
      
      if (response.isNotEmpty) {
        // ✅ Login exitoso: Guardar el ID del paciente globalmente
        final int idPaciente = response.first['id_paciente'];
        GlobalService().currentPatientId = idPaciente; // ⬅️ GUARDAMOS EL ID

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Login exitoso')),
        );
        Navigator.pushReplacementNamed(context, '/menuPaciente');
      } else {
        setState(() {
          _showForgotPassword = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Credenciales incorrectas o paciente no encontrado.')),
        );
      }

    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al conectar: ${error.toString()}')),
      );
    } finally {
      setState(() {
        _isLoggingIn = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF0F2A6B);

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 167, 232, 246),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo
              SizedBox(
                height: 120,
                child: Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(60),
                    child: Image.asset(
                      'assets/logo.png',
                      height: 120,
                      width: 120,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Caja blanca
              Container(
                width: 380,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 8,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Bienvenido',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: navy,
                            ),
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _emailCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Correo',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) => (v != null && v.contains('@'))
                            ? null
                            : 'Correo inválido',
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _passCtrl,
                        decoration: InputDecoration(
                          labelText: 'Contraseña',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                          ),
                        ),
                        obscureText: _obscure,
                        validator: (v) => (v != null && v.length >= 6)
                            ? null
                            : 'Contraseña inválida',
                      ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Checkbox(
                            value: _remember,
                            onChanged: (v) =>
                                setState(() => _remember = v ?? false),
                          ),
                          const Text('Recuérdame'),
                          const Spacer(),
                        ],
                      ),
                      const SizedBox(height: 15),

                      // Botón Entrar
                      SizedBox(
                        height: 52,
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoggingIn ? null : _login,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: navy,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isLoggingIn
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Entrar',
                                style: TextStyle(fontSize: 18),
                              ),
                        ),
                      ),

                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        child: _showForgotPassword
                            ? Padding(
                                key: const ValueKey('forgot'),
                                padding: const EdgeInsets.only(top: 12),
                                child: TextButton(
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content:
                                            Text('Función no implementada'),
                                      ),
                                    );
                                  },
                                  child: const Text(
                                      '¿Olvidaste tu contraseña?'),
                                ),
                              )
                            : const SizedBox(
                                key: ValueKey('empty'),
                                height: 0,
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}