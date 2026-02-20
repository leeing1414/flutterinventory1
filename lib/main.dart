import 'package:flutter/material.dart';

void main() {
  runApp(const HomeInventoryApp());
}

class Consumable {
  String name;
  int quantity;
  String location;

  Consumable({
    required this.name,
    required this.quantity,
    required this.location,
  });
}

class Appliance {
  String name;
  DateTime lastCleaned;
  int cycleDays;

  Appliance({
    required this.name,
    required this.lastCleaned,
    required this.cycleDays,
  });

  DateTime get nextCleanDate => lastCleaned.add(Duration(days: cycleDays));

  int get daysRemaining {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final next = DateTime(
      nextCleanDate.year,
      nextCleanDate.month,
      nextCleanDate.day,
    );
    return next.difference(today).inDays;
  }
}

class AppColors {
  static const Color background = Color(0xFFF2F4F6); // 옅은 회색 배경
  static const Color white = Color(0xFFFFFFFF);
  static const Color blue = Color(0xFF3182F6); // 토스 블루
  static const Color red = Color(0xFFF04452); // 토스 레드
  static const Color textPrimary = Color(0xFF191F28); // 짙은 텍스트
  static const Color textSecondary = Color(0xFF8B95A1); // 옅은 텍스트
  static const Color grey100 = Color(0xFFF2F4F6);
  static const Color grey200 = Color(0xFFE5E8EB);
  static const Color grey300 = Color(0xFFD1D6DB);
}

