import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/pin_service.dart';

Future<bool> ensureSectionUnlocked(
  BuildContext context, {
  required String sectionName,
}) async {
  final pinService = context.read<PinService>();
  final hasPin = await pinService.pin_is_already_set_or_not();

  if (!hasPin) {
    if (!context.mounted) {
      return false;
    }
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PinSetupScreen(sectionName: sectionName),
        fullscreenDialog: true,
      ),
    );
    return created == true;
  }

  if (!context.mounted) {
    return false;
  }
  final unlocked = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => PinEntryScreen(sectionName: sectionName),
      fullscreenDialog: true,
    ),
  );
  return unlocked == true;
}

class PinDots extends StatelessWidget {
  final int length;
  final int filled;
  final Color color;
  const PinDots({
    required this.length,
    required this.filled,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(length, (index) {
        final isFilled = index < filled;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 8),
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isFilled ? color : Colors.transparent,
            border: Border.all(color: color, width: 2),
          ),
        );
      }),
    );
  }
}

class _Keypad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onBiometric;

  const _Keypad({
    required this.onDigit,
    required this.onBackspace,
    this.onBiometric,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget keyButton(String label, {VoidCallback? onTap, Widget? child}) {
      return Expanded(
        child: AspectRatio(
          aspectRatio: 1.4,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Material(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onTap,
                child: Center(
                  child:
                      child ??
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget row(List<Widget> children) =>
        Row(mainAxisAlignment: MainAxisAlignment.center, children: children);
    return Column(
      children: [
        row([
          keyButton('1', onTap: () => onDigit('1')),
          keyButton('2', onTap: () => onDigit('2')),
          keyButton('3', onTap: () => onDigit('3')),
        ]),
        row([
          keyButton('4', onTap: () => onDigit('4')),
          keyButton('5', onTap: () => onDigit('5')),
          keyButton('6', onTap: () => onDigit('6')),
        ]),
        row([
          keyButton('7', onTap: () => onDigit('7')),
          keyButton('8', onTap: () => onDigit('8')),
          keyButton('9', onTap: () => onDigit('9')),
        ]),
        row([
          keyButton(
            '',
            onTap: onBiometric,
            child: Icon(
              Icons.fingerprint_rounded,
              size: 26,
              color: onBiometric != null ? scheme.primary : Colors.transparent,
            ),
          ),
          keyButton('0', onTap: () => onDigit('0')),
          keyButton(
            '',
            onTap: onBackspace,
            child: const Icon(Icons.backspace_outlined, size: 22),
          ),
        ]),
      ],
    );
  }
}

class PinEntryScreen extends StatefulWidget {
  final String sectionName;
  const PinEntryScreen({super.key, required this.sectionName});

  @override
  State<PinEntryScreen> createState() => PinEntryScreenState();
}

class PinEntryScreenState extends State<PinEntryScreen> {
  static const int pinLength = 4;
  String entered = '';
  String? error;
  bool biometricAvailable = false;
  bool checking = false;
  bool biometricAttempted = false;

  @override
  void initState() {
    super.initState();
    checkBiometric();
  }

  Future<void> checkBiometric() async {
    try {
      final pinService = context.read<PinService>();
      final enabled = await pinService.isBiometricEnabled();
      final available = enabled && await pinService.biometricAvailable();

      if (mounted) {
        setState(() => biometricAvailable = available);
        if (available && !biometricAttempted) {
          biometricAttempted = true;
          await Future.delayed(const Duration(milliseconds: 500));
          if (mounted) {
            _tryBiometric();
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking biometric: $e');
    }
  }

  Future<void> _tryBiometric() async {
    if (checking) {
      return;
    }
    setState(() => checking = true);
    try {
      final pinService = context.read<PinService>();
      final ok = await pinService.tryBiometricUnlock();
      if (ok && mounted) {
        Navigator.of(context).pop(true);
      } else if (mounted) {
        setState(() {
          checking = false;
          if (!biometricAttempted) {
            error = 'Biometric failed - use PIN instead';
          }
        });
      }
    } catch (e) {
      debugPrint('Biometric error: $e');
      if (mounted) {
        setState(() {
          checking = false;
          error = 'Biometric unavailable - use PIN';
        });
      }
    }
  }

  void onDigit(String digit) {
    if (entered.length >= pinLength || checking) return;
    setState(() {
      entered += digit;
      error = null;
    });
    if (entered.length == pinLength) _submit();
  }

  // This function removes the last digit.
  void _onBackspace() {
    if (entered.isEmpty) return;
    setState(() => entered = entered.substring(0, entered.length - 1));
  }

  // This function checks the entered PIN.
  Future<void> _submit() async {
    setState(() => checking = true);
    final pinService = context.read<PinService>();
    final ok = await pinService.verifyPin(entered);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        checking = false;
        entered = '';
        error = 'Incorrect PIN, try again';
      });
    }
  }

  Future<void> forgotPin() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset PIN?'),
        content: const Text(
          'This removes the current PIN and biometric. You can set a new one right after, '
          'but this does not recover any data - it just resets the lock.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }
    final pinService = context.read<PinService>();
    await pinService.removePin();
    if (!mounted) {
      return;
    }
    final created = await Navigator.of(context).pushReplacement<bool, void>(
      MaterialPageRoute(
        builder: (_) => PinSetupScreen(sectionName: widget.sectionName),
      ),
    );
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(created == true);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_rounded, size: 42, color: scheme.primary),
                  const SizedBox(height: 12),
                  Text(
                    '${widget.sectionName} is locked',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    biometricAvailable && !biometricAttempted
                        ? 'Use your fingerprint or enter PIN'
                        : 'Enter your PIN to continue',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 24),
                  PinDots(
                    length: pinLength,
                    filled: entered.length,
                    color: error != null ? scheme.error : scheme.primary,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 20,
                    child: Text(
                      error ?? '',
                      style: TextStyle(color: scheme.error, fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _Keypad(
                    onDigit: onDigit,
                    onBackspace: _onBackspace,
                    onBiometric: biometricAvailable ? _tryBiometric : null,
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: forgotPin,
                    child: const Text('Forgot PIN?'),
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

class PinSetupScreen extends StatefulWidget {
  final String sectionName;
  const PinSetupScreen({super.key, required this.sectionName});

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  static const int pinLength = 4;
  String first = '';
  String entered = '';
  bool confirming = false;
  String? error;

  void onDigit(String digit) {
    if (entered.length >= pinLength) {
      return;
    }
    setState(() {
      entered += digit;
      error = null;
    });
    if (entered.length == pinLength) {
      handleComplete();
    }
  }

  void _onBackspace() {
    if (entered.isEmpty) {
      return;
    }
    setState(() => entered = entered.substring(0, entered.length - 1));
  }

  Future<void> handleComplete() async {
    if (!confirming) {
      setState(() {
        first = entered;
        entered = '';
        confirming = true;
      });
      return;
    }

    if (entered == first) {
      final pinService = context.read<PinService>();
      await pinService.setPin(entered);

      final biometricAvailable = await pinService.biometricAvailable();
      bool wantsBiometric = false;
      if (biometricAvailable && mounted) {
        wantsBiometric =
            await showDialog<bool>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: const Text('Use biometric unlock too?'),
                content: const Text(
                  'You can unlock locked sections with your fingerprint or '
                  'face instead of typing the PIN every time.\n\n'
                  'Biometric is more convenient and equally secure.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('Not now'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: const Text('Enable'),
                  ),
                ],
              ),
            ) ??
            false;
      }
      await pinService.setBiometricEnabled(wantsBiometric);

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        entered = '';
        confirming = false;
        first = '';
        error = "PINs didn't match - start again";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shield_outlined, size: 42, color: scheme.primary),
                  const SizedBox(height: 12),
                  Text(
                    confirming
                        ? 'Confirm your PIN'
                        : 'Set a PIN for ${widget.sectionName}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'This PIN will also protect Money, Schedule, and '
                    'Projects together.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 24),
                  PinDots(
                    length: pinLength,
                    filled: entered.length,
                    color: error != null ? scheme.error : scheme.primary,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 20,
                    child: Text(
                      error ?? '',
                      style: TextStyle(color: scheme.error, fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _Keypad(onDigit: onDigit, onBackspace: _onBackspace),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
