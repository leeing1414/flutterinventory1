import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'tds_list_row.dart';
import 'tds_tab.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const InventoryApp());
}

class InventoryApp extends StatelessWidget {
  const InventoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '홈 소모품/청소 관리',
      theme: ThemeData(
        useMaterial3: true,
        // 토스 디자인 시스템의 주요 배경색(Toss Light Gray) 적용
        scaffoldBackgroundColor: const Color(0xFFF2F4F6),
        // 토스 디자인 시스템의 주 색상(Toss Blue) 적용
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3182F6)),
      ),
      home: const InventoryHomePage(),
    );
  }
}

class Consumable {
  const Consumable({
    required this.id,
    required this.name,
    required this.quantity,
    required this.location,
    required this.lowThreshold,
  });

  final String id;
  final String name;
  final int quantity;
  final String location;
  final int lowThreshold;

  bool get isLow => quantity <= lowThreshold;

  Consumable copyWith({
    String? id,
    String? name,
    int? quantity,
    String? location,
    int? lowThreshold,
  }) {
    return Consumable(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      location: location ?? this.location,
      lowThreshold: lowThreshold ?? this.lowThreshold,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'quantity': quantity,
    'location': location,
    'lowThreshold': lowThreshold,
  };

  factory Consumable.fromJson(Map<String, dynamic> json) {
    return Consumable(
      id: _str(json['id'], fallback: _newId()),
      name: _str(json['name'], fallback: ''),
      quantity: _int(json['quantity'], fallback: 0).clamp(0, 9999),
      location: _str(json['location'], fallback: ''),
      lowThreshold: _int(json['lowThreshold'], fallback: 3).clamp(1, 9999),
    );
  }
}

class CleaningTask {
  const CleaningTask({
    required this.id,
    required this.name,
    required this.location,
    required this.cycleDays,
    required this.lastDone,
  });

  final String id;
  final String name;
  final String location;
  final int cycleDays;
  final DateTime lastDone;

  DateTime get nextDue => _dateOnly(lastDone).add(Duration(days: cycleDays));

  int dueInDays(DateTime now) => nextDue.difference(_dateOnly(now)).inDays;

  CleaningTask copyWith({
    String? id,
    String? name,
    String? location,
    int? cycleDays,
    DateTime? lastDone,
  }) {
    return CleaningTask(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
      cycleDays: cycleDays ?? this.cycleDays,
      lastDone: lastDone ?? this.lastDone,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'location': location,
    'cycleDays': cycleDays,
    'lastDone': lastDone.toIso8601String(),
  };

  factory CleaningTask.fromJson(Map<String, dynamic> json) {
    return CleaningTask(
      id: _str(json['id'], fallback: _newId()),
      name: _str(json['name'], fallback: ''),
      location: _str(json['location'], fallback: ''),
      cycleDays: _int(json['cycleDays'], fallback: 30).clamp(1, 3650),
      lastDone: _date(json['lastDone']) ?? DateTime.now(),
    );
  }
}

class InventoryHomePage extends StatefulWidget {
  const InventoryHomePage({super.key});

  @override
  State<InventoryHomePage> createState() => _InventoryHomePageState();
}

class _InventoryHomePageState extends State<InventoryHomePage> {
  static const _itemsKey = 'home_items_v1';
  static const _tasksKey = 'home_tasks_v1';
  static const _storageTimeout = Duration(seconds: 5);

  int _tab = 0;
  bool _loading = true;
  bool _storageAvailable = true;
  bool _storageWarningShown = false;
  List<Consumable> _items = const [];
  List<CleaningTask> _tasks = const [];
  late final PageController _pageController; // 탭 슬라이드 애니메이션을 위한 컨트롤러

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _tab);
    _load();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    var nextItems = _seedItems();
    var nextTasks = _seedTasks();

    try {
      final prefs = await SharedPreferences.getInstance().timeout(
        _storageTimeout,
      );
      final loadedItems = _decodeItems(prefs.getString(_itemsKey));
      final loadedTasks = _decodeTasks(prefs.getString(_tasksKey));
      nextItems = loadedItems ?? nextItems;
      nextTasks = loadedTasks ?? nextTasks;

      if (loadedItems == null || loadedTasks == null) {
        await _persistToPrefs(prefs, nextItems, nextTasks);
      }
      _storageAvailable = true;
    } catch (error, stackTrace) {
      debugPrint('Storage load failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      _storageAvailable = false;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _items = nextItems;
      _tasks = nextTasks;
      _loading = false;
    });

