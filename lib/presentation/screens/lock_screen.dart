import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class LockScreen extends StatefulWidget {
  final Widget child;

  const LockScreen({
    super.key,
    required this.child,
  });

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with WidgetsBindingObserver {
  final LocalAuthentication _auth = LocalAuthentication();

  bool _isUnlocked = false;
  bool _isAuthenticating = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _authenticate();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      if (mounted && _isUnlocked) {
        setState(() {
          _isUnlocked = false;
          _statusMessage = null;
        });
      }
    } else if (state == AppLifecycleState.resumed) {
      if (mounted && !_isUnlocked && !_isAuthenticating) {
        _authenticate();
      }
    }
  }

  Future<void> _authenticate() async {
    if (_isAuthenticating || _isUnlocked) return;

    setState(() {
      _isAuthenticating = true;
      _statusMessage = null;
    });

    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();

      if (!canCheck && !isSupported) {
        if (mounted) {
          setState(() {
            _isUnlocked = true;
            _isAuthenticating = false;
          });
        }
        return;
      }

      final authenticated = await _auth.authenticate(
        localizedReason: 'قم بتأكيد البصمة لفتح FAZLAKA PRO',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );

      if (!mounted) return;

      setState(() {
        _isAuthenticating = false;
        _isUnlocked = authenticated;
        if (!authenticated) {
          _statusMessage = 'لم يتم التحقق من الهوية. اضغط للمحاولة مرة أخرى.';
        }
      });
    } on PlatformException catch (e) {
      if (!mounted) return;

      // في حال عدم تسجيل بصمة أو قفل أمان على الجهاز، نسمح بالدخول لتجنب الحجب
      if (e.code == 'NotAvailable' ||
          e.code == 'NotEnrolled' ||
          e.code == 'PasscodeNotSet') {
        setState(() {
          _isAuthenticating = false;
          _isUnlocked = true;
        });
        return;
      }

      setState(() {
        _isAuthenticating = false;
        _statusMessage = 'تعذر تشغيل التحقق (${e.message ?? e.code}).';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isAuthenticating = false;
        _statusMessage = 'حدث خطأ أثناء التحقق، أعد المحاولة.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isUnlocked) {
      return widget.child;
    }

    final colorScheme = Theme.of(context).colorScheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.fingerprint,
                      size: 48,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'FAZLAKA PRO',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'التطبيق مقفل — أكّد البصمة للمتابعة',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  if (_statusMessage != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _statusMessage!,
                      style: TextStyle(color: colorScheme.error),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: _isAuthenticating ? null : _authenticate,
                      icon: _isAuthenticating
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.lock_open),
                      label: Text(
                        _isAuthenticating ? 'جاري التحقق...' : 'فتح بالبصمة',
                      ),
                    ),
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
