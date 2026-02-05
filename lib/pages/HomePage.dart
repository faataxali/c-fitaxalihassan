import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../api/api.dart';
import '../controllers/auth_controller.dart';
import 'events_page.dart';
import 'profile_page.dart';
import 'bookings_page.dart';
import 'users_page.dart';
import '../widgets/booking_form.dart';
import '../widgets/event_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();
    final storage = GetStorage();
    final role = (storage.read<String>('role') ?? 'USER').toUpperCase();
    final isAdmin = role == 'ADMIN' || role == 'SUPERADMIN';
    final isSuperAdmin = role == 'SUPERADMIN';

    final tabs = isSuperAdmin
        ? const [
            _HomeTab(),
            UsersPage(),
            BookingsPage(),
            EventsPage(),
            ProfilePage(),
          ]
        : const [
            _HomeTab(),
            BookingsPage(),
            EventsPage(),
            ProfilePage(),
          ];

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: _BottomBar(
        isAdmin: isAdmin,
        isSuperAdmin: isSuperAdmin,
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: tabs[_currentIndex]),
            SizedBox(height: MediaQuery.of(context).padding.bottom),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: SizedBox(
        height: 0,
        width: 0,
        child: GestureDetector(
          onTap: authController.logout,
        ),
      ),
    );
  }
}

class _HomeTab extends StatefulWidget {
  const _HomeTab();

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  late Future<List<EventCardData>> _futureEvents;

  @override
  void initState() {
    super.initState();
    _futureEvents = _fetchEvents();
  }

  Future<List<EventCardData>> _fetchEvents() async {
    final data = await Api.get('events', auth: true) as Map<String, dynamic>;
    final rawEvents = (data['events'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    return rawEvents.map(_mapEvent).toList();
  }

  EventCardData _mapEvent(Map<String, dynamic> event) {
    final date = DateTime.tryParse(event['date']?.toString() ?? '');
    final rawCapacity = event['capacity'];
    final capacity = rawCapacity is int
        ? rawCapacity
        : int.tryParse(rawCapacity?.toString() ?? '') ?? 0;
    return EventCardData(
      id: (event['_id'] ?? '').toString(),
      title: (event['title'] ?? 'Event').toString(),
      description: (event['description'] ?? '').toString(),
      location: (event['location'] ?? 'Unknown').toString(),
      date: date,
      capacity: capacity,
    );
  }

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();
    final storage = GetStorage();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          Row(
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: Color(0xFF1E6AF7),
                child: Text(
                  'AK',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Welcome',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.black54,
                      ),
                    ),
                    Text(
                      storage.read<String>('name') ?? 'Guest',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: authController.logout,
                borderRadius: BorderRadius.circular(18),
                child: Ink(
                  height: 40,
                  width: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE6E6E6)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x11000000),
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.notifications_none,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search events',
                    filled: true,
                    fillColor: const Color(0xFFEFEFEF),
                    prefixIcon: const Icon(Icons.search, color: Colors.black45),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E6AF7),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.tune, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<EventCardData>>(
            future: _futureEvents,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      snapshot.error.toString().replaceFirst('Exception: ', ''),
                      style: const TextStyle(color: Colors.redAccent),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              final events = snapshot.data ?? [];
              if (events.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text('No events available.'),
                  ),
                );
              }
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: events.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  return EventCard(
                    data: events[index],
                    showImage: false,
                    showDescription: true,
                    showBookButton: true,
                    onBook: () async {
                      await openBookingForm(context, events[index]);
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}


class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      width: 56,
      decoration: const BoxDecoration(
        color: Color(0xFFEAF2FF),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: Color(0xFF1E6AF7)),
    );
  }
}


class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.isAdmin,
    required this.isSuperAdmin,
    required this.currentIndex,
    required this.onTap,
  });

  final bool isAdmin;
  final bool isSuperAdmin;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 12,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: isSuperAdmin
            ? [
                _BottomItem(
                  icon: Icons.home_filled,
                  label: 'Home',
                  active: currentIndex == 0,
                  onTap: () => onTap(0),
                ),
                _BottomItem(
                  icon: Icons.group_outlined,
                  label: 'Users',
                  active: currentIndex == 1,
                  onTap: () => onTap(1),
                ),
                _BottomItem(
                  icon: Icons.checklist,
                  label: 'Bookings',
                  active: currentIndex == 2,
                  onTap: () => onTap(2),
                ),
                _BottomItem(
                  icon: Icons.event_available_outlined,
                  label: 'Events',
                  active: currentIndex == 3,
                  onTap: () => onTap(3),
                ),
                _BottomItem(
                  icon: Icons.person_outline,
                  label: 'Profile',
                  active: currentIndex == 4,
                  onTap: () => onTap(4),
                ),
              ]
            : isAdmin
                ? [
                _BottomItem(
                  icon: Icons.home_filled,
                  label: 'Home',
                  active: currentIndex == 0,
                  onTap: () => onTap(0),
                ),
                _BottomItem(
                  icon: Icons.checklist,
                  label: 'Bookings',
                  active: currentIndex == 1,
                  onTap: () => onTap(1),
                ),
                _BottomItem(
                  icon: Icons.event_available_outlined,
                  label: 'Events',
                  active: currentIndex == 2,
                  onTap: () => onTap(2),
                ),
                _BottomItem(
                  icon: Icons.person_outline,
                  label: 'Profile',
                  active: currentIndex == 3,
                  onTap: () => onTap(3),
                ),
              ]
            : [
                _BottomItem(
                  icon: Icons.home_filled,
                  label: 'Home',
                  active: currentIndex == 0,
                  onTap: () => onTap(0),
                ),
                _BottomItem(
                  icon: Icons.checklist,
                  label: 'Bookings',
                  active: currentIndex == 1,
                  onTap: () => onTap(1),
                ),
                _BottomItem(
                  icon: Icons.event_available_outlined,
                  label: 'Events',
                  active: currentIndex == 2,
                  onTap: () => onTap(2),
                ),
                _BottomItem(
                  icon: Icons.person_outline,
                  label: 'Profile',
                  active: currentIndex == 3,
                  onTap: () => onTap(3),
                ),
              ],
      ),
    );
  }
}

class _BottomItem extends StatelessWidget {
  const _BottomItem({
    required this.icon,
    required this.label,
    this.active = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? const Color(0xFF1E6AF7) : Colors.black54;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