    if (!_storageAvailable) {
      _showStorageWarningOnce();
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance().timeout(
        _storageTimeout,
      );
      await _persistToPrefs(prefs, _items, _tasks);
      _storageAvailable = true;
    } catch (error, stackTrace) {
      debugPrint('Storage save failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      _storageAvailable = false;
      _showStorageWarningOnce();
    }
  }

  Future<void> _persistToPrefs(
    SharedPreferences prefs,
    List<Consumable> items,
    List<CleaningTask> tasks,
  ) async {
    await Future.wait([
      prefs.setString(
        _itemsKey,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      ),
      prefs.setString(
        _tasksKey,
        jsonEncode(tasks.map((e) => e.toJson()).toList()),
      ),
    ]).timeout(_storageTimeout);
  }

  void _showStorageWarningOnce() {
    if (_storageWarningShown || !mounted) {
      return;
    }
    _storageWarningShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('로컬 저장소 접근에 실패했습니다. 브라우저 설정(시크릿/보안 제한)을 확인해주세요.'),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = _tab == 0
        ? '홈 현황'
        : _tab == 1
        ? '소모품 관리'
        : '청소 주기 관리';

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        // 앱바 배경색도 디자인 시스템에 맞춰 변경
        backgroundColor: const Color(0xFFF2F4F6),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          // IndexedStack 대신 PageView를 사용하여 화면 전환을 슬라이딩 애니메이션으로 처리
          : PageView(
              controller: _pageController,
              onPageChanged: (index) => setState(() => _tab = index),
              children: [_dashboard(), _itemTab(), _taskTab()],
            ),
      bottomNavigationBar: TdsTab(
        isBottomNavigation: true,
        selectedIndex: _tab,
        onChange: (v) {
          setState(() => _tab = v);
          _pageController.animateToPage(
            v,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          );
        },
        items: const [
          TdsTabItem(
            icon: Icons.dashboard_outlined,
            activeIcon: Icons.dashboard,
            label: '대시보드',
          ),
          TdsTabItem(
            icon: Icons.inventory_2_outlined,
            activeIcon: Icons.inventory_2,
            label: '소모품',
          ),
          TdsTabItem(
            icon: Icons.cleaning_services_outlined,
            activeIcon: Icons.cleaning_services,
            label: '청소',
          ),
        ],
      ),
      floatingActionButton: _tab == 1
          ? FloatingActionButton.extended(
              onPressed: () => _editItem(),
              icon: const Icon(Icons.add),
              label: const Text('소모품 추가'),
            )
          : _tab == 2
          ? FloatingActionButton.extended(
              onPressed: () => _editTask(),
              icon: const Icon(Icons.add),
              label: const Text('청소 항목 추가'),
            )
          : null,
    );
  }