class HomeInventoryApp extends StatelessWidget {
  const HomeInventoryApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Home Inventory',
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.blue,
          primary: AppColors.blue,
          background: AppColors.background,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.background,
          elevation: 0,
          centerTitle: false,
          iconTheme: IconThemeData(color: AppColors.textPrimary),
          titleTextStyle: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: AppColors.textPrimary, fontSize: 16),
          bodyMedium: TextStyle(color: AppColors.textPrimary, fontSize: 14),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: AppColors.white,
          selectedItemColor: AppColors.textPrimary,
          unselectedItemColor: AppColors.textSecondary,
          showSelectedLabels: true,
          showUnselectedLabels: true,
          elevation: 16,
          type: BottomNavigationBarType.fixed,
        ),
        useMaterial3: true,
      ),
      home: const DashboardScreen(),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  // 샘플 데이터
  final List<Consumable> _consumables = [
    Consumable(name: '일회용 젓가락', quantity: 15, location: '주방 서랍장'),
    Consumable(name: '종이컵', quantity: 50, location: '거실 찬장'),
    Consumable(name: '면봉', quantity: 5, location: '화장실 수납장'),
    Consumable(name: '수세미', quantity: 1, location: '다용도실'),
  ];

  final List<Appliance> _appliances = [
    Appliance(
      name: '냉장고',
      lastCleaned: DateTime.now().subtract(const Duration(days: 40)),
      cycleDays: 30,
    ),
    Appliance(
      name: '에어컨 필터',
      lastCleaned: DateTime.now().subtract(const Duration(days: 10)),
      cycleDays: 60,
    ),
    Appliance(
      name: '세탁기 통세척',
      lastCleaned: DateTime.now().subtract(const Duration(days: 20)),
      cycleDays: 30,
    ),
  ];

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> _screens = [
      _buildHomeOverview(),
      _buildConsumablesList(),
      _buildAppliancesList(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _currentIndex == 0
              ? '우리집 관리'
              : _currentIndex == 1
              ? '소모품 관리'
              : '가전 청소 관리',
        ),
      ),
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: '홈'),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_rounded),
            label: '소모품',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.cleaning_services_rounded),
            label: '가전',
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 24, right: 24, top: 32, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          letterSpacing: -0.5,
        ),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildHomeOverview() {
    final lowConsumables = _consumables.where((c) => c.quantity <= 5).toList();
    final urgentAppliances = _appliances
        .where((a) => a.daysRemaining <= 7)
        .toList();

    return ListView(
      children: [
        _buildSectionTitle('부족한 소모품'),
        if (lowConsumables.isEmpty)
          _buildCard(
            child: const Padding(
              padding: EdgeInsets.all(24.0),
              child: Text(
                '부족한 소모품이 없어요',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
              ),
            ),
          )
        else
          ...lowConsumables.map(
            (c) => _buildCard(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 8,
                ),
                title: Text(
                  c.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  c.location,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                trailing: Text(
                  '${c.quantity}개',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    color: AppColors.red,
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        _buildSectionTitle('청소 임박 가전'),
        if (urgentAppliances.isEmpty)
          _buildCard(
            child: const Padding(
              padding: EdgeInsets.all(24.0),
              child: Text(
                '청소가 임박한 가전이 없어요',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
              ),
            ),
          )
        else
          ...urgentAppliances.map((a) {
            final isOverdue = a.daysRemaining < 0;
            return _buildCard(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 8,
                ),
                title: Text(
                  a.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  '주기: ${a.cycleDays}일',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                trailing: Text(
                  isOverdue
                      ? 'D+${a.daysRemaining.abs()}'
                      : 'D-${a.daysRemaining}',
                  style: TextStyle(
                    color: isOverdue ? AppColors.red : AppColors.blue,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
              ),
            );
          }),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildConsumablesList() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(top: 16, bottom: 100),
            itemCount: _consumables.length,
            itemBuilder: (context, index) {
              final c = _consumables[index];
              return _buildCard(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.name,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              c.location,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildStepperButton(
                            icon: Icons.remove,
                            onPressed: () {
                              setState(() {
                                if (c.quantity > 0) c.quantity--;
                              });
                            },
                          ),
                          SizedBox(
                            width: 36,
                            child: Text(
                              '${c.quantity}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          _buildStepperButton(
                            icon: Icons.add,
                            onPressed: () {
                              setState(() {
                                c.quantity++;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        _buildBottomButton('소모품 추가하기', () => _showAddConsumableBottomSheet()),
      ],
    );
  }

  Widget _buildStepperButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: AppColors.grey200,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 20, color: AppColors.textPrimary),
      ),
    );
  }

  Widget _buildAppliancesList() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(top: 16, bottom: 100),
            itemCount: _appliances.length,
            itemBuilder: (context, index) {
              final a = _appliances[index];
              final days = a.daysRemaining;
              final isOverdue = days < 0;
              return _buildCard(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            a.name,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            isOverdue ? 'D+${days.abs()}' : 'D-$days',
                            style: TextStyle(
                              color: isOverdue ? AppColors.red : AppColors.blue,
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '청소 주기: ${a.cycleDays}일',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '최근 청소: ${a.lastCleaned.year}.${a.lastCleaned.month.toString().padLeft(2, '0')}.${a.lastCleaned.day.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: TextButton(
                          onPressed: () {
                            setState(() {
                              a.lastCleaned = DateTime.now();
                            });
                          },
                          style: TextButton.styleFrom(
                            backgroundColor: AppColors.grey100,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            '청소 완료',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        _buildBottomButton('가전 추가하기', () => _showAddApplianceBottomSheet()),
      ],
    );
  }

  Widget _buildBottomButton(String text, VoidCallback onPressed) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(left: 20, right: 20, bottom: 32, top: 16),
      decoration: const BoxDecoration(color: AppColors.background),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.blue,
          foregroundColor: AppColors.white,
          minimumSize: const Size.fromHeight(56),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  void _showAddConsumableBottomSheet() {
    final nameCtrl = TextEditingController();
    final qtyCtrl = TextEditingController();
    final locCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 32,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '새 소모품 추가',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 24),
              _buildTossTextField(
                controller: nameCtrl,
                label: '이름',
                hint: '예) 면봉',
              ),
              const SizedBox(height: 16),
              _buildTossTextField(
                controller: qtyCtrl,
                label: '개수',
                hint: '예) 10',
                isNumber: true,
              ),
              const SizedBox(height: 16),
              _buildTossTextField(
                controller: locCtrl,
                label: '보관 위치',
                hint: '예) 화장실 수납장',
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    final qty = int.tryParse(qtyCtrl.text) ?? 1;
                    setState(() {
                      _consumables.add(
                        Consumable(
                          name: nameCtrl.text,
                          quantity: qty,
                          location: locCtrl.text,
                        ),
                      );
                    });
                    Navigator.of(ctx).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.blue,
                    foregroundColor: AppColors.white,
                    minimumSize: const Size.fromHeight(56),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    '확인',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }

  void _showAddApplianceBottomSheet() {
    final nameCtrl = TextEditingController();
    final cycleCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 32,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '새 가전 추가',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 24),
              _buildTossTextField(
                controller: nameCtrl,
                label: '가전 이름',
                hint: '예) 에어컨 필터',
              ),
              const SizedBox(height: 16),
              _buildTossTextField(
                controller: cycleCtrl,
                label: '청소 주기(일)',
                hint: '예) 30',
                isNumber: true,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    final cycle = int.tryParse(cycleCtrl.text) ?? 30;
                    setState(() {
                      _appliances.add(
                        Appliance(
                          name: nameCtrl.text,
                          lastCleaned: DateTime.now(),
                          cycleDays: cycle,
                        ),
                      );
                    });
                    Navigator.of(ctx).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.blue,
                    foregroundColor: AppColors.white,
                    minimumSize: const Size.fromHeight(56),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    '확인',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTossTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    bool isNumber = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: const TextStyle(
            fontSize: 16,
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppColors.grey300),
            filled: true,
            fillColor: AppColors.grey100,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }
}
