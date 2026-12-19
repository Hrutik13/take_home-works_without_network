import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'form.dart';
import 'visit_store.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Visit> visits = [];
  bool loading = true;
  bool syncing = false;

  final SyncStub _syncStub = SyncStub();
  final Map<int, Timer> _retryTimers = {};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    for (final timer in _retryTimers.values) {
      timer.cancel();
    }
    super.dispose();
  }

  Future<void> _refresh() async {
    final freshVisits = await VisitStore.instance.today();
    if (mounted) {
      setState(() {
        visits = freshVisits;
        loading = false;
      });
    }
    _syncPending();
  }

  Future<void> _syncPending() async {
    if (syncing) return;
    syncing = true;

    try {
      final pendingIds = await VisitStore.instance.pendingIds();
      for (final id in pendingIds) {
        Visit? visit;
        for (final candidate in visits) {
          if (candidate.id == id) {
            visit = candidate;
            break;
          }
        }
        visit ??= await VisitStore.instance.getById(id);
        if (visit == null) continue;

        try {
          await _syncStub.send(visit);
          await VisitStore.instance.recordSyncAttempt(id, success: true);
          _retryTimers.remove(id)?.cancel();
        } catch (_) {
          await VisitStore.instance.recordSyncAttempt(id, success: false);
          final retryDelay = Duration(
            seconds: min(30, 2 << min(visit.attempts, 4)),
          );
          _retryTimers.putIfAbsent(
            id,
            () => Timer(retryDelay, () {
              _retryTimers.remove(id);
              _refresh();
            }),
          );
        }
      }
    } finally {
      syncing = false;
      if (mounted) await _refreshViewOnly();
    }
  }

  Future<void> _refreshViewOnly() async {
    final freshVisits = await VisitStore.instance.today();
    if (mounted) setState(() => visits = freshVisits);
  }

  Future<void> _addVisit() async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddVisitPage()),
    );
    if (added == true) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = visits.where((visit) => !visit.synced).length;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _buildTopBar(pendingCount),
                  const SizedBox(height: 28),
                  const Text(
                    'Good work\nout there.',
                    style: TextStyle(
                      fontSize: 38,
                      height: 1.04,
                      letterSpacing: -1.4,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 13),
                  const Text(
                    'Every visit, safely saved on this phone.',
                    style: TextStyle(color: Color(0xFF6D7770), fontSize: 15),
                  ),
                  const SizedBox(height: 25),
                  _buildRouteSummary(),
                  const SizedBox(height: 29),
                  _buildVisitsHeading(pendingCount),
                  const SizedBox(height: 10),
                  if (loading)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (visits.isEmpty)
                    _buildEmptyState()
                  else
                    ...visits.map(_buildVisitCard),
                  const SizedBox(height: 90),
                ]),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addVisit,
        backgroundColor: green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text(
          'Log a visit',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildTopBar(int pendingCount) {
    return Row(
      children: [
        const Icon(Icons.wb_sunny_outlined, color: green, size: 20),
        const SizedBox(width: 8),
        Text(
          _dateLabel(),
          style: const TextStyle(
            color: green,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            fontSize: 12,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFFE6ECE4),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Icon(
                pendingCount == 0
                    ? Icons.cloud_done_outlined
                    : Icons.cloud_upload_outlined,
                size: 15,
                color: green,
              ),
              const SizedBox(width: 6),
              Text(
                pendingCount == 0 ? 'All synced' : '$pendingCount to sync',
                style: const TextStyle(
                  fontSize: 12,
                  color: green,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRouteSummary() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ink,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TODAY’S ROUTE',
                  style: TextStyle(
                    color: Color(0xFFB8C9BC),
                    fontSize: 11,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${visits.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 38,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  visits.length == 1 ? 'shop visited' : 'shops visited',
                  style: const TextStyle(
                    color: Color(0xFFD1DBD4),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: const Color(0xFF2B453B),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.route_rounded,
              color: Color(0xFFA8D2B7),
              size: 28,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVisitsHeading(int pendingCount) {
    return Row(
      children: [
        const Text(
          'Your visits',
          style: TextStyle(color: ink, fontSize: 21, fontWeight: FontWeight.w700),
        ),
        const Spacer(),
        if (pendingCount > 0)
          TextButton.icon(
            onPressed: syncing ? null : _syncPending,
            icon: const Icon(Icons.sync, size: 17),
            label: const Text('Retry sync'),
          ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: const BoxDecoration(
              color: Color(0xFFEAF0E8),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.storefront_outlined, color: green),
          ),
          const SizedBox(height: 13),
          const Text(
            'A fresh day, a fresh route',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: ink,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Your first shop visit will show up here.',
            style: TextStyle(color: Color(0xFF748078), fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildVisitCard(Visit visit) {
    final statusColor = visit.synced ? green : const Color(0xFF996323);

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF0E8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: visit.photoPath == null
                ? const Icon(
                    Icons.storefront_outlined,
                    color: green,
                    size: 21,
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(
                      File(visit.photoPath!),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(
                            Icons.storefront_outlined,
                            color: green,
                            size: 21,
                          ),
                    ),
                  ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        visit.shop,
                        style: const TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 12,
                      color: Color(0xFF7C857E),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _date(visit.createdAt),
                      style: const TextStyle(
                        color: Color(0xFF7C857E),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Text(
                      _time(visit.createdAt),
                      style: const TextStyle(
                        color: Color(0xFF7C857E),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  visit.outcome,
                  style: const TextStyle(
                    color: Color(0xFF4D5A52),
                    fontSize: 13,
                  ),
                ),
                if (visit.note.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    visit.note,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF858D87),
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 9),
                Row(
                  children: [
                    Icon(
                      visit.synced ? Icons.check_circle : Icons.schedule,
                      size: 14,
                      color: visit.synced
                          ? green
                          : const Color(0xFFB17731),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      visit.synced
                          ? 'Synced'
                          : 'Saved on phone · waiting to sync',
                      style: TextStyle(
                        fontSize: 11,
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _dateLabel() {
    final now = DateTime.now();
    const weekdays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    const months = [
      'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
      'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
    ];

    return '${weekdays[now.weekday - 1]}  ·  '
        '${months[now.month - 1]} ${now.day}';
  }

  String _time(DateTime dateTime) {
    final hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour < 12 ? 'AM' : 'PM';

    return '$hour:$minute $period';
  }

  String _date(DateTime dateTime) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${months[dateTime.month - 1]} ${dateTime.day}, ${dateTime.year}';
  }
}
