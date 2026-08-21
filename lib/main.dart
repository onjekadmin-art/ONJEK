import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'core/models/user_model.dart';
import 'core/network/api_client.dart';
import 'core/storage/token_storage.dart';

void main() {
  runApp(const OnjekApp());
}

class OnjekApp extends StatelessWidget {
  const OnjekApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ONJEK',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7F8),
        colorSchemeSeed: const Color(0xFF176B3A),
      ),
      home: const SplashPage(),
    );
  }
}

/* ============================================================
   SPLASH + AUTO LOGIN
============================================================ */

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  final TokenStorage _tokenStorage = TokenStorage();
  final ApiClient _apiClient = ApiClient();

  @override
  void initState() {
    super.initState();
    _checkAutoLogin();
  }

  Future<void> _checkAutoLogin() async {
    await Future.delayed(
      const Duration(milliseconds: 800),
    );

    try {
      final token = await _tokenStorage.getToken();

      if (token == null || token.isEmpty) {
        _goToLogin();
        return;
      }

      await _apiClient.getMe();

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const DashboardPage(),
        ),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await _tokenStorage.deleteToken();
      }

      _goToLogin();
    } catch (_) {
      _goToLogin();
    }
  }

  void _goToLogin() {
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => const LoginPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F8),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _logo(),

            const SizedBox(height: 22),

            const Text(
              'ONJEK',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Mobility Ecosystem',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF7B857E),
              ),
            ),

            const SizedBox(height: 28),

            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Color(0xFF176B3A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _logo() {
    return Container(
      width: 86,
      height: 86,
      decoration: BoxDecoration(
        color: const Color(0xFF176B3A),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .12),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Icon(
        Icons.two_wheeler_rounded,
        color: Colors.white,
        size: 48,
      ),
    );
  }
}

