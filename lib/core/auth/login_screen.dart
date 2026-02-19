/// Login and registration screen
/// 
/// This screen provides authentication functionality including
/// sign in, registration, and password reset capabilities.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../presentation/providers/auth_providers.dart';
import '../theme/app_theme.dart';

/// Login screen with sign in and registration functionality
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with TickerProviderStateMixin {
  final _signInFormKey = GlobalKey<FormState>();
  final _registerFormKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _displayNameController = TextEditingController();
  
  late TabController _tabController;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) {
        setState(() {}); // Trigger rebuild when tab changes
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.xxl),
              
              // App branding
              _buildBranding(theme),
              
              const SizedBox(height: AppSpacing.xxl),
              
              // Auth form
              _buildAuthForm(theme),
              
              const SizedBox(height: AppSpacing.lg),
              
              // Additional options
              _buildAdditionalOptions(theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBranding(ThemeData theme) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.psychology,
            size: 64,
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
        
        const SizedBox(height: AppSpacing.lg),
        
        Text(
          'AkılAl',
          style: theme.textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
        
        const SizedBox(height: AppSpacing.sm),
        
        Text(
          'AI destekli karar verme asistanı',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildAuthForm(ThemeData theme) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            // Tab bar
            TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Giriş Yap'),
                Tab(text: 'Kayıt Ol'),
              ],
            ),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Tab content with adaptive height
            AnimatedBuilder(
              animation: _tabController,
              builder: (context, child) {
                return SizedBox(
                  height: _tabController.index == 0 ? 280 : 350, // Different heights for each tab
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildSignInForm(),
                      _buildRegisterForm(),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSignInForm() {
    return Form(
      key: _signInFormKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Email field
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'E-posta',
              prefixIcon: Icon(Icons.email_outlined),
              isDense: true,
            ),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            enabled: !_isLoading,
            validator: _validateEmail,
          ),
          
          const SizedBox(height: AppSpacing.sm),
          
          // Password field
          TextFormField(
            controller: _passwordController,
            decoration: InputDecoration(
              labelText: 'Şifre',
              prefixIcon: const Icon(Icons.lock_outlined),
              isDense: true,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility : Icons.visibility_off,
                ),
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
              ),
            ),
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            enabled: !_isLoading,
            validator: _validatePassword,
            onFieldSubmitted: (_) => _signIn(),
          ),
          
          const SizedBox(height: AppSpacing.md),
          
          // Sign in button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _signIn,
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Giriş Yap'),
            ),
          ),
          
          const SizedBox(height: AppSpacing.sm),
          
          // Forgot password
          TextButton(
            onPressed: _isLoading ? null : _showForgotPasswordDialog,
            child: const Text('Şifremi Unuttum?'),
          ),
        ],
      ),
    );
  }

  Widget _buildRegisterForm() {
    return Form(
      key: _registerFormKey, // Register form için ayrı key
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Display name field
          TextFormField(
            controller: _displayNameController,
            decoration: const InputDecoration(
              labelText: 'Ad Soyad (İsteğe Bağlı)',
              prefixIcon: Icon(Icons.person_outlined),
              isDense: true,
            ),
            textInputAction: TextInputAction.next,
            enabled: !_isLoading,
            textCapitalization: TextCapitalization.words,
          ),
          
          const SizedBox(height: AppSpacing.sm),
          
          // Email field
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'E-posta',
              prefixIcon: Icon(Icons.email_outlined),
              isDense: true,
            ),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            enabled: !_isLoading,
            validator: _validateEmail,
          ),
          
          const SizedBox(height: AppSpacing.sm),
          
          // Password field
          TextFormField(
            controller: _passwordController,
            decoration: InputDecoration(
              labelText: 'Şifre',
              prefixIcon: const Icon(Icons.lock_outlined),
              isDense: true,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility : Icons.visibility_off,
                ),
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
              ),
            ),
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            enabled: !_isLoading,
            validator: _validatePasswordForRegistration,
          ),
          
          const SizedBox(height: AppSpacing.sm),
          
          // Confirm password field
          TextFormField(
            controller: _confirmPasswordController,
            decoration: InputDecoration(
              labelText: 'Şifre Tekrarı',
              prefixIcon: const Icon(Icons.lock_outlined),
              isDense: true,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirmPassword ? Icons.visibility : Icons.visibility_off,
                ),
                onPressed: () {
                  setState(() {
                    _obscureConfirmPassword = !_obscureConfirmPassword;
                  });
                },
              ),
            ),
            obscureText: _obscureConfirmPassword,
            textInputAction: TextInputAction.done,
            enabled: !_isLoading,
            validator: _validateConfirmPassword,
            onFieldSubmitted: (_) => _register(),
          ),
          
          const SizedBox(height: AppSpacing.md),
          
          // Register button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _register,
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Kayıt Ol'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdditionalOptions(ThemeData theme) {
    return Column(
      children: [
        Text(
          'Devam ederek Hizmet Şartlarımızı ve Gizlilik Politikamızı kabul etmiş olursunuz',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'E-posta adresi gereklidir';
    }
    
    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Geçerli bir e-posta adresi giriniz';
    }
    
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Şifre gereklidir';
    }
    
    if (value.length < 6) {
      return 'Şifre en az 6 karakter olmalıdır';
    }
    
    return null;
  }

  String? _validatePasswordForRegistration(String? value) {
    if (value == null || value.isEmpty) {
      return 'Şifre gereklidir';
    }
    
    if (value.length < 8) {
      return 'Şifre en az 8 karakter olmalıdır';
    }
    
    if (!RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)').hasMatch(value)) {
      return 'Şifre büyük harf, küçük harf ve rakam içermelidir';
    }
    
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Şifre tekrarını giriniz';
    }
    
    if (value != _passwordController.text) {
      return 'Şifreler eşleşmiyor';
    }
    
    return null;
  }

  Future<void> _signIn() async {
    if (!_signInFormKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);

    try {
      final authActions = ref.read(authActionsProvider);
      await authActions.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar('Giriş başarısız: ${_getErrorMessage(e)}');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _register() async {
    if (!_registerFormKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);

    try {
      print('DEBUG: Starting registration process...');
      print('DEBUG: Email: ${_emailController.text.trim()}');
      print('DEBUG: Display Name: ${_displayNameController.text.trim()}');
      
      final authActions = ref.read(authActionsProvider);
      final user = await authActions.registerWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        displayName: _displayNameController.text.trim().isEmpty 
            ? null 
            : _displayNameController.text.trim(),
      );
      
      print('DEBUG: Registration successful! User ID: ${user.id}');
      
      if (mounted) {
        _showSuccessSnackBar('Kayıt başarılı! Hoş geldiniz ${user.displayName ?? user.email}');
      }
    } catch (e) {
      print('DEBUG: Registration failed with error: $e');
      if (mounted) {
        _showErrorSnackBar('Kayıt başarısız: ${_getErrorMessage(e)}');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showForgotPasswordDialog() {
    final emailController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Şifre Sıfırla'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'E-posta adresinizi girin, size şifre sıfırlama bağlantısı gönderelim.',
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: emailController,
              decoration: const InputDecoration(
                labelText: 'E-posta',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final email = emailController.text.trim();
              if (email.isEmpty) return;
              
              try {
                final authActions = ref.read(authActionsProvider);
                await authActions.sendPasswordResetEmail(email);
                
                if (mounted) {
                  Navigator.of(context).pop();
                  _showSuccessSnackBar('Şifre sıfırlama e-postası gönderildi');
                }
              } catch (e) {
                if (mounted) {
                  _showErrorSnackBar('Şifre sıfırlama e-postası gönderilemedi: ${_getErrorMessage(e)}');
                }
              }
            },
            child: const Text('Sıfırlama E-postası Gönder'),
          ),
        ],
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _getErrorMessage(dynamic error) {
    final errorString = error.toString().toLowerCase();
    
    if (errorString.contains('user-not-found')) {
      return 'Bu e-posta adresiyle kayıtlı hesap bulunamadı';
    } else if (errorString.contains('wrong-password')) {
      return 'Hatalı şifre';
    } else if (errorString.contains('email-already-in-use')) {
      return 'Bu e-posta adresiyle zaten bir hesap mevcut';
    } else if (errorString.contains('weak-password')) {
      return 'Şifre çok zayıf';
    } else if (errorString.contains('invalid-email')) {
      return 'Geçersiz e-posta adresi';
    } else if (errorString.contains('too-many-requests')) {
      return 'Çok fazla başarısız deneme. Lütfen daha sonra tekrar deneyin';
    } else if (errorString.contains('network')) {
      return 'Ağ hatası. Lütfen bağlantınızı kontrol edin';
    } else {
      return 'Beklenmeyen bir hata oluştu';
    }
  }
}