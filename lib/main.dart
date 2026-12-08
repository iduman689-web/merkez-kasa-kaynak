import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'firebase_options.dart';

typedef JsonMap = Map<String, dynamic>;

const String kDatabaseUrl =
    'https://merkez-isletme-default-rtdb.europe-west1.firebasedatabase.app';

FirebaseDatabase get rtdb => FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: kDatabaseUrl,
    );

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MerkezKasaApp());
}

class MerkezKasaApp extends StatelessWidget {
  const MerkezKasaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Merkez Kasa POS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF3F5F9),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0EA5E9),
          brightness: Brightness.light,
        ),
        fontFamily: 'Roboto',
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (!snapshot.hasData) return const LoginScreen();
        return ShopResolverScreen(uid: snapshot.data!.uid);
      },
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController(text: 'kasa@aksoycafe.com');
  final _passCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );
    } on FirebaseAuthException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 24,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 56,
                    width: 56,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.point_of_sale_rounded,
                      size: 32,
                      color: Color(0xFF0284C7),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Merkez Kasa POS',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Adisyon • Masa Takibi • Gün Sonu',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _emailCtrl,
                    decoration: InputDecoration(
                      labelText: 'İşletme E-posta',
                      prefixIcon: const Icon(Icons.email_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _passCtrl,
                    obscureText: true,
                    onSubmitted: (_) => _login(),
                    decoration: InputDecoration(
                      labelText: 'Şifre',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _loading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0284C7),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      _loading ? 'Giriş Yapılıyor...' : 'Kasayı Aç',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(color: Colors.red, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ShopResolverScreen extends StatelessWidget {
  final String uid;
  const ShopResolverScreen({super.key, required this.uid});

  Future<String?> _resolveShopId() async {
    final userShopSnap = await rtdb.ref('kullanicilar/$uid/shopId').get();
    if (userShopSnap.exists && userShopSnap.value != null) {
      return userShopSnap.value.toString();
    }
    final superSnap = await rtdb.ref('super_admins/$uid').get();
    if (superSnap.exists && superSnap.value == true) {
      final shopsSnap = await rtdb.ref('dukkanlar').limitToFirst(1).get();
      if (shopsSnap.exists && shopsSnap.value is Map) {
        return (shopsSnap.value as Map).keys.first.toString();
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _resolveShopId(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final shopId = snap.data;
        if (shopId == null || shopId.isEmpty) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Bu hesaba tanımlı işletme bulunamadı.'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => FirebaseAuth.instance.signOut(),
                    child: const Text('Çıkış Yap'),
                  ),
                ],
              ),
            ),
          );
        }
        return PosDashboardScreen(shopId: shopId);
      },
    );
  }
}

class PosDashboardScreen extends StatefulWidget {
  final String shopId;
  const PosDashboardScreen({super.key, required this.shopId});

  @override
  State<PosDashboardScreen> createState() => _PosDashboardScreenState();
}

class _PosDashboardScreenState extends State<PosDashboardScreen> {
  int _navIndex = 0;

  DatabaseReference get _shopRef => rtdb.ref('dukkanlar/${widget.shopId}');

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 820;

