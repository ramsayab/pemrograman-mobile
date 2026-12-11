import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/api_exception.dart';
import '../services/auth_api.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _auth = AuthApi();
  bool _tampilkanPassword = false;
  bool _memuat = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _auth.close();
    super.dispose();
  }

  Future<void> _masuk() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _memuat = true);
    try {
      await _auth.masuk(_email.text.trim(), _password.text);
    } catch (error) {
      if (mounted) {
        final pesan = error is ApiException
            ? error.pesan
            : 'Tidak dapat terhubung ke server';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(pesan)));
      }
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Masuk ke TabungKu')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.savings_outlined, size: 64),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value == null || !value.contains('@')
                        ? 'Masukkan email yang valid'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _password,
                    obscureText: !_tampilkanPassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: _tampilkanPassword
                            ? 'Sembunyikan password'
                            : 'Tampilkan password',
                        onPressed: () => setState(
                          () => _tampilkanPassword = !_tampilkanPassword,
                        ),
                        icon: Icon(
                          _tampilkanPassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                      ),
                    ),
                    validator: (value) => value == null || value.isEmpty
                        ? 'Password wajib diisi'
                        : null,
                    onFieldSubmitted: (_) => _masuk(),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _memuat ? null : _masuk,
                    child: _memuat
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Masuk'),
                  ),
                  TextButton(
                    onPressed: () => Get.toNamed('/daftar'),
                    child: const Text('Belum punya akun? Daftar'),
                  ),
                  TextButton.icon(
                    onPressed: () => Get.toNamed('/status'),
                    icon: const Icon(Icons.cloud_outlined),
                    label: const Text('Status server'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