/* ============================================================
   LOGIN
============================================================ */

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _loginController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  final ApiClient _apiClient = ApiClient();
  final TokenStorage _tokenStorage = TokenStorage();

  bool _loading = false;
  bool _obscurePassword = true;
  bool _rememberMe = true;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    try {
      final remember =
          await _tokenStorage.getRememberMe();

      if (!remember) return;

      final savedLogin =
          await _tokenStorage.getSavedLogin();

      final savedPassword =
          await _tokenStorage.getSavedPassword();

      if (!mounted) return;

      _loginController.text =
          savedLogin ?? '';

      _passwordController.text =
          savedPassword ?? '';

      setState(() {
        _rememberMe = true;
      });
    } catch (e) {
      debugPrint(
        'Gagal membaca kredensial tersimpan: $e',
      );
    }
  }
  Future<void> _login() async {
    final login = _loginController.text.trim();
    final password = _passwordController.text;

    if (login.isEmpty || password.isEmpty) {
      _showMessage(
        'Email atau Username dan password wajib diisi.',
      );
      return;
    }

    setState(() {
      _loading = true;
    });

    try {
      final response = await _apiClient.login(
        login: login,
        password: password,
      );

      final data = response.data;

      if (!mounted) return;

      if (data is Map<String, dynamic> &&
          data['success'] == true) {

        if (_rememberMe) {
          await _tokenStorage.saveCredentials(
            login: login,
            password: password,
          );
        } else {
          await _tokenStorage.deleteCredentials();
        }

        if (!mounted) return;

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const DashboardPage(),
          ),
        );
      } else {
        debugPrint('LOGIN RESPONSE: ');
        _showMessage(
          data is Map
              ? data['message']?.toString() ?? 'Login gagal.'
              : 'Login gagal.',
        );
      }
    } on DioException catch (e) {
      debugPrint('========== LOGIN DIO ERROR ==========');
      debugPrint('TYPE     : ${e.type}');
      debugPrint('MESSAGE  : ${e.message}');
      debugPrint('ERROR    : ${e.error}');
      debugPrint('URI      : ${e.requestOptions.uri}');
      debugPrint('METHOD   : ${e.requestOptions.method}');
      debugPrint('STATUS   : ${e.response?.statusCode}');
      debugPrint('RESPONSE : ${e.response?.data}');
      debugPrint('======================================');

      if (!mounted) return;

      final data = e.response?.data;
      String message = 'Tidak dapat terhubung ke server.';

      if (data is Map && data['message'] != null) {
        message = data['message'].toString();
      }

      _showMessage(message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Terjadi kesalahan saat login.');
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  void _showPolicy({
    required String title,
    required String body,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF102018),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  body,
                  style: const TextStyle(
                    height: 1.55,
                    fontSize: 13,
                    color: Color(0xFF68736D),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _forgotPassword() {
    _showMessage('Fitur lupa password akan segera tersedia.');
  }

  void _register() {
    _showMessage('Pendaftaran akun akan segera tersedia.');
  }

  @override
  void dispose() {
    _loginController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF004F31),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final screenWidth = constraints.maxWidth;

            /*
             * ARTWORK ASLI 1024 x 1536
             * Rasio = 2 : 3
             *
             * Tinggi mengikuti lebar layar.
             * Jadi artwork tidak dipaksa masuk ke
             * kotak pendek dan tidak di-crop.
             */
            final artworkHeight = screenWidth * 1.5;

            const footerHeight = 42.0;

            return Stack(
              children: [
                /*
                 * =====================================================
                 * FULL ARTWORK
                 * =====================================================
                 */
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: artworkHeight,
                  child: Image.asset(
                    'assets/images/onjek_login_hero.png',
                    width: screenWidth,
                    height: artworkHeight,
                    fit: BoxFit.contain,
                    alignment: Alignment.topCenter,
                  ),
                ),

                /*
                 * =====================================================
                 * LONG PREMIUM GRADIENT
                 *
                 * Gradient dimulai ketika artwork mulai masuk
                 * ke area persawahan/driver bagian bawah.
                 *
                 * Tidak ada batas tajam antara gambar dan hijau.
                 * =====================================================
                 */
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [
                            0.32,
                            0.44,
                            0.54,
                            0.64,
                            0.74,
                            0.84,
                            0.93,
                            1.0,
                          ],
                          colors: [
                            Colors.transparent,
                            Colors.transparent,
                            Colors.transparent,
                            Color(0xFF004F31).withValues(alpha: .08),
                            Color(0xFF004F31).withValues(alpha: .30),
                            Color(0xFF004F31).withValues(alpha: .62),
                            Color(0xFF004F31).withValues(alpha: .88),
                            Color(0xFF004F31),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                /*
                 * =====================================================
                 * LOGIN CARD
                 * =====================================================
                 */
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: footerHeight + 8,
                  child: _loginCard(),
                ),

                /*
                 * =====================================================
                 * FOOTER
                 * =====================================================
                 */
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: footerHeight,
                  child: const Column(
                    mainAxisAlignment:
                        MainAxisAlignment.center,
                    children: [
                      Text(
                        'ONJEK ecosystem',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .2,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Â© 2026 ONJEK ecosystem. All rights reserved.',
                        style: TextStyle(
                          fontSize: 7.5,
                          color: Color(0xFFB8CEC2),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
  Widget _loginCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .18),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 2),

          const Text(
            'Masuk ke akun Anda',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Color(0xFF17211B),
            ),
          ),

          const SizedBox(height: 10),
          _premiumField(
            controller: _loginController,
            hint: 'Email atau Username',
            icon: Icons.person_outline_rounded,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 8),
          _premiumField(
            controller: _passwordController,
            hint: 'Password',
            icon: Icons.lock_outline_rounded,
            obscureText: _obscurePassword,
            suffix: IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(
                minWidth: 40,
                minHeight: 40,
              ),
              onPressed: () {
                setState(() {
                  _obscurePassword = !_obscurePassword;
                });
              },
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: const Color(0xFF89928C),
                size: 18,
              ),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: Checkbox(
                  value: _rememberMe,
                  activeColor: const Color(0xFF087C43),
                  visualDensity: VisualDensity.compact,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _rememberMe = value ?? true;
                    });
                  },
                ),
              ),
              const SizedBox(width: 4),
              const Expanded(
                child: Text(
                  'Ingat saya',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF4D5851),
                  ),
                ),
              ),
              GestureDetector(
                onTap: _forgotPassword,
                child: const Text(
                  'Lupa Password?',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF087C43),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF08A94F),
                    Color(0xFF006F3A),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0xFF087C43),
                    blurRadius: 11,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(13),
                  onTap: _loading ? null : _login,
                  child: Center(
                    child: _loading
                        ? const SizedBox(
                            width: 19,
                            height: 19,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.1,
                              color: Colors.white,
                            ),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'MASUK KE ONJEK',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: .35,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                width: 29,
                                height: 29,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 17,
                                  color: Color(0xFF087C43),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Belum punya akun?',
                style: TextStyle(
                  fontSize: 9,
                  color: Color(0xFF929A95),
                ),
              ),
              const SizedBox(width: 5),
              GestureDetector(
                onTap: _register,
                child: const Row(
                  children: [
                    Text(
                      'Daftar sekarang',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF087C43),
                      ),
                    ),
                    SizedBox(width: 1),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 13,
                      color: Color(0xFF087C43),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _legalLink(
                  'Kebijakan Privasi',
                  () => _showPolicy(
                    title: 'Kebijakan Privasi',
                    body:
                        'Kebijakan Privasi ONJEK mengatur penggunaan, perlindungan, dan pengelolaan data pengguna dalam layanan ONJEK.',
                  ),
                ),
              ),
              Container(
                width: 1,
                height: 15,
                color: const Color(0xFFE3E8E5),
              ),
              Expanded(
                child: _legalLink(
                  'Ketentuan Layanan',
                  () => _showPolicy(
                    title: 'Ketentuan Layanan',
                    body:
                        'Ketentuan Layanan ONJEK mengatur penggunaan layanan, akun, transaksi, keamanan, dan tanggung jawab pengguna.',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _premiumField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffix,
  }) {
    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: const Color(0xFFFBFCFB),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: const Color(0xFFE5EBE7),
        ),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Color(0xFF243028),
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(
            fontSize: 10,
            color: Color(0xFF9AA29D),
          ),
          prefixIcon: Icon(
            icon,
            size: 17,
            color: Color(0xFF087C43),
          ),
          suffixIcon: suffix,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 11,
          ),
        ),
      ),
    );
  }

  Widget _legalLink(
    String label,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 4,
          vertical: 3,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              label == 'Kebijakan Privasi'
                  ? Icons.verified_user_outlined
                  : Icons.description_outlined,
              size: 14,
              color: const Color(0xFF087C43),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF56625B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* ============================================================
   DASHBOARD
============================================================ */

class _PremiumServiceArt extends StatelessWidget {
  final int type;

  const _PremiumServiceArt({required this.type});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 80,
      height: 80,
      child: CustomPaint(
        painter: _PremiumServicePainter(type),
      ),
    );
  }
}

