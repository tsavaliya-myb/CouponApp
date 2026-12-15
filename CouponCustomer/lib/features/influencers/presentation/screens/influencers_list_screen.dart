import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../providers/influencers_provider.dart';
import '../widgets/creator_card.dart';

class InfluencersListScreen extends ConsumerStatefulWidget {
  const InfluencersListScreen({super.key});

  @override
  ConsumerState<InfluencersListScreen> createState() => _InfluencersListScreenState();
}

class _InfluencersListScreenState extends ConsumerState<InfluencersListScreen> {
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final influencersAsync = ref.watch(customerInfluencersProvider(_searchQuery));

    return Scaffold(
      backgroundColor: AppColors.dsSurface,
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Search — the shell already provides the screen header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (val) {
                  setState(() => _searchQuery = val);
                },
                decoration: InputDecoration(
                  hintText: 'Search influencers or niches...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: influencersAsync.when(
                data: (influencers) {
                  if (influencers.isEmpty) {
                    return const Center(child: Text('No influencers found.'));
                  }
                  return RefreshIndicator(
                    onRefresh: () => ref.refresh(
                      customerInfluencersProvider(_searchQuery).future,
                    ),
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: influencers.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final inf = influencers[index];
                        return CreatorCard(
                          creator: inf,
                          onTap: () =>
                              context.push('/influencer-detail/${inf['id']}'),
                        );
                      },
                    ),
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (e, st) => Center(child: Text('Error: $e')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
