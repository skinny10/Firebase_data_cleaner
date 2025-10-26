import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// Manejador de mensajes en segundo plano
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print('Mensaje recibido en segundo plano: ${message.messageId}');
  
  // Si el mensaje contiene el comando para eliminar datos
  if (message.data['action'] == 'delete_sensitive_data') {
    await deleteSensitiveData();
  }
}

// Función para eliminar datos sensibles
Future<void> deleteSensitiveData() async {
  final prefs = await SharedPreferences.getInstance();
  
  // Eliminar todos los datos sensibles
  await prefs.remove('user_password');
  await prefs.remove('credit_card');
  await prefs.remove('personal_info');
  await prefs.remove('secret_notes');
  
  print('✓ Datos sensibles eliminados correctamente');
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inicializar Firebase
  await Firebase.initializeApp();
  
  // Configurar manejador de mensajes en segundo plano
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Firebase Data Cleaner',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  String? _fcmToken;
  bool _dataExists = false;
  
  // Controladores para los campos de texto
  final _passwordController = TextEditingController();
  final _cardController = TextEditingController();
  final _infoController = TextEditingController();
  final _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initializeFirebase();
    _loadSavedData();
  }

  // Inicializar Firebase y configurar notificaciones
  Future<void> _initializeFirebase() async {
    // Solicitar permisos
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    print('Permisos de notificación: ${settings.authorizationStatus}');

    // Obtener el token FCM
    String? token = await _messaging.getToken();
    setState(() {
      _fcmToken = token;
    });
    print('Token FCM: $token');

    // Configurar manejadores de mensajes
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Mensaje recibido en primer plano: ${message.messageId}');
      
      // Si el mensaje contiene el comando para eliminar datos
      if (message.data['action'] == 'delete_sensitive_data') {
        _handleDeleteData();
      }
      
      // Mostrar alerta
      if (message.notification != null) {
        _showNotificationDialog(
          message.notification!.title ?? 'Notificación',
          message.notification!.body ?? 'Has recibido un mensaje',
        );
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('App abierta desde notificación: ${message.messageId}');
      if (message.data['action'] == 'delete_sensitive_data') {
        _handleDeleteData();
      }
    });
  }

  // Cargar datos guardados
  Future<void> _loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();
    
    setState(() {
      _passwordController.text = prefs.getString('user_password') ?? '';
      _cardController.text = prefs.getString('credit_card') ?? '';
      _infoController.text = prefs.getString('personal_info') ?? '';
      _notesController.text = prefs.getString('secret_notes') ?? '';
      
      _dataExists = _passwordController.text.isNotEmpty ||
                    _cardController.text.isNotEmpty ||
                    _infoController.text.isNotEmpty ||
                    _notesController.text.isNotEmpty;
    });
  }

  // Guardar datos sensibles
  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    
    await prefs.setString('user_password', _passwordController.text);
    await prefs.setString('credit_card', _cardController.text);
    await prefs.setString('personal_info', _infoController.text);
    await prefs.setString('secret_notes', _notesController.text);
    
    setState(() {
      _dataExists = true;
    });
    
    _showSuccessDialog('Datos guardados correctamente ✓');
  }

  // Eliminar datos y mostrar confirmación
  Future<void> _handleDeleteData() async {
    await deleteSensitiveData();
    
    setState(() {
      _passwordController.clear();
      _cardController.clear();
      _infoController.clear();
      _notesController.clear();
      _dataExists = false;
    });
    
    _showSuccessDialog('¡Datos sensibles eliminados! 🔥');
  }

  // Mostrar diálogo de notificación
  void _showNotificationDialog(String title, String body) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // Mostrar diálogo de éxito
  void _showSuccessDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('✓ Éxito'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Firebase Data Cleaner'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Token FCM
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🔑 Tu Token FCM:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      _fcmToken ?? 'Cargando...',
                      style: const TextStyle(
                        fontSize: 12,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Copia este token para enviar notificaciones desde Firebase',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Indicador de estado
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _dataExists ? Colors.orange.shade50 : Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _dataExists ? Colors.orange : Colors.green,
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _dataExists ? Icons.warning_amber : Icons.check_circle,
                    color: _dataExists ? Colors.orange : Colors.green,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _dataExists 
                        ? 'Datos sensibles almacenados'
                        : 'No hay datos sensibles',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _dataExists ? Colors.orange.shade900 : Colors.green.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Formulario de datos sensibles
            const Text(
              'Datos Sensibles (simulación):',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            TextField(
              controller: _passwordController,
              decoration: const InputDecoration(
                labelText: '🔒 Contraseña',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock),
              ),
              obscureText: true,
            ),
            const SizedBox(height: 12),
            
            TextField(
              controller: _cardController,
              decoration: const InputDecoration(
                labelText: '💳 Tarjeta de Crédito',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.credit_card),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            
            TextField(
              controller: _infoController,
              decoration: const InputDecoration(
                labelText: '👤 Información Personal',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 12),
            
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: '📝 Notas Secretas',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.note),
              ),
              maxLines: 3,
            ),
            
            const SizedBox(height: 24),
            
            // Botones
            ElevatedButton.icon(
              onPressed: _saveData,
              icon: const Icon(Icons.save),
              label: const Text('Guardar Datos'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
            ),
            
            const SizedBox(height: 12),
            
            ElevatedButton.icon(
              onPressed: _dataExists ? _handleDeleteData : null,
              icon: const Icon(Icons.delete_forever),
              label: const Text('Eliminar Datos Manualmente'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Instrucciones
            Card(
              color: Colors.grey.shade100,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      '📱 Instrucciones:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text('1. Guarda algunos datos sensibles'),
                    Text('2. Copia tu Token FCM'),
                    Text('3. Ve a Firebase Console > Cloud Messaging'),
                    Text('4. Envía una notificación con:'),
                    Text('   - Token: El que copiaste'),
                    Text('   - Datos adicionales:'),
                    Text('     Key: action'),
                    Text('     Value: delete_sensitive_data'),
                    SizedBox(height: 8),
                    Text(
                      '🔥 Al recibir la notificación, los datos se eliminarán automáticamente',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _cardController.dispose();
    _infoController.dispose();
    _notesController.dispose();
    super.dispose();
  }
}