class _PremiumServicePainter extends CustomPainter {
  final int type;
  _PremiumServicePainter(this.type);

  static const _colors = [
    Color(0xFF079653),
    Color(0xFF245C4C),
    Color(0xFFD77B18),
    Color(0xFF3C73B5),
    Color(0xFF7050A4),
    Color(0xFF9B6A38),
    Color(0xFF0A8B6B),
    Color(0xFFAA3F7B),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 92.0;
    canvas.save();
    canvas.scale(scale);
    final accent = _colors[type % _colors.length];
    final shadow = Paint()..color = Colors.black.withValues(alpha: .055);
    final white = Paint()..color = Colors.white;
    final soft = Paint()..color = accent.withValues(alpha: .12);
    final strong = Paint()..color = accent;
    final rect = Offset.zero & size;

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.shift(const Offset(0, 3)), const Radius.circular(23)),
      shadow,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(23)),
      white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(10, 10, 72, 72),
        const Radius.circular(21),
      ),
      soft,
    );
    canvas.drawCircle(const Offset(46, 46), 27, strong);

    final line = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (type) {
      case 0: // motor
        canvas.drawCircle(const Offset(33, 57), 7, line);
        canvas.drawCircle(const Offset(59, 57), 7, line);
        canvas.drawLine(const Offset(33, 50), const Offset(43, 35), line);
        canvas.drawLine(const Offset(43, 35), const Offset(56, 50), line);
        canvas.drawLine(const Offset(43, 35), const Offset(53, 35), line);
        canvas.drawLine(const Offset(53, 35), const Offset(59, 50), line);
        canvas.drawLine(const Offset(38, 44), const Offset(51, 44), line);
        break;
      case 1: // mobil
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(23, 38, 46, 19), const Radius.circular(6)),
          Paint()..color = Colors.white,
        );
        canvas.drawPath(
          Path()
            ..moveTo(31, 38)
            ..lineTo(37, 29)
            ..lineTo(57, 29)
            ..lineTo(64, 38)
            ..close(),
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(const Offset(34, 58), 5, strong);
        canvas.drawCircle(const Offset(59, 58), 5, strong);
        break;
      case 2: // food
        canvas.drawOval(const Rect.fromLTWH(21, 51, 50, 9), white);
        canvas.drawArc(const Rect.fromLTWH(27, 28, 38, 34), 0, 3.14, false, line);
        canvas.drawCircle(const Offset(44, 40), 5, white);
        canvas.drawCircle(const Offset(56, 36), 4, white);
        break;
      case 3: // package
        canvas.drawPath(
          Path()
            ..moveTo(24, 35)
            ..lineTo(46, 25)
            ..lineTo(68, 35)
            ..lineTo(46, 46)
            ..close(),
          white,
        );
        canvas.drawPath(
          Path()
            ..moveTo(24, 35)
            ..lineTo(24, 58)
            ..lineTo(46, 69)
            ..lineTo(46, 46)
            ..close(),
          Paint()..color = Colors.white.withValues(alpha: .86),
        );
        canvas.drawPath(
          Path()
            ..moveTo(68, 35)
            ..lineTo(68, 58)
            ..lineTo(46, 69)
            ..lineTo(46, 46)
            ..close(),
          Paint()..color = Colors.white.withValues(alpha: .72),
        );
        break;
      case 4: // pasar
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(25, 39, 42, 26), const Radius.circular(5)),
          white,
        );
        canvas.drawPath(
          Path()
            ..moveTo(23, 40)
            ..lineTo(69, 40)
            ..lineTo(64, 29)
            ..lineTo(28, 29)
            ..close(),
          white,
        );
        canvas.drawLine(const Offset(35, 29), const Offset(35, 40), line);
        canvas.drawLine(const Offset(46, 29), const Offset(46, 40), line);
        canvas.drawLine(const Offset(57, 29), const Offset(57, 40), line);
        break;
      case 5: // jasa
        line.strokeWidth = 5;
        canvas.drawLine(const Offset(31, 34), const Offset(61, 64), line);
        canvas.drawLine(const Offset(61, 34), const Offset(31, 64), line);
        canvas.drawCircle(const Offset(31, 34), 5, white);
        canvas.drawCircle(const Offset(61, 64), 5, white);
        break;
      case 6: // ppob
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(31, 22, 30, 48), const Radius.circular(5)),
          white,
        );
        canvas.drawLine(const Offset(37, 36), const Offset(55, 36), line);
        canvas.drawLine(const Offset(37, 43), const Offset(55, 43), line);
        canvas.drawLine(const Offset(37, 50), const Offset(50, 50), line);
        break;
      default: // sekitar
        canvas.drawCircle(const Offset(38, 36), 8, white);
        canvas.drawCircle(const Offset(56, 36), 8, white);
        canvas.drawArc(const Rect.fromLTWH(25, 43, 27, 24), 3.14, 3.14, false, line);
        canvas.drawArc(const Rect.fromLTWH(43, 43, 27, 24), 3.14, 3.14, false, line);
        break;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PremiumServicePainter oldDelegate) => oldDelegate.type != type;
}


