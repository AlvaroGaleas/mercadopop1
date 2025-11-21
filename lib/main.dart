import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';

// --- PUNTO DE ENTRADA ---
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // NOTA: Asegúrate de haber configurado tu proyecto de Firebase y tener el google-services.json
  await Firebase.initializeApp(); 
  runApp(const MercadoPopApp());
}

class MercadoPopApp extends StatelessWidget {
  const MercadoPopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MercadoPop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF8C00), // Naranja mercado
          brightness: Brightness.light,
        ),
        textTheme: GoogleFonts.latoTextTheme(),
      ),
      home: const AuthGate(),
    );
  }
}

// --- GESTIÓN DE AUTENTICACIÓN (AUTH GATE) ---
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return const HomeScreen(); // Usuario logueado
        }
        return const LoginScreen(); // Usuario no logueado
      },
    );
  }
}

// --- MODELO DE DATOS (PUESTO) ---
class Stall {
  final String id;
  final String name;
  final String category;
  final int number;
  final bool isOpen;

  Stall({
    required this.id,
    required this.name,
    required this.category,
    required this.number,
    required this.isOpen,
  });

  factory Stall.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return Stall(
      id: doc.id,
      name: data['name'] ?? 'Puesto Sin Nombre',
      category: data['category'] ?? 'General',
      number: data['number'] ?? 0,
      isOpen: data['isOpen'] ?? false,
    );
  }
}

// --- PANTALLA 1: LOGIN (AUTENTICACIÓN) ---
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passController = TextEditingController();
  bool _isLoading = false;

  Future<void> _signIn() async {
    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passController.text.trim(),
      );
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signUp() async {
    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passController.text.trim(),
      );
      // Crear documento de usuario inicial (Opcional)
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error: $message'), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.storefront, size: 100, color: Colors.orange),
              Text(
                'MercadoPop',
                style: GoogleFonts.pacifico(fontSize: 32, color: Colors.orange[800]),
              ),
              const SizedBox(height: 40),
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Correo Electrónico',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Contraseña',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock),
                ),
              ),
              const SizedBox(height: 24),
              if (_isLoading)
                const CircularProgressIndicator()
              else
                Column(
                  children: [
                    ElevatedButton(
                      onPressed: _signIn,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('INGRESAR'),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _signUp,
                      child: const Text('¿No tienes cuenta? Regístrate'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- PANTALLA PRINCIPAL (NAVEGACIÓN) ---
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  static const List<Widget> _pages = <Widget>[
    StallListTab(),      // Tab 0: Base de Datos
    LocationTab(),       // Tab 1: Sensor GPS
    ProfileCameraTab(),  // Tab 2: Sensor Cámara
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MercadoPop'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          )
        ],
      ),
      body: _pages.elementAt(_selectedIndex),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.store),
            label: 'Puestos',
          ),
          NavigationDestination(
            icon: Icon(Icons.location_on),
            label: 'Ubicación',
          ),
          NavigationDestination(
            icon: Icon(Icons.camera_alt),
            label: 'Reporte',
          ),
        ],
      ),
    );
  }
}

// --- PANTALLA 2: LISTA DE PUESTOS (FIRESTORE) ---
class StallListTab extends StatelessWidget {
  const StallListTab({super.key});

