import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/biometric_service.dart';
import '../services/secure_storage_service.dart';
import 'home_page.dart';
import 'signup_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final BiometricService _biometricService =
      BiometricService();

  bool loading = false;
  bool biometricLoading = false;
  bool obscurePassword = true;

  bool biometricAvailable = false;
  bool biometricEnabled = false;

  String errorMessage = '';

  @override
  void initState() {
    super.initState();

    _checkBiometric();
  }

  // ==========================================================
  // CHECK BIOMETRIC
  // ==========================================================

  Future<void> _checkBiometric() async {
    try {
      final bool available =
          await _biometricService.hasBiometrics();

      final bool enabled =
          await SecureStorageService.isBiometricEnabled();

      if (!mounted) return;

      setState(() {
        biometricAvailable = available;
        biometricEnabled = enabled;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        biometricAvailable = false;
        biometricEnabled = false;
      });
    }
  }

  // ==========================================================
  // NORMAL LOGIN
  // ==========================================================

  Future<void> login() async {
    if (loading || biometricLoading) return;

    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        errorMessage = 'Please enter email and password';
      });
      return;
    }

    setState(() {
      loading = true;
      errorMessage = '';
    });

    try {
      final result = await ApiService.login(
        email,
        password,
      );

      if (!mounted) return;

      if (result.success) {
        // Offer fingerprint login after successful normal login.
        await _offerBiometricSetup(
          email,
          password,
        );

        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => HomePage(
              email: result.email ?? email,
              isAdmin: result.isAdmin,
            ),
          ),
        );
      } else {
        setState(() {
          errorMessage = result.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          errorMessage =
              'Unable to connect to server';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  // ==========================================================
  // OFFER BIOMETRIC SETUP
  // ==========================================================

  Future<void> _offerBiometricSetup(
    String email,
    String password,
  ) async {
    try {
      final bool available =
          await _biometricService.hasBiometrics();

      if (!available || !mounted) {
        return;
      }

      final bool alreadyEnabled =
          await SecureStorageService.isBiometricEnabled();

      if (alreadyEnabled) {
        return;
      }

      final bool? enable = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(
                  Icons.fingerprint,
                  color: Colors.blue,
                ),
                SizedBox(width: 10),
                Text('Enable Fingerprint'),
              ],
            ),
            content: const Text(
              'Would you like to use your fingerprint '
              'to login to Chitti next time?',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context, false);
                },
                child: const Text('Not Now'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context, true);
                },
                child: const Text('Enable'),
              ),
            ],
          );
        },
      );

      if (enable != true || !mounted) {
        return;
      }

      // Verify fingerprint before saving credentials.
      final bool authenticated =
          await _biometricService.authenticate();

      if (!authenticated) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Fingerprint verification failed. '
                'Fingerprint login was not enabled.',
              ),
            ),
          );
        }

        return;
      }

      await SecureStorageService.saveCredentials(
        email: email,
        password: password,
      );

      if (!mounted) return;

      setState(() {
        biometricEnabled = true;
        biometricAvailable = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Fingerprint login enabled successfully',
          ),
        ),
      );
    } catch (_) {
      // Do not prevent normal login if biometric setup fails.
    }
  }

  // ==========================================================
  // FINGERPRINT LOGIN
  // ==========================================================

  Future<void> biometricLogin() async {
    if (biometricLoading || loading) return;

    setState(() {
      biometricLoading = true;
      errorMessage = '';
    });

    try {
      final bool enabled =
          await SecureStorageService.isBiometricEnabled();

      if (!enabled) {
        setState(() {
          errorMessage =
              'Fingerprint login is not enabled.';
        });

        return;
      }

      // Ask Android/iOS for fingerprint.
      final bool authenticated =
          await _biometricService.authenticate();

      if (!authenticated) {
        setState(() {
          errorMessage =
              'Fingerprint authentication failed.';
        });

        return;
      }

      // Get securely stored credentials.
      final String? email =
          await SecureStorageService.getEmail();

      final String? password =
          await SecureStorageService.getPassword();

      if (email == null || password == null) {
        await SecureStorageService.clearCredentials();

        setState(() {
          biometricEnabled = false;
          errorMessage =
              'Saved login information is missing. '
              'Please login normally.';
        });

        return;
      }

      // Login to your existing backend.
      final result = await ApiService.login(
        email,
        password,
      );

      if (!mounted) return;

      if (result.success) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => HomePage(
              email: result.email ?? email,
              isAdmin: result.isAdmin,
            ),
          ),
        );
      } else {
        setState(() {
          errorMessage = result.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          errorMessage =
              'Fingerprint login failed.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          biometricLoading = false;
        });
      }
    }
  }

  // ==========================================================
  // DISABLE BIOMETRIC
  // ==========================================================

  Future<void> disableBiometric() async {
    await SecureStorageService.clearCredentials();

    if (!mounted) return;

    setState(() {
      biometricEnabled = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Fingerprint login disabled',
        ),
      ),
    );
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();

    super.dispose();
  }

  // ==========================================================
  // UI
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // =====================================================
          // BACKGROUND IMAGE
          // =====================================================

          Positioned.fill(
            child: Image.asset(
              'assets/images/login_bg.png',
              fit: BoxFit.cover,
            ),
          ),

          // =====================================================
          // LIGHT OVERLAY
          // =====================================================

          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(
                alpha: 0.08,
              ),
            ),
          ),

          // =====================================================
          // LOGIN SECTION
          // =====================================================

          SafeArea(
            child: Align(
              alignment: Alignment.centerLeft,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 20,
                ),
                child: SizedBox(
                  width: 360,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // =================================================
                      // LOGO
                      // =================================================

                      Container(
                        width: 75,
                        height: 75,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: 0.20,
                              ),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.restaurant_menu,
                          size: 38,
                          color: Color(0xFFFF6B35),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // =================================================
                      // APP NAME
                      // =================================================

                      const Text(
                        'Chitti',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 4),

                      const Text(
                        'Food & Drinks',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // =================================================
                      // LOGIN CARD
                      // =================================================

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius:
                              BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: 0.20,
                              ),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            // ===========================================
                            // WELCOME
                            // ===========================================

                            const Text(
                              'Welcome Back',
                              style: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF252525),
                              ),
                            ),

                            const SizedBox(height: 6),

                            const Text(
                              'Login to continue',
                              style: TextStyle(
                                color: Color(0xFF777777),
                                fontSize: 14,
                              ),
                            ),

                            const SizedBox(height: 22),

                            // ===========================================
                            // EMAIL
                            // ===========================================

                            TextField(
                              controller: emailController,
                              keyboardType:
                                  TextInputType.emailAddress,
                              decoration:
                                  const InputDecoration(
                                labelText: 'Email address',
                                prefixIcon: Icon(
                                  Icons.email_outlined,
                                ),
                              ),
                            ),

                            const SizedBox(height: 14),

                            // ===========================================
                            // PASSWORD
                            // ===========================================

                            TextField(
                              controller: passwordController,
                              obscureText: obscurePassword,
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(
                                  Icons.lock_outline,
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    obscurePassword
                                        ? Icons
                                            .visibility_outlined
                                        : Icons
                                            .visibility_off_outlined,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      obscurePassword =
                                          !obscurePassword;
                                    });
                                  },
                                ),
                              ),
                              onSubmitted: (_) => login(),
                            ),

                            const SizedBox(height: 16),

                            // ===========================================
                            // ERROR
                            // ===========================================

                            if (errorMessage.isNotEmpty)
                              Container(
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.all(10),
                                margin: const EdgeInsets.only(
                                  bottom: 16,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius:
                                      BorderRadius.circular(10),
                                  border: Border.all(
                                    color:
                                        Colors.red.shade200,
                                  ),
                                ),
                                child: Text(
                                  errorMessage,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.red,
                                    fontSize: 13,
                                  ),
                                ),
                              ),

                            // ===========================================
                            // NORMAL LOGIN BUTTON
                            // ===========================================

                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed:
                                    loading ||
                                            biometricLoading
                                        ? null
                                        : login,
                                child: loading
                                    ? const SizedBox(
                                        width: 23,
                                        height: 23,
                                        child:
                                            CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2.5,
                                        ),
                                      )
                                    : const Text(
                                        'LOGIN',
                                      ),
                              ),
                            ),

                            // ===========================================
                            // FINGERPRINT BUTTON
                            // ===========================================

                            if (biometricAvailable &&
                                biometricEnabled) ...[
                              const SizedBox(height: 12),

                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: OutlinedButton.icon(
                                  onPressed:
                                      loading ||
                                              biometricLoading
                                          ? null
                                          : biometricLogin,
                                  icon: biometricLoading
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child:
                                              CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.fingerprint,
                                          size: 30,
                                        ),
                                  label: Text(
                                    biometricLoading
                                        ? 'AUTHENTICATING...'
                                        : 'LOGIN WITH FINGERPRINT',
                                  ),
                                ),
                              ),

                              const SizedBox(height: 4),

                              TextButton(
                                onPressed:
                                    biometricLoading ||
                                            loading
                                        ? null
                                        : disableBiometric,
                                child: const Text(
                                  'Disable fingerprint login',
                                  style: TextStyle(
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],

                            const SizedBox(height: 8),

                            // ===========================================
                            // SIGN UP
                            // ===========================================

                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                const Text(
                                  "Don't have an account? ",
                                  style: TextStyle(
                                    color: Color(0xFF777777),
                                    fontSize: 13,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const SignupPage(),
                                      ),
                                    );
                                  },
                                  child: const Text(
                                    'Sign Up',
                                    style: TextStyle(
                                      fontWeight:
                                          FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 15),

                      // =================================================
                      // FOOTER
                      // =================================================

                      const Text(
                        'Secure • Fast • Simple',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