class TegalBackdropPainter extends CustomPainter {
  final String label;
  TegalBackdropPainter({required this.label});

  @override
  void paint(Canvas canvas, Size size) {
    final skyline = Paint()..color = const Color(0xFF0B5D38).withValues(alpha: .42);
    final light = Paint()..color = Colors.white.withValues(alpha: .10);
    final baseY = size.height * .78;
    canvas.drawRect(Rect.fromLTWH(0, baseY, size.width, size.height - baseY), skyline);
    for (var i = 0; i < 12; i++) {
      final x = i * size.width / 11;
      final h = 16.0 + (i % 4) * 9;
      canvas.drawRect(Rect.fromLTWH(x, baseY - h, 18, h), skyline);
    }
    final monument = Path()
      ..moveTo(size.width * .50, baseY)
      ..lineTo(size.width * .50, baseY - 95)
      ..lineTo(size.width * .46, baseY - 64)
      ..lineTo(size.width * .50, baseY - 120)
      ..lineTo(size.width * .54, baseY - 64)
      ..lineTo(size.width * .50, baseY - 95)
      ..close();
    canvas.drawPath(monument, light);
    final textPainter = TextPainter(text: TextSpan(text: label.toUpperCase(), style: const TextStyle(color: Colors.white24, fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 5)), textDirection: TextDirection.ltr);
    textPainter.layout(maxWidth: size.width);
    textPainter.paint(canvas, Offset((size.width - textPainter.width) / 2, baseY - 52));
  }
  @override
  bool shouldRepaint(covariant TegalBackdropPainter oldDelegate) => oldDelegate.label != label;
}

