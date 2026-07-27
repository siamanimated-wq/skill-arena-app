import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const SkillArenaApp());
}

class Config {
  static const String baseUrl = "https://skill-arena-backend-106c.onrender.com";
  static const String apiUrl = "$baseUrl/api";
}

class SkillArenaApp extends StatelessWidget {
  const SkillArenaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Skill Arena',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF060B18),
        primaryColor: const Color(0xFFC9A227),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFC9A227),
          surface: Color(0xFF0D1526),
        ),
      ),
      home: const LoginScreen(),
    );
  }
}

// ===== LOGIN & REGISTER SCREEN =====
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool isRegister = false;
  bool isLoading = false;

  Future<void> handleAuth() async {
    setState(() => isLoading = true);
    final endpoint = isRegister ? "${Config.apiUrl}/auth/register" : "${Config.apiUrl}/auth/login";
    
    final body = isRegister ? {
      "name": _nameController.text,
      "email": _emailController.text,
      "phone": _phoneController.text,
      "password": _passwordController.text
    } : {
      "emailOrPhone": _emailController.text,
      "password": _passwordController.text
    };

    try {
      final response = await http.post(
        Uri.parse(endpoint),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);
      setState(() => isLoading = false);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final prefs = await SharedPreferences.getInstance();
        if (data['user'] != null) {
          await prefs.setString('userId', data['user']['_id']);
          await prefs.setString('userName', data['user']['name']);
        }
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => HomeScreen(userData: data['user'] ?? {})),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? 'Authentication Failed')),
        );
      }
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error connecting to server: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  color: const Color(0xFFC9A227),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Center(
                  child: Text('SA', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.black)),
                ),
              ),
              const SizedBox(height: 16),
              const Text('SKILL ARENA', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFFC9A227))),
              const Text('Where Skill Meets Glory', style: TextStyle(color: Colors.grey, fontSize: 14)),
              const SizedBox(height: 32),
              if (isRegister) ...[
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Full Name', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phoneController,
                  decoration: const InputDecoration(labelText: 'Phone Number', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email Address', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: isLoading ? null : handleAuth,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFC9A227),
                  minimumSize: const Size.fromHeight(50),
                ),
                child: isLoading 
                  ? const CircularProgressIndicator(color: Colors.black)
                  : Text(isRegister ? 'REGISTER' : 'LOGIN', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
              ),
              TextButton(
                onPressed: () => setState(() => isRegister = !isRegister),
                child: Text(isRegister ? 'Already have an account? Login' : "Don't have an account? Register"),
              )
            ],
          ),
        ),
      ),
    );
  }
}

// ===== HOME & DASHBOARD SCREEN =====
class HomeScreen extends StatefulWidget {
  final Map userData;
  const HomeScreen({super.key, required this.userData});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  num depositBalance = 0;
  num winningBalance = 0;
  final _amountController = TextEditingController();
  final _trxController = TextEditingController();

  @override
  void initState() {
    super.initState();
    depositBalance = widget.userData['depositBalance'] ?? 0;
    winningBalance = widget.userData['winningBalance'] ?? 0;
  }

  void _showDepositDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0D1526),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 20, right: 20, top: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Deposit Money (bKash/Nagad/UPI)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFC9A227))),
            const SizedBox(height: 8),
            const Text('Send money to Cash-In Number: 01700000000', style: TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount (BDT/INR)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _trxController,
              decoration: const InputDecoration(labelText: 'Transaction ID (TrxID)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                final response = await http.post(
                  Uri.parse("${Config.apiUrl}/wallet/deposit"),
                  headers: {"Content-Type": "application/json"},
                  body: jsonEncode({
                    "userId": widget.userData['_id'],
                    "amount": double.parse(_amountController.text),
                    "method": "bKash/Nagad",
                    "trxId": _trxController.text
                  }),
                );
                if (mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Deposit Request Submitted! Pending Admin Approval.')));
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC9A227), minimumSize: const Size.fromHeight(45)),
              child: const Text('SUBMIT DEPOSIT', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SKILL ARENA', style: TextStyle(color: Color(0xFFC9A227), fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0D1526),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()))),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Wallet Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF1A2744), Color(0xFF0F1B33)]),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFC9A227).withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  const Text('TOTAL WALLET BALANCE', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 6),
                  Text('৳ ${(depositBalance + winningBalance).toStringAsFixed(2)}', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFFC9A227))),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _showDepositDialog,
                        icon: const Icon(Icons.add, color: Colors.black),
                        label: const Text('Deposit', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC9A227)),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.arrow_upward, color: Colors.white),
                        label: const Text('Withdraw', style: TextStyle(color: Colors.white)),
                      )
                    ],
                  )
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Game Card
            GestureDetector(
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => LudoGameScreen(userId: widget.userData['_id'] ?? '', userName: widget.userData['name'] ?? 'Player')));
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D1526),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white10),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 50, height: 50,
                      decoration: BoxDecoration(color: Colors.green.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                      child: const Center(child: Text('🎲', style: TextStyle(fontSize: 24))),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Ludo Real Multiplayer', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          Text('1 v 1 • Win Real Cash', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, color: Color(0xFFC9A227), size: 16),
                  ],
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}

// ===== LUDO REAL-TIME MULTIPLAYER GAME SCREEN =====
class LudoGameScreen extends StatefulWidget {
  final String userId;
  final String userName;
  const LudoGameScreen({super.key, required this.userId, required this.userName});

  @override
  State<LudoGameScreen> createState() => _LudoGameScreenState();
}

class _LudoGameScreenState extends State<LudoGameScreen> {
  late IO.Socket socket;
  int diceValue = 1;
  String gameStatus = "Connecting to Live Game Server...";

  @override
  void initState() {
    super.initState();
    connectSocket();
  }

  void connectSocket() {
    socket = IO.io(Config.baseUrl, <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': false,
    });
    socket.connect();

    socket.onConnect((_) {
      setState(() => gameStatus = "Connected! Joining Room...");
      socket.emit('joinRoom', {
        'roomId': 'room_ludo_1',
        'userId': widget.userId,
        'name': widget.userName,
      });
    });

    socket.on('roomUpdate', (data) {
      setState(() => gameStatus = "Waiting for Opponent to Join...");
    });

    socket.on('gameStart', (data) {
      setState(() => gameStatus = "Game Started! Roll Your Dice!");
    });

    socket.on('diceRolled', (data) {
      setState(() {
        diceValue = data['diceValue'];
      });
    });
  }

  void rollDice() {
    socket.emit('rollDice', {'roomId': 'room_ludo_1'});
  }

  @override
  void dispose() {
    socket.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ludo Live Match'), backgroundColor: const Color(0xFF0D1526)),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(gameStatus, style: const TextStyle(color: Color(0xFFC9A227), fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 40),
          // Board Graphic Placeholder
          Center(
            child: Container(
              width: 280, height: 280,
              decoration: BoxDecoration(
                color: const Color(0xFF0D1526),
                border: Border.all(color: const Color(0xFFC9A227), width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Center(
                child: Text('🎲 LIVE LUDO BOARD', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
              ),
            ),
          ),
          const SizedBox(height: 40),
          GestureDetector(
            onTap: rollDice,
            child: Container(
              width: 70, height: 70,
              decoration: BoxDecoration(
                color: const Color(0xFF1A2744),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFC9A227), width: 2),
              ),
              child: Center(
                child: Text('$diceValue', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFFC9A227))),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text('TAP TO ROLL DICE', style: TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }
}