    return StreamBuilder<DatabaseEvent>(
      stream: _shopRef.onValue,
      builder: (context, snap) {
        final rawShop = snap.data?.snapshot.value;
        final JsonMap shopData =
            rawShop is Map ? Map<String, dynamic>.from(rawShop) : {};

        final masalarMap = shopData['masalar'] is Map
            ? Map<String, dynamic>.from(shopData['masalar'])
            : <String, dynamic>{};

        final closedMap = shopData['kapali_oturumlar'] is Map
            ? Map<String, dynamic>.from(shopData['kapali_oturumlar'])
            : <String, dynamic>{};

        final expensesMap = shopData['giderler'] is Map
            ? Map<String, dynamic>.from(shopData['giderler'])
            : <String, dynamic>{};

        final menuRoot = shopData['menu'] is Map
            ? Map<String, dynamic>.from(shopData['menu'])
            : <String, dynamic>{};
        final productsMap = menuRoot['urunler'] is Map
            ? Map<String, dynamic>.from(menuRoot['urunler'])
            : <String, dynamic>{};

        final todayStr = DateTime.now().toIso8601String().substring(0, 10);
        num dailyCash = 0;
        num dailyCard = 0;
        int dailyClosedCount = 0;

        for (final entry in closedMap.values) {
          if (entry is Map) {
            final date = entry['kapanisTarihi']?.toString() ?? '';
            if (date.startsWith(todayStr)) {
              dailyClosedCount++;
              final amt = (entry['toplamTutar'] as num?) ?? 0;
              final method = entry['odemeTuru']?.toString() ?? '';
              if (method.toLowerCase().contains('kart')) {
                dailyCard += amt;
              } else {
                dailyCash += amt;
              }
            }
          }
        }

        num dailyExpense = 0;
        for (final entry in expensesMap.values) {
          if (entry is Map) {
            final date = entry['tarih']?.toString() ?? '';
            if (date.startsWith(todayStr)) {
              dailyExpense += (entry['tutar'] as num?) ?? 0;
            }
          }
        }

        num openTablesTotal = 0;
        int occupiedTableCount = 0;
        for (final entry in masalarMap.values) {
          if (entry is Map) {
            final items = entry['urunler'] as List? ?? [];
            final t = items.whereType().fold<num>(
                0, (s, i) => s + ((i['adet'] ?? 0) * (i['fiyat'] ?? 0)));
            if (t > 0) {
              occupiedTableCount++;
              openTablesTotal += t;
            }
          }
        }

        final dailyRevenue = dailyCash + dailyCard;

        return Scaffold(
          appBar: isWide
              ? null
              : AppBar(
                  backgroundColor: const Color(0xFF0F172A),
                  foregroundColor: Colors.white,
                  title: Row(
                    children: [
                      const Icon(Icons.point_of_sale, color: Color(0xFF38BDF8)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.shopId.toUpperCase(),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.logout),
                      onPressed: () => FirebaseAuth.instance.signOut(),
                    ),
                  ],
                ),
          body: Row(
            children: [
              if (isWide) _buildSidebar(),
              Expanded(
                child: Column(
                  children: [
                    if (isWide) _buildTopBar(),
                    Expanded(
                      child: IndexedStack(
                        index: _navIndex,
                        children: [
                          _buildOverviewAndTables(
                            masalarMap: masalarMap,
                            productsMap: productsMap,
                            dailyRevenue: dailyRevenue,
                            openTablesTotal: openTablesTotal,
                            occupiedTableCount: occupiedTableCount,
                            dailyClosedCount: dailyClosedCount,
                          ),
                          _buildMenuStockView(productsMap),
                          _buildEndOfDayView(
                            dailyCash: dailyCash,
                            dailyCard: dailyCard,
                            dailyExpense: dailyExpense,
                            openTablesTotal: openTablesTotal,
                            dailyClosedCount: dailyClosedCount,
                            closedMap: closedMap,
                            expensesMap: expensesMap,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  selectedIndex: _navIndex,
                  onDestinationSelected: (i) => setState(() => _navIndex = i),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.grid_view_rounded),
                      label: 'Masa Planı',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.restaurant_menu_rounded),
                      label: 'Menü & Stok',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.account_balance_wallet_rounded),
                      label: 'Gün Sonu',
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildSidebar() {
    final navItems = [
      (Icons.grid_view_rounded, 'Masa Planı'),
      (Icons.restaurant_menu_rounded, 'Menü & Fiyat'),
      (Icons.account_balance_wallet_rounded, 'Gün Sonu & Kasa'),
    ];

    return Container(
      width: 225,
      color: const Color(0xFF0F172A),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.white10)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0EA5E9).withOpacity(0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.point_of_sale_rounded,
                    color: Color(0xFF38BDF8),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'MERKEZ POS',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        widget.shopId.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF38BDF8),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < navItems.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              child: Material(
                color: _navIndex == i
                    ? const Color(0xFF0284C7)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _navIndex = i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          navItems[i].$1,
                          size: 20,
                          color: _navIndex == i
                              ? Colors.white
                              : const Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            navItems[i].$2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _navIndex == i
                                  ? Colors.white
                                  : const Color(0xFFCBD5E1),
                              fontWeight: _navIndex == i
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(12),
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF94A3B8),
                side: const BorderSide(color: Colors.white12),
                minimumSize: const Size.fromHeight(42),
              ),
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Oturumu Kapat'),
              onPressed: () => FirebaseAuth.instance.signOut(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    final titles = [
      'Masa Planı & Hızlı İşlemler',
      'Menü, Fiyat ve Stok Yönetimi',
      'Gün Sonu Kasa ve Gelir-Gider Raporu',
    ];
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              titles[_navIndex],
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Icon(Icons.circle, size: 8, color: Color(0xFF10B981)),
                SizedBox(width: 6),
                Text(
                  'Canlı Bağlantı',
                  style: TextStyle(
                    color: Color(0xFF047857),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewAndTables({
    required JsonMap masalarMap,
    required JsonMap productsMap,
    required num dailyRevenue,
    required num openTablesTotal,
    required int occupiedTableCount,
    required int dailyClosedCount,
  }) {
    final keys = {
      for (int i = 1; i <= 12; i++) 'Masa_$i',
      ...masalarMap.keys,
    }.toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final kpiCols = w >= 900 ? 3 : 1;
        final actionCols = w >= 900 ? 4 : 2;
        final tableCols = w >= 1000 ? 5 : (w >= 700 ? 4 : (w >= 450 ? 3 : 2));

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: kpiCols,
              childAspectRatio: w >= 900 ? 2.7 : 3.4,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: [
                _buildKpiCard(
                  title: 'Günlük Toplam Ciro',
                  value: '$dailyRevenue ₺',
                  subtitle: '$dailyClosedCount adisyon kapandı',
                  icon: Icons.payments_rounded,
                  color: const Color(0xFF0284C7),
                ),
                _buildKpiCard(
                  title: 'Açık Masalar Tutarı',
                  value: '$openTablesTotal ₺',
                  subtitle: '$occupiedTableCount masa şu an dolu',
                  icon: Icons.table_restaurant_rounded,
                  color: const Color(0xFFEF4444),
                ),
                _buildKpiCard(
                  title: 'Kayıtlı Menü Ürünü',
                  value: '${productsMap.length}',
                  subtitle: 'Anlık fiyat & stok senkron',
                  icon: Icons.restaurant_menu_rounded,
                  color: const Color(0xFF10B981),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Hızlı İşlemler',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 8),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: actionCols,
              childAspectRatio: 2.4,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              children: [
                _buildQuickTile(
                  title: 'Hızlı Satış / Ekle',
                  subtitle: 'Masaya ürün gir',
                  icon: Icons.add_shopping_cart_rounded,
                  color: const Color(0xFF10B981),
                  onTap: () => _openQuickOrderDialog(masalarMap, productsMap),
                ),
                _buildQuickTile(
                  title: 'Masa Taşı',
                  subtitle: 'Adisyon aktar',
                  icon: Icons.swap_horiz_rounded,
                  color: const Color(0xFF3B82F6),
                  onTap: () => _openMoveTableDialog(masalarMap),
                ),
                _buildQuickTile(
                  title: 'Gider Ekle',
                  subtitle: 'Kasadan çıkış yap',
                  icon: Icons.receipt_long_rounded,
                  color: const Color(0xFFEF4444),
                  onTap: _openAddExpenseDialog,
                ),
                _buildQuickTile(
                  title: 'Gün Sonu Raporu',
                  subtitle: 'Nakit / Kart özeti',
                  icon: Icons.account_balance_wallet_rounded,
                  color: const Color(0xFF8B5CF6),
                  onTap: () => setState(() => _navIndex = 2),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Masa Planı',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$occupiedTableCount Dolu',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFB91C1C),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${keys.length - occupiedTableCount} Boş',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF15803D),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: tableCols,
                childAspectRatio: 1.38,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: keys.length,
              itemBuilder: (context, idx) {
                final key = keys[idx];
                final data = masalarMap[key] is Map
                    ? Map<String, dynamic>.from(masalarMap[key])
                    : null;
                final items = (data?['urunler'] as List? ?? []);
                final total = items.whereType().fold<num>(
                    0, (s, i) => s + ((i['adet'] ?? 0) * (i['fiyat'] ?? 0)));
                final occupied = total > 0;
                final label =
                    data?['ad']?.toString() ?? key.replaceAll('_', ' ');

                final cardBg = occupied
                    ? const Color(0xFFFEF2F2)
                    : const Color(0xFFF0FDF4);
                final cardBorder = occupied
                    ? const Color(0xFFEF4444)
                    : const Color(0xFF10B981);
                final badgeBg = occupied
                    ? const Color(0xFFFEE2E2)
                    : const Color(0xFFDCFCE7);
                final badgeText = occupied
                    ? const Color(0xFFB91C1C)
                    : const Color(0xFF15803D);

                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _showTableDetailSheet(key, label, productsMap),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: cardBorder,
                        width: 1.6,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x08000000),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: badgeBg,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                occupied ? 'Dolu' : 'Boş',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: badgeText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              occupied ? '$total ₺' : '0 ₺',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: badgeText,
                              ),
                            ),
                            Text(
                              occupied
                                  ? '${items.length} kalem ürün'
                                  : 'Müsait masa',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: badgeText.withOpacity(0.85),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.45), width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addItemsToTable(String masaName, List<JsonMap> newItems) async {
    final masaKey = masaName.replaceAll(RegExp(r'[.#$\[\]/]'), '_');
    final tableSnap = await _shopRef.child('masalar/$masaKey').get();

    final List<JsonMap> currentItems = [];
    String openingTime = DateTime.now().toIso8601String();

    if (tableSnap.exists && tableSnap.value is Map) {
      final mapVal = tableSnap.value as Map;
      if (mapVal['acilisTarihi'] != null) {
        openingTime = mapVal['acilisTarihi'].toString();
      }
      final rawItems = mapVal['urunler'];
      if (rawItems is List) {
        for (final e in rawItems) {
          if (e is Map) currentItems.add(Map<String, dynamic>.from(e));
        }
      }
    }

    for (final item in newItems) {
      final idx = currentItems.indexWhere(
        (x) => x['ad'] == item['ad'] && x['fiyat'] == item['fiyat'],
      );
      if (idx >= 0) {
        currentItems[idx]['adet'] =
            (currentItems[idx]['adet'] ?? 0) + (item['adet'] ?? 1);
      } else {
        currentItems.add({
          'ad': item['ad'],
          'fiyat': item['fiyat'],
          'adet': item['adet'] ?? 1,
        });
      }
    }

    await _shopRef.child('masalar/$masaKey').set({
      'ad': masaName,
      'acilisTarihi': openingTime,
      'urunler': currentItems,
    });
  }

  Future<void> _changeItemQty(
    String tableKey,
    String label,
    List<JsonMap> items,
    int index,
    int delta,
  ) async {
    final updated = items.map((e) => Map<String, dynamic>.from(e)).toList();
    final nextQty = ((updated[index]['adet'] as num?) ?? 1) + delta;
    if (nextQty <= 0) {
      updated.removeAt(index);
    } else {
      updated[index]['adet'] = nextQty;
    }

    if (updated.isEmpty) {
      await _shopRef.child('masalar/$tableKey').remove();
    } else {
      await _shopRef.child('masalar/$tableKey').update({
        'ad': label,
        'urunler': updated,
      });
    }
  }

  void _showTableDetailSheet(
    String tableKey,
    String defaultLabel,
    JsonMap productsMap,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StreamBuilder<DatabaseEvent>(
        stream: _shopRef.child('masalar/$tableKey').onValue,
        builder: (ctx, snap) {
          final raw = snap.data?.snapshot.value;
          final data =
              raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
          final label = data['ad']?.toString() ?? defaultLabel;
          final rawItems = data['urunler'] as List? ?? [];
          final validItems = rawItems
              .whereType()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
          final total = validItems.fold<num>(
              0, (s, i) => s + ((i['adet'] ?? 0) * (i['fiyat'] ?? 0)));

          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$label Adisyonu',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '$total ₺',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: validItems.isNotEmpty
                            ? const Color(0xFFEF4444)
                            : const Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
                const Divider(),
                if (validItems.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Bu masada açık sipariş yok (Masa Boş).',
                      style: TextStyle(color: Color(0xFF64748B)),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: validItems.length,
                      itemBuilder: (context, idx) {
                        final item = validItems[idx];
                        final lineTotal =
                            ((item['adet'] ?? 1) * (item['fiyat'] ?? 0));
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            item['ad']?.toString() ?? '',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text('${item['fiyat']} ₺ / adet'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline,
                                    size: 20, color: Colors.red),
                                onPressed: () => _changeItemQty(
                                    tableKey, label, validItems, idx, -1),
                              ),
                              Text(
                                '${item['adet']}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline,
                                    size: 20, color: Colors.green),
                                onPressed: () => _changeItemQty(
                                    tableKey, label, validItems, idx, 1),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '$lineTotal ₺',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Masaya Ürün Ekle'),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _openQuickOrderDialog(
                      {},
                      productsMap,
                      preselectedTableKey: tableKey,
                    );
                  },
                ),
                if (validItems.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF10B981),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          icon: const Icon(Icons.payments_outlined),
                          label: const Text('Nakit Kapat'),
                          onPressed: () async {
                            await _closeTable(
                                tableKey, label, validItems, total, 'Nakit');
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0284C7),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          icon: const Icon(Icons.credit_card),
                          label: const Text('Kartla Kapat'),
                          onPressed: () async {
                            await _closeTable(tableKey, label, validItems,
                                total, 'Kredi Kartı');
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _closeTable(
    String key,
    String label,
    List items,
    num total,
    String method,
  ) async {
    await _shopRef.child('kapali_oturumlar').push().set({
      'masa': label,
      'urunler': items,
      'toplamTutar': total,
      'odemeTuru': method,
      'kapanisTarihi': DateTime.now().toIso8601String(),
    });
    await _shopRef.child('masalar/$key').remove();
  }

  void _openQuickOrderDialog(
    JsonMap masalarMap,
    JsonMap productsMap, {
    String? preselectedTableKey,
  }) {
    String selectedTable = preselectedTableKey ?? 'Masa_1';
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    int qty = 1;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Masaya Hızlı Ürün Ekle'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedTable,
                  decoration: const InputDecoration(
                    labelText: 'Masa Seçin',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (int i = 1; i <= 12; i++)
                      DropdownMenuItem(
                        value: 'Masa_$i',
                        child: Text('Masa $i'),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedTable = v);
                  },
                ),
                const SizedBox(height: 12),
                if (productsMap.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'Menüden Hızlı Seç',
                      border: OutlineInputBorder(),
                    ),
                    items: productsMap.entries.map((e) {
                      final p = e.value is Map ? e.value as Map : {};
                      return DropdownMenuItem(
                        value: e.key,
                        child: Text('${p['ad']} (${p['fiyat']} ₺)'),
                      );
                    }).toList(),
                    onChanged: (key) {
                      if (key != null && productsMap[key] is Map) {
                        final p = productsMap[key] as Map;
                        setModalState(() {
                          nameCtrl.text = p['ad']?.toString() ?? '';
                          priceCtrl.text = p['fiyat']?.toString() ?? '';
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Ürün Adı',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Birim Fiyat (₺)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton(
                      onPressed: qty > 1
                          ? () => setModalState(() => qty--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text('$qty',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    IconButton(
                      onPressed: () => setModalState(() => qty++),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final ad = nameCtrl.text.trim();
                final fiyat = num.tryParse(priceCtrl.text.trim()) ?? 0;
                if (ad.isEmpty || fiyat <= 0) return;

                await _addItemsToTable(
                  selectedTable.replaceAll('_', ' '),
                  [
                    {'ad': ad, 'fiyat': fiyat, 'adet': qty}
                  ],
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Masaya Ekle'),
            ),
          ],
        ),
      ),
    );
  }

  void _openMoveTableDialog(JsonMap masalarMap) {
    final activeKeys = masalarMap.keys.toList();
    if (activeKeys.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Taşınacak dolu masa bulunmuyor.')),
      );
      return;
    }
    String fromKey = activeKeys.first;
    String toKey = 'Masa_1';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Masa Taşı'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: fromKey,
                decoration: const InputDecoration(
                  labelText: 'Kaynak Masa (Dolu)',
                  border: OutlineInputBorder(),
                ),
                items: activeKeys
                    .map((k) => DropdownMenuItem(
                          value: k,
                          child: Text(k.replaceAll('_', ' ')),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => fromKey = v);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: toKey,
                decoration: const InputDecoration(
                  labelText: 'Hedef Masa',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (int i = 1; i <= 12; i++)
                    DropdownMenuItem(
                      value: 'Masa_$i',
                      child: Text('Masa $i'),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) setModalState(() => toKey = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (fromKey == toKey) return;
                final sourceData = masalarMap[fromKey];
                if (sourceData is Map) {
                  final updated = Map<String, dynamic>.from(sourceData);
                  updated['ad'] = toKey.replaceAll('_', ' ');
                  await _shopRef.child('masalar/$toKey').set(updated);
                  await _shopRef.child('masalar/$fromKey').remove();
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Taşı'),
            ),
          ],
        ),
      ),
    );
  }

  void _openAddExpenseDialog() {
    final descCtrl = TextEditingController();
    final amtCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kasadan Gider Ekle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(
                labelText: 'Gider Açıklaması (örn. Süt, Buz, Su)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Tutar (₺)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final aciklama = descCtrl.text.trim();
              final tutar = num.tryParse(amtCtrl.text.trim()) ?? 0;
              if (aciklama.isEmpty || tutar <= 0) return;

              await _shopRef.child('giderler').push().set({
                'aciklama': aciklama,
                'tutar': tutar,
                'tarih': DateTime.now().toIso8601String(),
              });
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuStockView(JsonMap productsMap) {
    if (productsMap.isEmpty) {
      return const Center(child: Text('Menüde kayıtlı ürün bulunamadı.'));
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: productsMap.entries.map((e) {
        final p = e.value is Map
            ? Map<String, dynamic>.from(e.value)
            : <String, dynamic>{};
        final inStock = p['stokta'] != false;
        return Card(
          color: Colors.white,
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          child: ListTile(
            title: Text(
              p['ad']?.toString() ?? '',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${p['fiyat'] ?? 0} ₺ • ${inStock ? "Stokta Mevcut" : "Tükendi"}',
            ),
            trailing: Switch(
              activeColor: const Color(0xFF10B981),
              value: inStock,
              onChanged: (v) => _shopRef
                  .child('menu/urunler/${e.key}')
                  .update({'stokta': v}),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEndOfDayView({
    required num dailyCash,
    required num dailyCard,
    required num dailyExpense,
    required num openTablesTotal,
    required int dailyClosedCount,
    required JsonMap closedMap,
    required JsonMap expensesMap,
  }) {
    final totalRevenue = dailyCash + dailyCard;
    final netCash = dailyCash - dailyExpense;
    final netTotal = totalRevenue - dailyExpense;
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);

    final closedList =
        closedMap.values.whereType().toList().reversed.toList();
    final todayExpenses = expensesMap.values
        .whereType()
        .where((e) => (e['tarih']?.toString() ?? '').startsWith(todayStr))
        .toList()
        .reversed
        .toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 850 ? 3 : 2;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: cols,
              childAspectRatio: constraints.maxWidth >= 850 ? 2.4 : 1.95,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: [
                _buildKpiCard(
                  title: 'Nakit Kasa',
                  value: '$dailyCash ₺',
                  subtitle: 'Nakit tahsilatlar',
                  icon: Icons.payments_rounded,
                  color: const Color(0xFF10B981),
                ),
                _buildKpiCard(
                  title: 'Kredi Kartı',
                  value: '$dailyCard ₺',
                  subtitle: 'POS cihazı çekimleri',
                  icon: Icons.credit_card_rounded,
                  color: const Color(0xFF3B82F6),
                ),
                _buildKpiCard(
                  title: 'Günlük Giderler',
                  value: '$dailyExpense ₺',
                  subtitle: '${todayExpenses.length} kalem çıkış',
                  icon: Icons.trending_down_rounded,
                  color: const Color(0xFFEF4444),
                ),
                _buildKpiCard(
                  title: 'Net Nakit (Çekmece)',
                  value: '$netCash ₺',
                  subtitle: 'Nakit - Giderler',
                  icon: Icons.account_balance_wallet_rounded,
                  color: const Color(0xFF8B5CF6),
                ),
                _buildKpiCard(
                  title: 'Açık Adisyonlar',
                  value: '$openTablesTotal ₺',
                  subtitle: 'Henüz kapatılmamış masa',
                  icon: Icons.hourglass_bottom_rounded,
                  color: const Color(0xFFF59E0B),
                ),
                _buildKpiCard(
                  title: 'Net Gün Sonu Cirosu',
                  value: '$netTotal ₺',
                  subtitle: '$dailyClosedCount kapanan adisyon',
                  icon: Icons.analytics_rounded,
                  color: const Color(0xFF0F172A),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    icon: const Icon(Icons.remove_circle_outline,
                        color: Colors.red),
                    label: const Text('Gider Ekle'),
                    onPressed: _openAddExpenseDialog,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    icon: const Icon(Icons.save_alt_rounded),
                    label: const Text('Gün Sonu Z-Raporu Kaydet'),
                    onPressed: () async {
                      await _shopRef.child('gun_sonu').push().set({
                        'tarih': DateTime.now().toIso8601String(),
                        'nakit': dailyCash,
                        'krediKarti': dailyCard,
                        'toplamCiro': totalRevenue,
                        'gider': dailyExpense,
                        'netNakit': netCash,
                        'netCiro': netTotal,
                        'kapananAdisyon': dailyClosedCount,
                      });
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                                Text('Gün sonu Z-Raporu veritabanına kaydedildi.'),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Bugünkü Gider Kalemleri',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (todayExpenses.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Bugün için girilmiş gider kaydı yok.',
                  style: TextStyle(color: Color(0xFF64748B)),
                ),
              )
            else
              ...todayExpenses.map((g) => Card(
                    color: Colors.white,
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: const BorderSide(color: Color(0xFFFECACA)),
                    ),
                    child: ListTile(
                      leading: const Icon(Icons.receipt_long,
                          color: Color(0xFFEF4444)),
                      title: Text(
                        g['aciklama']?.toString() ?? 'Gider',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        g['tarih']
                                ?.toString()
                                .replaceFirst('T', ' ')
                                .substring(0, 16) ??
                            '',
                      ),
                      trailing: Text(
                        '-${g['tutar'] ?? 0} ₺',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: Color(0xFFEF4444),
                        ),
                      ),
                    ),
                  )),
            const SizedBox(height: 16),
            const Text(
              'Son Kapanan Adisyonlar',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (closedList.isEmpty)
              const Text(
                'Henüz kapanmış adisyon kaydı yok.',
                style: TextStyle(color: Color(0xFF64748B)),
              )
            else
              ...closedList.take(20).map((c) => Card(
                    color: Colors.white,
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    child: ListTile(
                      title: Text(
                        '${c['masa'] ?? 'Masa'} • ${c['odemeTuru'] ?? ''}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        c['kapanisTarihi']
                                ?.toString()
                                .replaceFirst('T', ' ')
                                .substring(0, 16) ??
                            '',
                      ),
                      trailing: Text(
                        '${c['toplamTutar'] ?? 0} ₺',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    ),
                  )),
          ],
        );
      },
    );
  }
}