  // Función auxiliar para generar 50 puestos si la BD está vacía
  Future<void> _seedDatabase() async {
    final collection = FirebaseFirestore.instance.collection('stalls');
    final snapshot = await collection.get();
    if (snapshot.docs.isEmpty) {
      for (int i = 1; i <= 50; i++) {
        await collection.add({
          'name': 'Puesto #$i',
          'number': i,
          'category': i % 2 == 0 ? 'Verduras' : 'Carnes',
          'isOpen': Random().nextBool(),
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Banner de ayuda para el desarrollador
        Container(
          color: Colors.yellow[100],
          padding: const EdgeInsets.all(8),
          width: double.infinity,
          child: TextButton.icon(
            icon: const Icon(Icons.cloud_upload),
            label: const Text("Generar 50 Puestos (Solo Admin)"),
            onPressed: _seedDatabase,
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('stalls').orderBy('number').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return const Center(child: Text('Error al cargar'));
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final data = snapshot.data!.docs;

              return ListView.builder(
                itemCount: data.length,
                itemBuilder: (context, index) {
                  Stall stall = Stall.fromFirestore(data[index]);
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: stall.isOpen ? Colors.green : Colors.grey,
                        child: Icon(stall.isOpen ? Icons.check : Icons.close, color: Colors.white),
                      ),
                      title: Text(stall.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('Categoría: ${stall.category}'),
                      trailing: Text('#${stall.number}'),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// --- PANTALLA 3: SENSOR GPS (GEOLOCATOR) ---
class LocationTab extends StatefulWidget {
  const LocationTab({super.key});

  @override
  State<LocationTab> createState() => _LocationTabState();
}

class _LocationTabState extends State<LocationTab> {
  String _locationMessage = "Presiona el botón para obtener ubicación";
  double? _distanceToMarket;
  
  // Coordenadas ficticias del "Mercado Central"
  final double marketLat = -0.180653; 
  final double marketLng = -78.467834; 

  Future<void> _getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // 1. Verificar servicio
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _locationMessage = 'El GPS está desactivado.');
      return;
    }

    // 2. Verificar permisos
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => _locationMessage = 'Permisos denegados');
        return;
      }
    }

    // 3. Obtener posición
    setState(() => _locationMessage = "Calculando...");
    Position position = await Geolocator.getCurrentPosition();
    
    // 4. Calcular distancia al mercado
    double distanceInMeters = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      marketLat,
      marketLng,
    );

    setState(() {
      _locationMessage = "Tu ubicación:\nLat: ${position.latitude}\nLng: ${position.longitude}";
      _distanceToMarket = distanceInMeters;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.map, size: 80, color: Colors.blueGrey),
          const SizedBox(height: 20),
          Text(
            "Distancia al Mercado Central",
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              _locationMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
          ),
          if (_distanceToMarket != null)
            Card(
              color: Colors.green[100],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  "Estás a ${(_distanceToMarket! / 1000).toStringAsFixed(2)} km del mercado.",
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _getCurrentLocation,
            icon: const Icon(Icons.my_location),
            label: const Text("Obtener mi ubicación"),
          ),
        ],
      ),
    );
  }
}

// --- PANTALLA 4: SENSOR CÁMARA (IMAGE_PICKER) ---
class ProfileCameraTab extends StatefulWidget {
  const ProfileCameraTab({super.key});

  @override
  State<ProfileCameraTab> createState() => _ProfileCameraTabState();
}

class _ProfileCameraTabState extends State<ProfileCameraTab> {
  File? _image;
  final ImagePicker _picker = ImagePicker();

  Future<void> _getImage(ImageSource source) async {
    final XFile? photo = await _picker.pickImage(source: source);

    if (photo != null) {
      setState(() {
        _image = File(photo.path);
      });
      // Aquí podrías subir la imagen a Firebase Storage
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('¡Foto capturada exitosamente!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return SingleChildScrollView(
      child: Column(
        children: [
          const SizedBox(height: 40),
          Text("Reporte de Incidencias", style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 10),
          Text("Usuario: ${user?.email ?? 'Anónimo'}"),
          const SizedBox(height: 30),
          GestureDetector(
            onTap: () => _getImage(ImageSource.camera),
            child: CircleAvatar(
              radius: 80,
              backgroundColor: Colors.grey[200],
              backgroundImage: _image != null ? FileImage(_image!) : null,
              child: _image == null
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.camera_alt, size: 50, color: Colors.grey),
                        Text("Tocar para foto"),
                      ],
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: () => _getImage(ImageSource.camera),
                icon: const Icon(Icons.camera),
                label: const Text("Usar Cámara"),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: () => _getImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library),
                label: const Text("Galería"),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.all(20.0),
            child: TextField(
              decoration: InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Descripción del problema en el puesto',
                hintText: 'Ej: El puesto 5 tiene el paso bloqueado',
              ),
              maxLines: 3,
            ),
          ),
          FilledButton(
            onPressed: () {
               ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Reporte enviado al administrador')),
              );
            }, 
            child: const Text("Enviar Reporte")
          )
        ],
      ),
    );
  }
}