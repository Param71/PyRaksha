import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/theme_service.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/transitions/smooth_page_route.dart';
import '../../../../main.dart';
import '../../../../core/widgets/pyraksha_logo.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with SingleTickerProviderStateMixin {
  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _isLoading = false;
  String _selectedRole = 'user';

  late AnimationController _radarController;

  // Controllers (Empty and clean by default)
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _loginIdentifierController = TextEditingController();

  // Username validation state
  String? _usernameStatus;
  bool _isCheckingUsername = false;


  void initState() {
    super.initState();
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _radarController.dispose();
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _loginIdentifierController.dispose();
    super.dispose();
  }

  void _onUsernameChanged(String val) async {
    if (val.trim().length < 3) {
      setState(() => _usernameStatus = null);
      return;
    }

    setState(() => _isCheckingUsername = true);
    
    try {
      final isAvailable = await AuthService().checkUsernameAvailable(val.trim());
      if (mounted) {
        setState(() {
          _isCheckingUsername = false;
          _usernameStatus = isAvailable ? '✓ Available' : 'Taken, choose another';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCheckingUsername = false;
          _usernameStatus = 'Cannot connect to server';
        });
      }
    }
  }

  Future<void> _handleSignupSubmit() async {
    final name = _nameController.text.trim();
    final username = _usernameController.text.trim();

    if (name.isEmpty) {
      _showError('Please enter your full name.');
      return;
    }
    if (username.isEmpty) {
      _showError('Please choose a username.');
      return;
    }

    setState(() => _isLoading = true);

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showError('Please enter your email address and password.');
      setState(() => _isLoading = false);
      return;
    }

    final validation = AuthService.validatePassword(password);
    if (!validation.isValid) {
      _showError(validation.errorMessage ?? 'Password must meet all security criteria.');
      setState(() => _isLoading = false);
      return;
    }

    final success = await AuthService().signUpWithEmail(
      name: name,
      username: username,
      email: email,
      phone: _phoneController.text.trim(),
      password: password,
      accountRole: _selectedRole,
    );

      setState(() => _isLoading = false);

      if (success && mounted) {
        setState(() {
          _isSignUp = false; // Switch to Login view
          _loginIdentifierController.text = email;
          _passwordController.clear();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AuthService().emailConfirmationPending
                  ? 'Check your email to confirm the account. If you already have an account, sign in instead.'
                  : 'Your account is ready. You can now sign in.',
              style: GoogleFonts.urbanist(fontWeight: FontWeight.w700),
            ),
            backgroundColor: const Color(0xFF2E7D32),
            duration: const Duration(seconds: 4),
          ),
        );
      }
  }

  Future<void> _handleLoginSubmit() async {
    final identifier = _loginIdentifierController.text.trim();
    final password = _passwordController.text.trim();

    if (identifier.isEmpty) {
      _showError('Please enter your email address.');
      return;
    }

    if (password.isEmpty) {
      _showError('Please enter your password to sign in.');
      return;
    }

    setState(() => _isLoading = true);

    // Direct password & credential authentication (covers Supabase Cloud & Local Registry)
    final success = await AuthService().signInWithPassword(
      usernameOrEmail: identifier,
      password: password,
    );

    if (mounted) {
      setState(() => _isLoading = false);
    }

    if (success && mounted) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        Navigator.of(context).pushReplacement(
          SmoothPageRoute(page: const MainNavigationShell()),
        );
      }
    } else if (mounted) {
      _showError(AuthService().lastError ?? 'Invalid email or password.');
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    final success = await AuthService().signInWithGoogle();
    if (mounted) {
      setState(() => _isLoading = false);
    }
    if (success && mounted) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        Navigator.of(context).pushReplacement(
          SmoothPageRoute(page: const MainNavigationShell()),
        );
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
        backgroundColor: const Color(0xFFD32F2F),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = ThemeService().palette;

    return Scaffold(
      backgroundColor: palette.bgPrimary,
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              color: palette.bgPrimary,
            ),
          ),
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _radarController,
              builder: (context, child) {
                return CustomPaint(
                  painter: _BackgroundDoodlePainter(
                    color: palette.primaryAccent,
                    radarProgress: _radarController.value,
                  ),
                );
              },
            ),
          ),
          SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // LOGO & BRANDING
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: palette.primaryAccent.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: PyRakshaLogo(size: 64, color: palette.primaryAccent),
                ),
                const SizedBox(height: 16),
                Text(
                  'PyRaksha',
                  style: GoogleFonts.urbanist(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: palette.textTitle,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Advanced Women\'s Safety & Guardian Network',
                  style: GoogleFonts.urbanist(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: palette.textMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),

                // FORM CARD
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: palette.surfaceCard,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [palette.cardShadow],
                    border: Border.all(color: palette.cardBorder, width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row: "Sign In" / "Register" + Social Logins
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            _isSignUp ? 'Secure Registration' : 'Secure Login',
                            style: GoogleFonts.urbanist(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: palette.textTitle,
                              letterSpacing: -0.5,
                            ),
                          ),
                          Row(
                            children: [
                              _buildSocialButton(
                                icon: Icons.g_mobiledata_rounded,
                                iconSize: 28,
                                onTap: _handleGoogleSignIn,
                              ),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      if (_isSignUp) ...[

                        Text('Guardian access is granted only after an invitation is accepted.', style: GoogleFonts.urbanist(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.textMuted)),
                        const SizedBox(height: 16),

                        // Full Name
                        Text('Full Name', style: GoogleFonts.urbanist(fontSize: 12.5, fontWeight: FontWeight.w800, color: palette.textMuted)),
                        const SizedBox(height: 5),
                        _buildTextField(controller: _nameController, hint: 'Put your Full Name here', icon: Icons.person_outline_rounded),
                        const SizedBox(height: 12),

                        // Username with live check
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Username', style: GoogleFonts.urbanist(fontSize: 12.5, fontWeight: FontWeight.w800, color: palette.textMuted)),
                            if (_isCheckingUsername)
                              Text('Checking...', style: GoogleFonts.urbanist(fontSize: 11, fontWeight: FontWeight.w700, color: palette.textMuted))
                            else if (_usernameStatus != null)
                              Text(
                                _usernameStatus!,
                                style: GoogleFonts.urbanist(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: _usernameStatus!.startsWith('✓') ? AppTheme.neonTeal : AppTheme.crimsonAlert,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        _buildTextField(
                          controller: _usernameController,
                          hint: 'Put your Username here',
                          icon: Icons.alternate_email_rounded,
                          onChanged: _onUsernameChanged,
                        ),
                        const SizedBox(height: 12),

                        // Role Selection
                        Text('Account Type', style: GoogleFonts.urbanist(fontSize: 12.5, fontWeight: FontWeight.w800, color: palette.textMuted)),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Expanded(child: _buildRoleChip('User', 'user', Icons.person_rounded)),
                            const SizedBox(width: 12),
                            Expanded(child: _buildRoleChip('Guardian', 'guardian', Icons.shield_rounded)),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Email Path Fields
                        Text('Email Address', style: GoogleFonts.urbanist(fontSize: 12.5, fontWeight: FontWeight.w800, color: palette.textMuted)),
                        const SizedBox(height: 5),
                        _buildTextField(
                          controller: _emailController,
                          hint: 'Put your Email Address here',
                          icon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 12),
                        Text('Password', style: GoogleFonts.urbanist(fontSize: 12.5, fontWeight: FontWeight.w800, color: palette.textMuted)),
                        const SizedBox(height: 5),
                        _buildTextField(
                          controller: _passwordController,
                          hint: 'Create a strong password',
                          icon: Icons.lock_outline_rounded,
                          isPassword: true,
                          isObscured: _obscurePassword,
                          onChanged: (val) => setState(() {}),
                          onTogglePassword: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                        _buildPasswordRequirementsBadge(_passwordController.text),
                      ] else ...[
                        // SIGN IN (LOGIN) FLOW
                        Text('Email address', style: GoogleFonts.urbanist(fontSize: 12.5, fontWeight: FontWeight.w800, color: palette.textMuted)),
                        const SizedBox(height: 5),
                        _buildTextField(
                          controller: _loginIdentifierController,
                          hint: 'you@example.com',
                          icon: Icons.person_rounded,
                        ),
                        const SizedBox(height: 14),

                        Text('Password', style: GoogleFonts.urbanist(fontSize: 12.5, fontWeight: FontWeight.w800, color: palette.textMuted)),
                        const SizedBox(height: 5),
                        _buildTextField(
                          controller: _passwordController,
                          hint: 'Enter your password',
                          icon: Icons.lock_outline_rounded,
                          isPassword: true,
                          isObscured: _obscurePassword,
                          onTogglePassword: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),

                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: GestureDetector(
                            onTap: () async {
                              final email = _loginIdentifierController.text.trim();
                              if (email.isEmpty || !email.contains('@')) {
                                _showError('Enter your email address above to reset your password.');
                                return;
                              }
                              await AuthService().sendPasswordReset(email);
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('If that email has an account, a password-reset link has been sent.', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
                                  backgroundColor: AppTheme.primaryPink(context),
                                ),
                              );
                            },
                            child: Text(
                              'Forgot password',
                              style: GoogleFonts.urbanist(fontSize: 12.5, fontWeight: FontWeight.w800, color: palette.primaryAccent),
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),

                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : (_isSignUp ? _handleSignupSubmit : _handleLoginSubmit),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: palette.primaryAccent,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shadowColor: palette.primaryAccent.withValues(alpha: 0.4),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2.5, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
                                )
                              : Text(
                                  _isSignUp
                                      ? 'Register & Continue'
                                      : 'Sign In',
                                  style: GoogleFonts.urbanist(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 0.2),
                                ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Bottom Toggle
                      Center(
                        child: GestureDetector(
                          onTap: () => setState(() => _isSignUp = !_isSignUp),
                          child: RichText(
                            text: TextSpan(
                              text: _isSignUp ? 'Already have an account? ' : "Don't have an account? ",
                              style: GoogleFonts.urbanist(color: palette.textMuted, fontSize: 13, fontWeight: FontWeight.w700),
                              children: [
                                TextSpan(
                                  text: _isSignUp ? 'Sign In' : 'Register',
                                  style: GoogleFonts.urbanist(color: palette.primaryAccent, fontWeight: FontWeight.w900),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isPassword = false,
    bool isObscured = false,
    VoidCallback? onTogglePassword,
    ValueChanged<String>? onChanged,
    TextInputType keyboardType = TextInputType.text,
  }) {
    final palette = ThemeService().palette;

    return Container(
      decoration: BoxDecoration(
        color: palette.bgPrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPassword ? palette.primaryAccent.withValues(alpha: 0.45) : palette.cardBorder,
          width: 1.2,
        ),
      ),
      child: TextField(
        controller: controller,
        obscureText: isObscured,
        keyboardType: keyboardType,
        onChanged: onChanged,
        style: GoogleFonts.urbanist(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: palette.textBody,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.urbanist(
            fontSize: 15,
            color: palette.textMuted.withValues(alpha: 0.5),
            fontWeight: FontWeight.w600,
          ),
          prefixIcon: Icon(icon, color: palette.textMuted, size: 20),
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(isObscured ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: palette.textMuted, size: 20),
                  onPressed: onTogglePassword,
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  Widget _buildRoleChip(String label, String roleValue, IconData icon) {
    final palette = ThemeService().palette;
    final isSelected = _selectedRole == roleValue;
    return GestureDetector(
      onTap: () => setState(() => _selectedRole = roleValue),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? palette.primaryAccent.withValues(alpha: 0.1) : palette.bgPrimary,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? palette.primaryAccent : palette.cardBorder,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: isSelected ? palette.primaryAccent : palette.textMuted),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.urbanist(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? palette.primaryAccent : palette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSocialButton({required IconData icon, required double iconSize, required VoidCallback onTap}) {
    final palette = ThemeService().palette;
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(left: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: palette.bgPrimary,
          border: Border.all(color: palette.cardBorder),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, size: iconSize, color: palette.textTitle),
      ),
    );
  }

  Widget _buildPasswordRequirementsBadge(String password) {
    final res = AuthService.validatePassword(password);
    final palette = ThemeService().palette;

    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 2),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: res.isValid ? const Color(0xFF2E7D32).withValues(alpha: 0.08) : palette.bgPrimary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: res.isValid ? const Color(0xFF2E7D32) : palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                res.isValid ? Icons.verified_user_rounded : Icons.shield_outlined,
                color: res.isValid ? const Color(0xFF2E7D32) : palette.textMuted,
                size: 16,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  res.isValid
                      ? 'Strong Password! You are ready to go.'
                      : 'Password Security Rules:',
                  style: GoogleFonts.urbanist(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: res.isValid ? const Color(0xFF2E7D32) : palette.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              _buildRequirementItem('6+ Chars', res.hasMinLength),
              _buildRequirementItem('1 Uppercase', res.hasUppercase),
              _buildRequirementItem('1 Lowercase', res.hasLowercase),
              _buildRequirementItem('1 Number', res.hasNumber),
              _buildRequirementItem('1 Symbol', res.hasSymbol),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRequirementItem(String label, bool isMet) {
    final palette = ThemeService().palette;
    
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isMet ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
          size: 12,
          color: isMet ? const Color(0xFF2E7D32) : palette.textMuted.withValues(alpha: 0.5),
        ),
        const SizedBox(width: 3),
        Text(
          label,
          style: GoogleFonts.urbanist(
            fontSize: 10.5,
            fontWeight: isMet ? FontWeight.w800 : FontWeight.w600,
            color: isMet ? const Color(0xFF2E7D32) : palette.textMuted,
          ),
        ),
      ],
    );
  }
}

class _BackgroundDoodlePainter extends CustomPainter {
  final Color color;
  final double radarProgress; // Added for animation

  _BackgroundDoodlePainter({required this.color, this.radarProgress = 0.0});

  @override
  void paint(Canvas canvas, Size size) {
    // Base faint color for most doodles
    final baseColor = color.withValues(alpha: 0.08);
    final paint = Paint()
      ..color = baseColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // 1. TOP RIGHT RADAR (Animated and 30% Darker -> higher alpha)
    final topRadarBaseColor = color.withValues(alpha: 0.15);
    final topRadarPaint = Paint()
      ..color = topRadarBaseColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    final topCenter = Offset(size.width, 0);
    // Draw 3 expanding circles based on radarProgress (0.0 to 1.0)
    for (int i = 0; i < 3; i++) {
      // Offset progress for each circle so they ripple
      double rawProgress = (radarProgress + (i * 0.33)) % 1.0;
      double radius = 50 + (rawProgress * 200); // Expands from 50 to 250
      
      // Fade out as it expands
      double fade = 1.0 - rawProgress;
      topRadarPaint.color = color.withValues(alpha: 0.15 * fade);
      
      canvas.drawArc(Rect.fromCircle(center: topCenter, radius: radius), 0, 3.14, false, topRadarPaint);
    }

    // 2. BOTTOM LEFT RADAR (Animated, pointing up)
    final bottomLeftPaint = Paint()
      ..color = baseColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
      
    final bottomCenter = Offset(0, size.height);
    for (int i = 0; i < 3; i++) {
      double rawProgress = (radarProgress + (i * 0.33)) % 1.0;
      double radius = 50 + (rawProgress * 200);
      
      double fade = 1.0 - rawProgress;
      bottomLeftPaint.color = color.withValues(alpha: 0.08 * fade);
      
      // Draw arcs pointing up and right from bottom-left corner
      // -pi/2 to 0 is the top-right quadrant from the corner
      canvas.drawArc(Rect.fromCircle(center: bottomCenter, radius: radius), -1.57, 1.57, false, bottomLeftPaint);
    }

    // Crosses / Plus marks (safety)
    _drawCross(canvas, Offset(40, size.height * 0.2), paint);
    _drawCross(canvas, Offset(size.width - 50, size.height * 0.4), paint);
    _drawCross(canvas, Offset(80, size.height * 0.7), paint);
    _drawCross(canvas, Offset(size.width - 90, size.height * 0.85), paint);

    // Scattered dots
    final fillPaint = Paint()..color = baseColor..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(60, size.height * 0.35), 4, fillPaint);
    canvas.drawCircle(Offset(size.width - 40, size.height * 0.6), 6, fillPaint);
    canvas.drawCircle(Offset(100, size.height * 0.9), 3, fillPaint);
    canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.1), 5, fillPaint);

    // Flowing wave curve at bottom
    final path = Path();
    path.moveTo(0, size.height * 0.8);
    path.quadraticBezierTo(size.width * 0.25, size.height * 0.75, size.width * 0.5, size.height * 0.85);
    path.quadraticBezierTo(size.width * 0.75, size.height * 0.95, size.width, size.height * 0.9);
    canvas.drawPath(path, paint);
  }

  void _drawCross(Canvas canvas, Offset center, Paint paint) {
    canvas.drawLine(Offset(center.dx - 8, center.dy), Offset(center.dx + 8, center.dy), paint);
    canvas.drawLine(Offset(center.dx, center.dy - 8), Offset(center.dx, center.dy + 8), paint);
  }

  @override
  bool shouldRepaint(covariant _BackgroundDoodlePainter oldDelegate) {
    return oldDelegate.radarProgress != radarProgress || oldDelegate.color != color;
  }
}
