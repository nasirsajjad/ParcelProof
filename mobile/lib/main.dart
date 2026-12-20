import 'package:flutter/material.dart';

import 'api_client.dart';
import 'screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final api = ApiClient();
  await api.initialize();
  runApp(ParcelProofApp(api: api));
}

class ParcelProofApp extends StatefulWidget {
  const ParcelProofApp({required this.api, super.key});

  final ApiClient api;

  @override
  State<ParcelProofApp> createState() => _ParcelProofAppState();
}

class _ParcelProofAppState extends State<ParcelProofApp> {
  Map<String, dynamic>? _user;
  bool _checkingSession = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    if (widget.api.token != null) {
      try {
        final response = await widget.api.get('/auth/me');
        _user = Map<String, dynamic>.from(response['user'] as Map);
      } catch (_) {
        await widget.api.saveToken(null);
      }
    }
    if (mounted) setState(() => _checkingSession = false);
  }

  Future<void> _onAuthenticated(Map<String, dynamic> response) async {
    await widget.api.saveToken(response['token'] as String?);
    if (mounted) {
      setState(
        () => _user = Map<String, dynamic>.from(response['user'] as Map),
      );
    }
  }

  Future<void> _logout() async {
    try {
      await widget.api.post('/auth/logout');
    } on ApiException {
      // The local bearer token is removed even if the server is unreachable.
    } finally {
      await widget.api.saveToken(null);
      if (mounted) setState(() => _user = null);
    }
  }

  Future<void> _updateUser(Map<String, dynamic> user) async {
    if (mounted) setState(() => _user = user);
  }

  @override
  Widget build(BuildContext context) {
    const red = Color(0xFFDC161F);
    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: red,
        primary: red,
        surface: const Color(0xFFF5F6F8),
      ),
      scaffoldBackgroundColor: const Color(0xFFF5F6F8),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Color(0xFF202329),
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
      ),
    );

    return MaterialApp(
      title: 'ParcelProof',
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: _checkingSession
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _user == null
          ? AuthScreen(api: widget.api, onAuthenticated: _onAuthenticated)
          : HomeShell(
              api: widget.api,
              user: _user!,
              onLogout: _logout,
              onUserUpdated: _updateUser,
            ),
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    required this.api,
    required this.onAuthenticated,
    super.key,
  });

  final ApiClient api;
  final Future<void> Function(Map<String, dynamic>) onAuthenticated;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _shop = TextEditingController();
  final _phone = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _shop.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final response = await widget.api.post(
        _register ? '/auth/register' : '/auth/login',
        _register
            ? {
                'fullName': _name.text.trim(),
                'email': _email.text.trim(),
                'password': _password.text,
                'confirmPassword': _confirm.text,
                'shopName': _shop.text.trim(),
                'phone': _phone.text.trim(),
              }
            : {'email': _email.text.trim(), 'password': _password.text},
      );
      await widget.onAuthenticated(response);
    } on ApiException catch (error) {
      setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _required(String? value) => (value == null || value.trim().isEmpty)
      ? 'This field is required.'
      : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(
                          Icons.inventory_2_outlined,
                          color: Color(0xFFDC161F),
                          size: 38,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'ParcelProof',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _register
                              ? 'Create your seller account'
                              : 'Sign in to your evidence workspace',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFF667085)),
                        ),
                        const SizedBox(height: 24),
                        if (_register) ...[
                          TextFormField(
                            controller: _name,
                            decoration: const InputDecoration(
                              labelText: 'Full name',
                            ),
                            validator: _required,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _shop,
                            decoration: const InputDecoration(
                              labelText: 'Shop name',
                            ),
                            validator: _required,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Phone',
                            ),
                            validator: _required,
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(labelText: 'Email'),
                          validator: (value) =>
                              value != null && value.contains('@')
                              ? null
                              : 'Enter a valid email address.',
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _password,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Password',
                          ),
                          validator: (value) =>
                              value != null && value.length >= 6
                              ? null
                              : 'Use at least 6 characters.',
                        ),
                        if (_register) ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _confirm,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Confirm password',
                            ),
                            validator: (value) => value == _password.text
                                ? null
                                : 'Passwords do not match.',
                          ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 14),
                          Text(
                            _error!,
                            style: const TextStyle(color: Color(0xFFC62828)),
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _busy ? null : _submit,
                          child: Text(
                            _busy
                                ? 'Please wait...'
                                : _register
                                ? 'Create account'
                                : 'Sign in',
                          ),
                        ),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                  _register = !_register;
                                  _error = null;
                                }),
                          child: Text(
                            _register
                                ? 'Already have an account? Sign in'
                                : 'New to ParcelProof? Create an account',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