class _RecommendationArtPainter extends CustomPainter {
  final int type;
  _RecommendationArtPainter(this.type);
  @override
  void paint(Canvas canvas, Size size) {
    final bg = [const Color(0xFFDDEFE4), const Color(0xFFF5E3CC), const Color(0xFFE0E7F4)][type % 3];
    final main = [const Color(0xFF6C9B78), const Color(0xFFD17A31), const Color(0xFF6E83A6)][type % 3];
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);
    canvas.drawCircle(Offset(size.width * .55, size.height * .55), size.height * .28, Paint()..color = main.withValues(alpha: .85));
    canvas.drawCircle(Offset(size.width * .48, size.height * .45), size.height * .13, Paint()..color = Colors.white.withValues(alpha: .72));
    for (var i = 0; i < 5; i++) {
      canvas.drawCircle(Offset(18 + i * 42.0, size.height - 12), 8, Paint()..color = main.withValues(alpha: .18));
    }
  }
  @override
  bool shouldRepaint(covariant _RecommendationArtPainter oldDelegate) => oldDelegate.type != type;
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() =>
      _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final ApiClient _apiClient = ApiClient();
  final TokenStorage _tokenStorage = TokenStorage();

  UserModel? _user;
  bool _loadingUser = true;
  String _locationName = 'Tegal';

  int _currentIndex = 0;

  Widget _buildBottomNav() {
    const items = [
      (Icons.home_rounded, Icons.home_outlined, 'Beranda'),
      (Icons.receipt_long_rounded, Icons.receipt_long_outlined, 'Aktivitas'),
      (Icons.account_balance_wallet_rounded, Icons.account_balance_wallet_outlined, 'Wallet'),
      (Icons.person_rounded, Icons.person_outline_rounded, 'Profil'),
    ];

    return Container(
      height: 76,
      padding: const EdgeInsets.fromLTRB(12, 7, 12, 9),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: const Color(0xFFE8EDE9))),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 18, offset: const Offset(0, -5)),
        ],
      ),
      child: Row(
        children: List.generate(items.length, (index) {
          final selected = _currentIndex == index;
          final item = items[index];
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _currentIndex = index),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: selected ? 54 : 40,
                    height: 32,
                    decoration: BoxDecoration(
                      color: selected ? const Color(0xFFE2F3E9) : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(selected ? item.$1 : item.$2, size: 21, color: selected ? const Color(0xFF087A4A) : const Color(0xFF69746D)),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.$3,
                    style: TextStyle(fontSize: 9.5, fontWeight: selected ? FontWeight.w900 : FontWeight.w600, color: selected ? const Color(0xFF087A4A) : const Color(0xFF69746D)),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    try {
      final user = await _apiClient.getMe();

      if (!mounted) return;

      setState(() {
        _user = user;
        _loadingUser = false;
      });
      await _resolveLocation(user.latitude, user.longitude);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await _tokenStorage.deleteToken();

        if (!mounted) return;

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const LoginPage(),
          ),
          (_) => false,
        );

        return;
      }

      if (!mounted) return;

      setState(() {
        _loadingUser = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loadingUser = false;
      });
    }
  }

  Future<void> _resolveLocation(double? latitude, double? longitude) async {
    if (latitude == null || longitude == null) return;
    try {
      final response = await Dio().get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'format': 'json',
          'lat': latitude,
          'lon': longitude,
          'zoom': 10,
          'addressdetails': 1,
        },
        options: Options(
          headers: {'User-Agent': 'ONJEK-App/1.0'},
          receiveTimeout: const Duration(seconds: 5),
          sendTimeout: const Duration(seconds: 5),
        ),
      );
      final address = response.data is Map ? response.data['address'] : null;
      if (address is Map) {
        final city = address['city'] ??
            address['town'] ??
            address['municipality'] ??
            address['county'] ??
            address['state_district'];
        if (city != null && city.toString().trim().isNotEmpty && mounted) {
          setState(() => _locationName = city.toString().trim());
        }
      }
    } catch (_) {}
  }

  Future<void> _logout() async {
    await _tokenStorage.deleteToken();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const LoginPage(),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F8),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildHome(),
          _buildActivity(),
          _buildWallet(),
          _buildProfile(),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton.extended(
              onPressed: _showAssistant,
              elevation: 8,
              backgroundColor: const Color(0xFF10271D),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: const Text(
                'Butuh bantuan?',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
              ),
            )
          : null,
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
      ),
    );
  }
  Widget _buildHome() {
    if (_loadingUser) {
      return const SafeArea(
        child: Center(
          child: CircularProgressIndicator(
            color: Color(0xFF087A4A),
            strokeWidth: 2.4,
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: RefreshIndicator(
        color: const Color(0xFF087A4A),
        onRefresh: _loadUser,
        child: ListView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: const EdgeInsets.only(bottom: 118),
          children: [
            _buildPremiumHeader(),
            _buildHomeBody(),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeBody() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Column(
        children: [
          Transform.translate(
            offset: const Offset(0, -8),
            child: _buildSearchBar(),
          ),
          const SizedBox(height: 4),
          _buildWalletCard(),
          const SizedBox(height: 14),
          _buildServices(),
          const SizedBox(height: 18),
          _buildNearbySection(),
          const SizedBox(height: 18),
          _buildPlusBanner(),
          const SizedBox(height: 20),
          _buildActiveOrder(),
        ],
      ),
    );
  }

  Widget _buildPremiumHeader() {
    return SizedBox(
      height: 176,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: TegalBackdropPainter(
                    label: _locationName,
                  ),
                ),
              ),
            ),

            // GPS LOCATION â€” visual lock, value tetap berasal dari _locationName.
            Positioned(
              left: 18,
              top: 106,
              child: GestureDetector(
                onTap: () => _showMessage(
                  'Lokasi mengikuti GPS pengguna: $_locationName.',
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .90),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .80),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .08),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        color: Color(0xFF087A4A),
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _locationName,
                        style: const TextStyle(
                          color: Color(0xFF17211B),
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Color(0xFF087A4A),
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 60,
      padding: const EdgeInsets.fromLTRB(16, 7, 7, 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E9E5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .10),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search_rounded,
            color: Color(0xFF087A4A),
            size: 27,
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Text(
              'Mau makan apa hari ini?',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF858F89),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Material(
            color: const Color(0xFF087A4A),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: () => _showMessage(
                'Pencarian merchant dan produk akan terhubung ke API.',
              ),
              borderRadius: BorderRadius.circular(16),
              child: const SizedBox(
                width: 78,
                height: 46,
                child: Center(
                  child: Text(
                    'Cari',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 15, 18, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF087C47), Color(0xFF06472F)],
        ),
        boxShadow: [BoxShadow(color: const Color(0xFF06472F).withValues(alpha: .20), blurRadius: 22, offset: const Offset(0, 10))],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .12), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 9),
              const Expanded(child: Text('ONJEK Wallet', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700))),
              const Icon(Icons.more_horiz_rounded, color: Colors.white70),
            ],
          ),
          const SizedBox(height: 9),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('Saldo tersedia', style: TextStyle(color: Colors.white70, fontSize: 10.5, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 2),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('Rp 250.000', style: TextStyle(color: Colors.white, fontSize: 29, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _walletAction(Icons.add_rounded, 'Top Up')),
              const SizedBox(width: 8),
              Expanded(child: _walletAction(Icons.keyboard_arrow_down_rounded, 'Withdraw')),
              const SizedBox(width: 8),
              Expanded(child: _walletAction(Icons.history_rounded, 'Riwayat')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _walletAction(IconData icon, String title) {
    return GestureDetector(
      onTap: () => _showMessage('$title segera tersedia.'),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: .08)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  Widget _buildServices() {
    const services = ['Motor', 'Mobil', 'Makanan', 'Paket', 'Pasar', 'Jasa', 'PPOB', 'Sekitar'];
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE5ECE8)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .035), blurRadius: 18, offset: const Offset(0, 7))],
      ),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: services.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          crossAxisSpacing: 3,
          mainAxisSpacing: 5,
          childAspectRatio: .92,
        ),
        itemBuilder: (context, index) {
          return GestureDetector(
            onTap: () => _showMessage('${services[index]} segera tersedia.'),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _PremiumServiceArt(type: index),
                const SizedBox(height: 2),
                Text(services[index], textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.2, fontWeight: FontWeight.w900, color: Color(0xFF27322C))),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildNearbySection() {
    const tabs = ['Terdekat', 'Terlaris', 'Promo', 'Makanan', 'Jasa', 'Paket'];
    const items = [
      ('Kopi Dari Hati', 'Minuman, Kopi', '0.8 km', '4.8', 'Rp 18.000', Icons.coffee_rounded),
      ('Ayam Geprek Juara', 'Makanan, Cepat Saji', '1.2 km', '4.9', 'Rp 22.000', Icons.restaurant_rounded),
      ('Laundry Bersih', 'Jasa, Laundry', '1.5 km', '4.7', 'Rp 15.000', Icons.local_laundry_service_rounded),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: tabs.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final selected = index == 0;
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: selected ? const Color(0xFF087A4A) : Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: selected ? const Color(0xFF087A4A) : const Color(0xFFE3EAE6))),
                alignment: Alignment.center,
                child: Text(tabs[index], style: TextStyle(color: selected ? Colors.white : const Color(0xFF303B35), fontSize: 11, fontWeight: FontWeight.w800)),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 222,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final item = items[index];
              return Container(
                width: 238,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE3EAE6))),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 104,
                      child: Stack(
                        children: [
                          Positioned.fill(child: CustomPaint(painter: _RecommendationArtPainter(index))),
                          Positioned(left: 10, top: 10, child: _badge(item.$3)),
                          Positioned(right: 10, top: 10, child: _badge('â˜… ${item.$4}')),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 9, 10, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 3),
                          Text(item.$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9.5, color: Color(0xFF7B857E), fontWeight: FontWeight.w600)),
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              Text(item.$5, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Color(0xFF087A4A))),
                              const Spacer(),
                              Container(width: 36, height: 32, decoration: BoxDecoration(color: const Color(0xFF087A4A), borderRadius: BorderRadius.circular(11)), child: Icon(item.$6, color: Colors.white, size: 17)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _badge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(color: const Color(0xFF087A4A), borderRadius: BorderRadius.circular(10)),
      child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w900)),
    );
  }

  Widget _buildPlusBanner() {
    return Container(
      height: 142,
      padding: const EdgeInsets.fromLTRB(19, 18, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF087D47), Color(0xFF06462F)]),
        boxShadow: [BoxShadow(color: const Color(0xFF06462F).withValues(alpha: .18), blurRadius: 18, offset: const Offset(0, 9))],
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Langganan ONJEK PLUS', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
                SizedBox(height: 7),
                Text('Nikmati gratis ongkir & banyak keuntungan lainnya!', style: TextStyle(color: Colors.white70, fontSize: 10.5, height: 1.25, fontWeight: FontWeight.w600)),
                SizedBox(height: 10),
                Text('Langganan Sekarang  â€º', style: TextStyle(color: Color(0xFF0B5C3A), backgroundColor: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
          Container(width: 92, height: 92, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .10), borderRadius: BorderRadius.circular(26)), child: const Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFD65A), size: 48)),
        ],
      ),
    );
  }

  Widget _buildActiveOrder() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE5ECE8))),
      child: const Row(
        children: [
          Icon(Icons.route_rounded, color: Color(0xFF087A4A), size: 27),
          SizedBox(width: 12),
          Expanded(child: Text('Pesan perjalanan pertama Anda.', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF27322C)))),
          Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF8C9690)),
        ],
      ),
    );
  }

  Widget _buildActivity() {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 10),

          const Text(
            'Aktivitas',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Riwayat perjalanan dan transaksi Anda.',
            style: TextStyle(
              color: Color(0xFF7B857E),
            ),
          ),

          const SizedBox(height: 24),

          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.receipt_long_rounded,
                  size: 52,
                  color: Color(0xFF176B3A),
                ),
                SizedBox(height: 14),
                Text(
                  'Belum ada aktivitas',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Aktivitas transaksi Anda akan tampil di sini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF7B857E),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWallet() {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 10),

          const Text(
            'ONJEK Wallet',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 18),

          _buildWalletCard(),

          const SizedBox(height: 24),

          _walletMenu(
            Icons.add_circle_outline_rounded,
            'Top Up',
            'Tambah saldo ONJEK Wallet',
          ),

          _walletMenu(
            Icons.send_rounded,
            'Kirim',
            'Kirim saldo ke pengguna lain',
          ),

          _walletMenu(
            Icons.history_rounded,
            'Riwayat',
            'Lihat riwayat wallet',
          ),
        ],
      ),
    );
  }

  Widget _walletMenu(
    IconData icon,
    String title,
    String subtitle,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F3EB),
              borderRadius:
                  BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF176B3A),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF7B857E),
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildProfile() {
    final user = _user;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 20),

          const Center(
            child: CircleAvatar(
              radius: 43,
              backgroundColor: Color(0xFFDDEFE3),
              child: Icon(
                Icons.person_rounded,
                size: 46,
                color: Color(0xFF176B3A),
              ),
            ),
          ),

          const SizedBox(height: 15),

          Center(
            child: Text(
              user?.name ?? 'Pengguna ONJEK',
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),

          const SizedBox(height: 5),

          Center(
            child: Text(
              user?.email ?? '-',
              style: const TextStyle(
                color: Color(0xFF7B857E),
              ),
            ),
          ),

          const SizedBox(height: 25),

          _profileInfo(
            Icons.phone_outlined,
            'Nomor HP',
            user?.phone ?? '-',
          ),

          _profileInfo(
            Icons.badge_outlined,
            'Role',
            user?.role ?? '-',
          ),

          _profileInfo(
            Icons.verified_user_outlined,
            'Status',
            user?.isActive == true
                ? 'Aktif'
                : 'Tidak aktif',
          ),

          const SizedBox(height: 20),

          SizedBox(
            height: 52,
            child: FilledButton.tonal(
              onPressed: _logout,
              child: const Text(
                'Keluar dari akun',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileInfo(
    IconData icon,
    String title,
    String value,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: const Color(0xFF176B3A),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF7B857E),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAssistant() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) {
        return const SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              10,
              24,
              30,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Butuh bantuan?',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Ada yang bisa saya bantu hari ini?',
                  style: TextStyle(
                    color: Color(0xFF6C766F),
                  ),
                ),
                SizedBox(height: 20),
                ListTile(
                  leading: Icon(
                    Icons.two_wheeler_rounded,
                    color: Color(0xFF176B3A),
                  ),
                  title: Text(
                    'Pesan perjalanan',
                  ),
                ),
                ListTile(
                  leading: Icon(
                    Icons.account_balance_wallet_rounded,
                    color: Color(0xFF176B3A),
                  ),
                  title: Text(
                    'Cek wallet',
                  ),
                ),
                ListTile(
                  leading: Icon(
                    Icons.receipt_long_rounded,
                    color: Color(0xFF176B3A),
                  ),
                  title: Text(
                    'Lihat transaksi',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}