  Widget _dashboard() {
    final now = DateTime.now();
    final lows = _items.where((e) => e.isLow).toList()
      ..sort((a, b) => a.quantity.compareTo(b.quantity));
    final urgents = _tasks.where((e) => e.dueInDays(now) <= 7).toList()
      ..sort((a, b) => a.dueInDays(now).compareTo(b.dueInDays(now)));
    final byLocation = <String, int>{};
    for (final item in _items) {
      byLocation.update(item.location, (v) => v + 1, ifAbsent: () => 1);
    }

    Widget metric(
      String label,
      String value,
      String sub,
      IconData icon,
      Color color,
    ) {
      return Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: color),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.blueGrey.shade700,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                  ),
                ),
                Text(
                  sub,
                  style: TextStyle(
                    color: Colors.blueGrey.shade600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget sectionTitle(String text) => Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 8, top: 6),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
      ),
    );

    Widget empty(String text) => Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(text, style: TextStyle(color: Colors.blueGrey.shade600)),
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
      children: [
        Row(
          children: [
            metric(
              '소모품',
              '${_items.length}개',
              '부족 ${lows.length}개',
              Icons.inventory_2_rounded,
              // 주요 지표 아이콘에 토스 블루 색상 부여
              const Color(0xFF3182F6),
            ),
            const SizedBox(width: 12),
            metric(
              '청소 일정',
              '${_tasks.length}개',
              '긴급 ${urgents.length}개',
              Icons.schedule_rounded,
              const Color(0xFF0C8E6B),
            ),
          ],
        ),
        sectionTitle('부족한 소모품'),
        if (lows.isEmpty)
          empty('현재 부족한 소모품이 없습니다.')
        else
          ...lows
              .take(4)
              .map(
                (e) => Card(
                  child: TdsListRow(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    left: const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFB45309),
                      size: 28,
                    ),
                    contents: TdsListRowTexts(
                      top: e.name,
                      bottom: '${e.location} · 최소 ${e.lowThreshold}개',
                    ),
                    right: Text(
                      '${e.quantity}개',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),
        sectionTitle('청소 일정 알림'),
        if (urgents.isEmpty)
          empty('7일 이내 청소 예정 항목이 없습니다.')
        else
          ...urgents.take(4).map((e) {
            final days = e.dueInDays(now);
            return Card(
              child: TdsListRow(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                left: Icon(
                  Icons.cleaning_services_rounded,
                  color: _dueColor(days),
                  size: 28,
                ),
                contents: TdsListRowTexts(
                  top: e.name,
                  bottom: '${e.location} · 다음 ${_fmtDate(e.nextDue)}',
                ),
                right: _dueChip(days),
              ),
            );
          }),
        sectionTitle('위치별 소모품 수'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: byLocation.isEmpty
                ? Text(
                    '등록된 위치가 없습니다.',
                    style: TextStyle(color: Colors.blueGrey.shade600),
                  )
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: byLocation.entries
                        .map(
                          (e) => Chip(
                            label: Text('${e.key} ${e.value}개'),
                            avatar: const Icon(Icons.place, size: 16),
                          ),
                        )
                        .toList(),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _itemTab() {
    final items = _items.toList()..sort((a, b) => a.name.compareTo(b.name));

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          child: TdsListRow(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            left: Icon(
              item.isLow
                  ? Icons.warning_amber_rounded
                  : Icons.inventory_2_rounded,
              color: item.isLow
                  ? const Color(0xFFB45309)
                  // 정상 상태일 때 토스 블루 색상 적용
                  : const Color(0xFF3182F6),
              size: 28,
            ),
            contents: TdsListRowTexts(
              top: item.name,
              bottom: '${item.location} · 최소 ${item.lowThreshold}개',
            ),
            right: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: () => _changeQty(item, -1),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '${item.quantity}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                IconButton(
                  onPressed: () => _changeQty(item, 1),
                  icon: const Icon(Icons.add_circle_outline),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) =>
                      v == 'edit' ? _editItem(item: item) : _deleteItem(item),
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('수정')),
                    PopupMenuItem(value: 'delete', child: Text('삭제')),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _taskTab() {
    final now = DateTime.now();
    final tasks = _tasks.toList()
      ..sort((a, b) => a.dueInDays(now).compareTo(b.dueInDays(now)));

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
      itemCount: tasks.length,
      itemBuilder: (context, index) {
        final task = tasks[index];
        final days = task.dueInDays(now);
        return Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 6, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TdsListRow(
                  padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
                  left: Icon(
                    Icons.cleaning_services_rounded,
                    color: _dueColor(days),
                    size: 28,
                  ),
                  contents: TdsListRowTexts(
                    top: task.name,
                    bottom: '${task.location} · 주기 ${task.cycleDays}일',
                  ),
                  right: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _dueChip(days),
                      PopupMenuButton<String>(
                        onSelected: (v) => v == 'edit'
                            ? _editTask(task: task)
                            : _deleteTask(task),
                        itemBuilder: (context) => const [
                          PopupMenuItem(value: 'edit', child: Text('수정')),
                          PopupMenuItem(value: 'delete', child: Text('삭제')),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '최근 청소 ${_fmtDate(task.lastDone)} · 다음 청소 ${_fmtDate(task.nextDue)}',
                    style: TextStyle(color: Colors.blueGrey.shade600),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _markDone(task),
                      icon: const Icon(Icons.task_alt),
                      label: const Text('오늘 청소 완료로 기록'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _editItem({Consumable? item}) async {
    final nameCtrl = TextEditingController(text: item?.name ?? '');
    final qtyCtrl = TextEditingController(
      text: item?.quantity.toString() ?? '1',
    );
    final locationCtrl = TextEditingController(text: item?.location ?? '주방 서랍');
    final lowCtrl = TextEditingController(
      text: item?.lowThreshold.toString() ?? '3',
    );

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            18,
            16,
            MediaQuery.viewInsetsOf(ctx).bottom + 18,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item == null ? '소모품 추가' : '소모품 수정',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              _field('이름', nameCtrl, '예: 면봉'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _field('수량', qtyCtrl, '예: 10', num: true)),
                  const SizedBox(width: 10),
                  Expanded(child: _field('부족 기준', lowCtrl, '예: 3', num: true)),
                ],
              ),
              const SizedBox(height: 10),
              _field('보관 위치', locationCtrl, '예: 욕실 수납장'),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('취소'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        final name = nameCtrl.text.trim();
                        final qty = int.tryParse(qtyCtrl.text.trim());
                        final low = int.tryParse(lowCtrl.text.trim());
                        final loc = locationCtrl.text.trim();
                        if (name.isEmpty || loc.isEmpty) {
                          return _snack('이름/위치를 입력해주세요.');
                        }
                        if (qty == null || qty < 0) {
                          return _snack('수량은 0 이상이어야 합니다.');
                        }
                        if (low == null || low <= 0) {
                          return _snack('부족 기준은 1 이상이어야 합니다.');
                        }
                        Navigator.pop(ctx, {
                          'name': name,
                          'qty': qty,
                          'low': low,
                          'loc': loc,
                        });
                      },
                      child: Text(item == null ? '추가' : '수정'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );

    if (result == null) return;

    setState(() {
      if (item == null) {
        _items = [
          ..._items,
          Consumable(
            id: _newId(),
            name: result['name'] as String,
            quantity: result['qty'] as int,
            location: result['loc'] as String,
            lowThreshold: result['low'] as int,
          ),
        ];
      } else {
        _items = _items
            .map(
              (e) => e.id == item.id
                  ? e.copyWith(
                      name: result['name'] as String,
                      quantity: result['qty'] as int,
                      location: result['loc'] as String,
                      lowThreshold: result['low'] as int,
                    )
                  : e,
            )
            .toList();
      }
    });

    await _save();
  }

  Future<void> _editTask({CleaningTask? task}) async {
    final nameCtrl = TextEditingController(text: task?.name ?? '');
    final locationCtrl = TextEditingController(text: task?.location ?? '주방');
    final cycleCtrl = TextEditingController(
      text: task?.cycleDays.toString() ?? '30',
    );
    DateTime selectedDate = _dateOnly(task?.lastDone ?? DateTime.now());

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                18,
                16,
                MediaQuery.viewInsetsOf(ctx).bottom + 18,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task == null ? '청소 항목 추가' : '청소 항목 수정',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _field('가전/영역 이름', nameCtrl, '예: 냉장고 내부'),
                  const SizedBox(height: 10),
                  _field('위치', locationCtrl, '예: 거실'),
                  const SizedBox(height: 10),
                  _field('청소 주기(일)', cycleCtrl, '예: 30', num: true),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text('최근 청소일: ${_fmtDate(selectedDate)}'),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            setModalState(
                              () => selectedDate = _dateOnly(picked),
                            );
                          }
                        },
                        icon: const Icon(Icons.calendar_month),
                        label: const Text('날짜 선택'),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('취소'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            final name = nameCtrl.text.trim();
                            final loc = locationCtrl.text.trim();
                            final cycle = int.tryParse(cycleCtrl.text.trim());
                            if (name.isEmpty || loc.isEmpty) {
                              return _snack('이름/위치를 입력해주세요.');
                            }
                            if (cycle == null || cycle <= 0) {
                              return _snack('청소 주기는 1 이상이어야 합니다.');
                            }
                            Navigator.pop(ctx, {
                              'name': name,
                              'loc': loc,
                              'cycle': cycle,
                              'date': selectedDate,
                            });
                          },
                          child: Text(task == null ? '추가' : '수정'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (result == null) return;

    setState(() {
      if (task == null) {
        _tasks = [
          ..._tasks,
          CleaningTask(
            id: _newId(),
            name: result['name'] as String,
            location: result['loc'] as String,
            cycleDays: result['cycle'] as int,
            lastDone: result['date'] as DateTime,
          ),
        ];
      } else {
        _tasks = _tasks
            .map(
              (e) => e.id == task.id
                  ? e.copyWith(
                      name: result['name'] as String,
                      location: result['loc'] as String,
                      cycleDays: result['cycle'] as int,
                      lastDone: result['date'] as DateTime,
                    )
                  : e,
            )
            .toList();
      }
    });

    await _save();
  }

  Future<void> _changeQty(Consumable item, int delta) async {
    final next = max(0, item.quantity + delta);
    if (next == item.quantity) return;

    setState(() {
      _items = _items
          .map((e) => e.id == item.id ? e.copyWith(quantity: next) : e)
          .toList();
    });
    await _save();
  }

  Future<void> _markDone(CleaningTask task) async {
    setState(() {
      _tasks = _tasks
          .map(
            (e) => e.id == task.id ? e.copyWith(lastDone: DateTime.now()) : e,
          )
          .toList();
    });
    await _save();
    _snack('"${task.name}" 청소 완료로 기록했습니다.');
  }

  Future<void> _deleteItem(Consumable item) async {
    setState(() => _items = _items.where((e) => e.id != item.id).toList());
    await _save();
    _snack('소모품 "${item.name}"을 삭제했습니다.');
  }

  Future<void> _deleteTask(CleaningTask task) async {
    setState(() => _tasks = _tasks.where((e) => e.id != task.id).toList());
    await _save();
    _snack('청소 항목 "${task.name}"을 삭제했습니다.');
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _field(
    String label,
    TextEditingController c,
    String hint, {
    bool num = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.blueGrey.shade700,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 5),
        TextField(
          controller: c,
          keyboardType: num ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: const Color(0xFFF0F4FA),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _dueChip(int days) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _dueBg(days),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        _dueLabel(days),
        style: TextStyle(color: _dueColor(days), fontWeight: FontWeight.w700),
      ),
    );
  }

  List<Consumable>? _decodeItems(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final list = jsonDecode(raw);
      if (list is! List) return null;
      return list
          .whereType<Map>()
          .map((e) => Consumable.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => e.name.trim().isNotEmpty)
          .toList();
    } catch (_) {
      return null;
    }
  }

  List<CleaningTask>? _decodeTasks(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final list = jsonDecode(raw);
      if (list is! List) return null;
      return list
          .whereType<Map>()
          .map((e) => CleaningTask.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => e.name.trim().isNotEmpty)
          .toList();
    } catch (_) {
      return null;
    }
  }

  List<Consumable> _seedItems() => [
    Consumable(
      id: _newId(),
      name: '일회용 젓가락',
      quantity: 32,
      location: '주방 서랍',
      lowThreshold: 10,
    ),
    Consumable(
      id: _newId(),
      name: '면봉',
      quantity: 9,
      location: '욕실 수납장',
      lowThreshold: 6,
    ),
    Consumable(
      id: _newId(),
      name: '수세미',
      quantity: 2,
      location: '싱크대 하부장',
      lowThreshold: 2,
    ),
    Consumable(
      id: _newId(),
      name: '종이컵',
      quantity: 45,
      location: '팬트리',
      lowThreshold: 15,
    ),
  ];

  List<CleaningTask> _seedTasks() {
    final now = DateTime.now();
    return [
      CleaningTask(
        id: _newId(),
        name: '냉장고 내부',
        location: '주방',
        cycleDays: 30,
        lastDone: now.subtract(const Duration(days: 24)),
      ),
      CleaningTask(
        id: _newId(),
        name: '에어컨 필터',
        location: '거실',
        cycleDays: 45,
        lastDone: now.subtract(const Duration(days: 39)),
      ),
      CleaningTask(
        id: _newId(),
        name: '세탁기 배수필터',
        location: '다용도실',
        cycleDays: 30,
        lastDone: now.subtract(const Duration(days: 8)),
      ),
    ];
  }
}

int _int(dynamic raw, {required int fallback}) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  if (raw is String) return int.tryParse(raw) ?? fallback;
  return fallback;
}

String _str(dynamic raw, {required String fallback}) {
  if (raw is String && raw.trim().isNotEmpty) return raw;
  return fallback;
}

DateTime? _date(dynamic raw) {
  if (raw is! String) return null;
  try {
    return DateTime.parse(raw);
  } catch (_) {
    return null;
  }
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String _fmtDate(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y.$m.$day';
}

String _dueLabel(int days) {
  if (days < 0) return 'D+${days.abs()}';
  if (days == 0) return 'D-Day';
  return 'D-$days';
}

Color _dueColor(int days) {
  if (days < 0) return const Color(0xFFB91C1C);
  if (days <= 7) return const Color(0xFFB45309);
  return const Color(0xFF166534);
}

Color _dueBg(int days) {
  if (days < 0) return const Color(0xFFFFEAEB);
  if (days <= 7) return const Color(0xFFFFF3E8);
  return const Color(0xFFEAF9EF);
}

final _rand = Random();
String _newId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${_rand.nextInt(1 << 32)}';
