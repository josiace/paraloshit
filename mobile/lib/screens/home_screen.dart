import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/app_state.dart';
import 'admin/admin_home_screen.dart';
import 'course/course_detail_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppState>().syncAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('CodeNaka'),
        actions: [
          if (state.isAdmin)
            IconButton(
              tooltip: 'Administration',
              icon: const Icon(Icons.admin_panel_settings_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AdminHomeScreen()),
              ),
            ),
          IconButton(
            tooltip: 'Mon profil',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => state.refresh(),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _StatusBanner(state: state)),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text('Mes cours', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ),
            ),
            if (state.courses.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyCourses(),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList.separated(
                  itemCount: state.courses.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final course = state.courses[index];
                    return _CourseCard(course: course);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final AppState state;
  const _StatusBanner({required this.state});

  @override
  Widget build(BuildContext context) {
    final offline = !state.isOnline;
    final pending = state.store.pendingCount;
    if (!offline && pending == 0 && !state.syncing) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: offline ? const Color(0x33FF7043) : const Color(0x3326C6DA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            state.syncing
                ? Icons.sync
                : offline
                    ? Icons.cloud_off
                    : Icons.cloud_done,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              state.syncing
                  ? 'Synchronisation…'
                  : offline
                      ? 'Mode hors ligne — $pending action(s) en attente de synchronisation'
                      : 'En ligne — $pending action(s) en attente',
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCourses extends StatelessWidget {
  const _EmptyCourses();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.school_outlined, size: 64, color: Colors.white24),
            const SizedBox(height: 16),
            const Text(
              'Aucun cours pour le moment',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.white54),
            ),
            const SizedBox(height: 8),
            const Text(
              'Connecte-toi à internet puis tire la page vers le bas pour télécharger les cours.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38),
            ),
          ],
        ),
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  final Course course;
  const _CourseCard({required this.course});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final done = course.lessons.where((l) => state.completedLessons.contains(l.id)).length;
    final total = course.lessons.length;
    final progress = total == 0 ? 0.0 : done / total;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0x337C4DFF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      course.language,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    Course.levelLabel(course.level),
                    style: const TextStyle(fontSize: 12, color: Colors.white54),
                  ),
                  const Spacer(),
                  Text('$done/$total leçons', style: const TextStyle(fontSize: 12, color: Colors.white54)),
                ],
              ),
              const SizedBox(height: 12),
              Text(course.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              if (course.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  course.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white54, fontSize: 13),
                ),
              ],
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(value: progress, minHeight: 6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
