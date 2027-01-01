import 'package:app/core/services/storage_service.dart';
import 'package:app/core/services/sync_manager.dart';
import 'package:flutter/material.dart';

class AuthScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final bool allowSkip;
  final Future<void> Function()? onAuthSuccess;
  final Future<void> Function()? onSkip;

  const AuthScreen({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
    this.allowSkip = false,
    this.onAuthSuccess,
    this.onSkip,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final resetEmailController = TextEditingController();

  bool isCreateAccount = false;
  bool isLoading = false;

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    resetEmailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = formKey.currentState?.validate() ?? false;
    if (!valid || isLoading) {
      return;
    }
    setState(() => isLoading = true);
    bool success = false;
    if (isCreateAccount) {
      success = await SyncManager.createUserWithEmailAndPassword(
        emailController.text,
        passwordController.text,
        name: nameController.text,
        phoneNumber: phoneController.text,
      );
    } else {
      success = await SyncManager.signInWithEmailAndPassword(
        emailController.text,
        passwordController.text,
      );
    }
    if (success) {
      await StorageService.syncAllBoxes();
      if (widget.onAuthSuccess != null) {
        await widget.onAuthSuccess!();
      }
    }

    if (!mounted) {
      return;
    }
    setState(() => isLoading = false);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isCreateAccount
                ? 'Account created and data sync started.'
                : 'Login successful. Data sync started.',
          ),
        ),
      );
      if (widget.onAuthSuccess == null && mounted) {
        Navigator.of(context).maybePop(true);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Authentication failed. Check credentials or Firebase setup, then try again.',
          ),
        ),
      );
    }
  }

  Future<void> _openForgotPasswordDialog() async {
    resetEmailController.text = emailController.text.trim();
    final dialogFormKey = GlobalKey<FormState>();

    final email = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Reset your password'),
          content: Form(
            key: dialogFormKey,
            child: TextFormField(
              controller: resetEmailController,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) return 'Email is required';
                if (!trimmed.contains('@') || !trimmed.contains('.')) {
                  return 'Enter a valid email';
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (dialogFormKey.currentState?.validate() ?? false) {
                  Navigator.pop(
                    dialogContext,
                    resetEmailController.text.trim(),
                  );
                }
              },
              child: const Text('Send reset link'),
            ),
          ],
        );
      },
    );

    if (email == null || email.isEmpty || !mounted) return;

    setState(() => isLoading = true);
    final sent = await SyncManager.sendPasswordResetEmail(email);
    if (!mounted) return;
    setState(() => isLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          sent
              ? 'If an account exists for $email, a reset link has been sent.'
              : 'Could not send the reset email. Check the address and try again.',
        ),
      ),
    );
  }

  Future<void> _skipForNow() async {
    if (widget.onSkip != null) {
      await widget.onSkip!();
      return;
    }
    if (!mounted) return;
    Navigator.of(context).maybePop(false);
  }

  ThemeMode _nextThemeMode() {
    return widget.themeMode == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isCreateAccount ? 'Create Account' : 'Login'),
        actions: [
          IconButton(
            tooltip: 'Switch Theme',
            onPressed: () => widget.onThemeModeChanged(_nextThemeMode()),
            icon: Icon(
              widget.themeMode == ThemeMode.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isCreateAccount
                            ? 'Create your MyVault account'
                            : 'Login to MyVault',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      if (isCreateAccount) ...[
                        TextFormField(
                          controller: nameController,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (value) {
                            if (!isCreateAccount) return null;
                            if (value == null || value.trim().isEmpty) {
                              return 'Name is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: phoneController,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Phone Number',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                          validator: (value) {
                            if (!isCreateAccount) return null;
                            if (value == null || value.trim().isEmpty) {
                              return 'Phone number is required';
                            }
                            if (value.trim().length < 8) {
                              return 'Phone number looks too short';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (value) {
                          final email = value?.trim() ?? '';
                          if (email.isEmpty) return 'Email is required';
                          if (!email.contains('@') || !email.contains('.')) {
                            return 'Enter a valid email';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: passwordController,
                        obscureText: true,
                        textInputAction: isCreateAccount
                            ? TextInputAction.next
                            : TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Password is required';
                          }
                          if (value.length < 6) {
                            return 'Password must be at least 6 characters';
                          }
                          return null;
                        },
                      ),
                      if (!isCreateAccount) ...[
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: isLoading
                                ? null
                                : _openForgotPasswordDialog,
                            child: const Text('Forgot password?'),
                          ),
                        ),
                      ],
                      if (isCreateAccount) ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: confirmPasswordController,
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: 'Confirm Password',
                            prefixIcon: Icon(Icons.lock_reset_outlined),
                          ),
                          validator: (value) {
                            if (!isCreateAccount) return null;
                            if (value == null || value.isEmpty) {
                              return 'Please confirm your password';
                            }
                            if (value != passwordController.text) {
                              return 'Passwords do not match';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: isLoading ? null : _submit,
                        child: isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                isCreateAccount ? 'Create Account' : 'Login',
                              ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: isLoading
                            ? null
                            : () {
                                setState(() {
                                  isCreateAccount = !isCreateAccount;
                                });
                              },
                        child: Text(
                          isCreateAccount
                              ? 'Already have an account? Login'
                              : 'New user? Create account',
                        ),
                      ),
                      if (widget.allowSkip) ...[
                        const SizedBox(height: 2),
                        TextButton.icon(
                          onPressed: isLoading ? null : _skipForNow,
                          icon: const Icon(Icons.skip_next_rounded),
                          label: const Text('Use without account (Skip)'),
                        ),
                      ],
                    ],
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
