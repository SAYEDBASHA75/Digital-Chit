import 'package:flutter/material.dart';
import '../models/member_item.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  List<MemberItem> members = [];
  bool loading = true;
  final searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadMembers('');
  }

  Future<void> loadMembers(String query) async {
    setState(() => loading = true);
    final list = await ApiService.searchMembers(query);
    if (mounted) {
      setState(() {
        members = list;
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: RefreshIndicator(
        color: AppTheme.primaryLight,
        backgroundColor: AppTheme.surface,
        onRefresh: () => loadMembers(searchController.text),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Community Members',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 4),
            const Text(
              'View participants and chit organizers in the network',
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),

            // Search Bar
            TextField(
              controller: searchController,
              onChanged: (val) {
                Future.delayed(const Duration(milliseconds: 300), () {
                  if (val == searchController.text) {
                    loadMembers(val);
                  }
                });
              },
              decoration: InputDecoration(
                hintText: 'Search members by name or email...',
                prefixIcon: const Icon(Icons.search, color: AppTheme.primaryLight),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: AppTheme.textSecondary),
                        onPressed: () {
                          searchController.clear();
                          loadMembers('');
                        },
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 16),

            if (loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(color: AppTheme.primaryLight),
                ),
              )
            else if (members.isEmpty)
              Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: AppTheme.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                ),
                child: const Column(
                  children: [
                    Text('👥', style: TextStyle(fontSize: 40)),
                    SizedBox(height: 12),
                    Text(
                      'No Members Found',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Try searching for another keyword or invite investors.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              )
            else
              ...members.map((member) {
                final isAdmin = member.role.toLowerCase() == 'admin';

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: isAdmin
                            ? AppTheme.primary.withOpacity(0.3)
                            : AppTheme.accentCyan.withOpacity(0.2),
                        child: Text(
                          member.name.isNotEmpty ? member.name[0].toUpperCase() : 'M',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isAdmin ? AppTheme.primaryLight : AppTheme.accentCyan,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  member.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textPrimary,
                                    fontSize: 15,
                                  ),
                                ),
                                if (isAdmin) ...[
                                  const SizedBox(width: 6),
                                  const Text('👑', style: TextStyle(fontSize: 13)),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              member.email,
                              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isAdmin
                              ? AppTheme.primary.withOpacity(0.2)
                              : AppTheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isAdmin ? AppTheme.primaryLight : AppTheme.border,
                          ),
                        ),
                        child: Text(
                          isAdmin ? 'ADMIN' : 'MEMBER',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isAdmin ? AppTheme.primaryLight : AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
