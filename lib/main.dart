import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'bottom_menu.dart';
import 'page_bijak.dart';
import 'page_calendar.dart';
import 'page_pdf.dart';
import 'page_home.dart';
import 'page_trx.dart';
import 'state.dart';
import 'ui.dart';

// Kunci "publishable" memang dibuat untuk dipakai di aplikasi (sama dengan di index.html).
// Data tetap aman karena dilindungi aturan RLS di Supabase.
const supabaseUrl = 'https://frtdtsovgnhuhykgkcmm.supabase.co';
const supabaseKey = 'sb_publishable_PApjQbeKEPydlEa77ToLOg_q-yQMlD8';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  await app.initPrefs();
  runApp(const SakuApp());
}

class SakuApp extends StatelessWidget {
  const SakuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => MaterialApp(
        title: 'SAKU',
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(0.9)), child: child!),
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: app.themeMode,
        home: const AuthGate(),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.data?.session ?? Supabase.instance.client.auth.currentSession;
        return session == null ? const LoginPage() : const Shell();
      },
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Supabase.instance.client.auth.signInWithPassword(email: _email.text.trim(), password: _password.text);
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Gagal masuk: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: BrandLogo(size: 64)),
                  const SizedBox(height: 12),
                  Text('SAKU',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const Text('Aplikasi Manajemen Uang', textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: fieldDeco(context, 'Email'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    decoration: fieldDeco(context, 'Kata sandi'),
                    onSubmitted: (_) => _login(),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: const TextStyle(color: cRed)),
                  ],
                  const SizedBox(height: 16),
                  GradientButton(label: 'Masuk', loading: _loading, onPressed: _loading ? null : _login),
                  const SizedBox(height: 8),
                  const Text('Pendaftaran akun baru masih lewat situs SAKU.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kerangka utama. Tombol kembali: dari tab lain ke Beranda dulu, baru keluar aplikasi.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  static const titles = ['Beranda', 'Catat Transaksi', 'Kalender', 'Riwayat', 'Bijak', 'Laporan PDF'];

  @override
  void initState() {
    super.initState();
    app.load();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardPage(onSeeAll: () => setState(() => tab = 3), onCatat: () => setState(() => tab = 1)),
      const CatatPage(),
      const CalendarPage(),
      const RiwayatPage(),
      const BijakPage(),
      const PdfPage(),
    ];
    final k = Tk.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => PopScope(
        canPop: tab == 0,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) setState(() => tab = 0);
        },
        child: Scaffold(
          appBar: AppBar(
            backgroundColor: k.surface,
            foregroundColor: k.text,
            elevation: 4,
            scrolledUnderElevation: 4,
            shadowColor: const Color(0x1A0F172A),
            surfaceTintColor: Colors.transparent,
            titleSpacing: 14,
            title: Row(
              children: [
                const BrandLogo(size: 34),
                const SizedBox(width: 10),
                const Text('SAKU', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(titles[tab],
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: k.muted)),
                ),
              ],
            ),
            actions: [
              if (tab != 5)
                RoundIconBtn(tooltip: 'Sembunyikan / tampilkan nominal', icon: app.mask ? Icons.visibility_off_outlined : Icons.visibility_outlined, onTap: app.toggleMask),
              RoundIconBtn(tooltip: 'Ganti tema', icon: k.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, color: cGreen, onTap: () => app.setTheme(k.isDark ? ThemeMode.light : ThemeMode.dark)),
              PopupMenuButton<String>(
                tooltip: 'Akun',
                onSelected: (v) async {
                  if (v == 'reload') {
                    await app.load();
                  } else if (await confirmDialog(context,
                      title: v == 'switch' ? 'Beralih Akun' : 'Keluar',
                      message: v == 'switch' ? 'Akun ini akan keluar, lalu Anda bisa masuk dengan akun lain.' : 'Keluar dari akun ini?',
                      ok: 'Lanjutkan',
                      danger: v == 'logout')) {
                    await app.signOut();
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(enabled: false, child: Text(app.sb.auth.currentUser?.email ?? '')),
                  const PopupMenuItem(value: 'reload', child: Text('Muat ulang data')),
                  const PopupMenuItem(value: 'switch', child: Text('Beralih akun')),
                  const PopupMenuItem(value: 'logout', child: Text('Keluar')),
                ],
                child: Container(
                  width: 38,
                  height: 38,
                  margin: const EdgeInsets.only(left: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: cGreen, borderRadius: BorderRadius.circular(11)),
                  child: Text('${app.sb.auth.currentUser?.email ?? 'U'}'[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 12),
            ],
            bottom: app.loading ? const PreferredSize(preferredSize: Size.fromHeight(3), child: LinearProgressIndicator()) : null,
          ),
          body: Column(
            children: [
              if (app.error != null)
                MaterialBanner(
                  content: Text(app.error!),
                  actions: [TextButton(onPressed: app.load, child: const Text('Coba lagi'))],
                ),
              Expanded(child: IndexedStack(index: tab, children: pages)),
            ],
          ),
          bottomNavigationBar: BottomMenu(
            selected: tab,
            onSelect: (i) => setState(() => tab = i),
          ),
        ),
      ),
    );
  }
}
