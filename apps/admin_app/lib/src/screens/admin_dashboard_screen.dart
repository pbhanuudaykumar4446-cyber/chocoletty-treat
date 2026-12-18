import 'package:chocoletty_core/chocoletty_core.dart';
import 'package:flutter/material.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
    super.key,
    required this.store,
    required this.onNavigateTab,
  });

  final ChocolettyStore store;
  final ValueChanged<int> onNavigateTab;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late final TextEditingController _videoTitleCtrl;
  late final TextEditingController _videoSubCtrl;
  late final TextEditingController _videoFileCtrl;

  final _reelTitleCtrl = TextEditingController();
  final _reelFileCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final v = widget.store.heroVideo;
    _videoTitleCtrl = TextEditingController(text: v.title);
    _videoSubCtrl = TextEditingController(text: v.subtitle);
    _videoFileCtrl = TextEditingController(text: v.fileName ?? '');
  }

  @override
  void dispose() {
    _videoTitleCtrl.dispose();
    _videoSubCtrl.dispose();
    _videoFileCtrl.dispose();
    _reelTitleCtrl.dispose();
    _reelFileCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final heroVideo = store.heroVideo;
    final lowStock = store.ingredients.where((i) => i.isLowStock).toList();
    final sealingBatches = store.batches
        .where((b) =>
            b.stage == ProductionStage.foilSealingAndStamp ||
            b.stage == ProductionStage.qualityVerified)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Chocoletty Admin'),
            Text(
              'Storefront Video, Products, Making & Sealing Control',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: ChocolettyColors.mutedText,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 900 ? 4 : 2;
              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: cols,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: cols == 4 ? 1.45 : 1.35,
                children: [
                  MetricSummaryCard(
                    title: 'Sales Revenue',
                    value: formatInr(store.totalRevenueInr),
                    subtitle: '${store.orders.length} orders recorded',
                    icon: Icons.currency_rupee_rounded,
                    accentColor: ChocolettyColors.cocoaDark,
                  ),
                  MetricSummaryCard(
                    title: 'New Arrivals',
                    value: '${store.newArrivals.length}',
                    subtitle: '${store.products.length} total products',
                    icon: Icons.fiber_new_rounded,
                    accentColor: ChocolettyColors.berrySeal,
                  ),
                  MetricSummaryCard(
                    title: 'Active Batches',
                    value: '${store.activeBatchesCount}',
                    subtitle: '${store.sealingQueueCount} in sealing/QA',
                    icon: Icons.factory_rounded,
                    accentColor: ChocolettyColors.caramelGold,
                  ),
                  MetricSummaryCard(
                    title: 'Seal Pass Rate',
                    value: '${store.sealPassRatePercent.toStringAsFixed(0)}%',
                    subtitle: 'Tamper-evident QA',
                    icon: Icons.verified_user_rounded,
                    accentColor: ChocolettyColors.mintVerified,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),

          // Admin Background Video Manager (User App Hero Video with Sound)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.video_library_rounded,
                        color: ChocolettyColors.cocoaDark,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'User App Background Video (With Sound)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: ChocolettyColors.cocoaDark,
                          ),
                        ),
                      ),
                      Switch(
                        value: heroVideo.isActive,
                        onChanged: (v) => store.updateHeroVideo(isActive: v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Upload or set a promo video here — it plays automatically in the background of the User App storefront with sound.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: ChocolettyColors.mutedText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _videoFileCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Video File / URL (.mp4 / .webm)',
                      prefixIcon: Icon(Icons.upload_file_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _videoTitleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Hero Banner Title',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _videoSubCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Hero Banner Subtitle',
                    ),
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Play Video With Sound in User Panel'),
                    subtitle: Text(
                      heroVideo.soundEnabled
                          ? 'Audio ON by default'
                          : 'Muted in background',
                    ),
                    value: heroVideo.soundEnabled,
                    onChanged: (v) => store.updateHeroVideo(soundEnabled: v),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => widget.onNavigateTab(3),
                        icon: const Icon(Icons.add_box_outlined, size: 18),
                        label: const Text('Manage Products & New Arrivals'),
                      ),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: () {
                          store.updateHeroVideo(
                            fileName: _videoFileCtrl.text.trim().isEmpty
                                ? 'chocoletty_atelier_reel.mp4'
                                : _videoFileCtrl.text.trim(),
                            videoSource: _videoFileCtrl.text.trim(),
                            title: _videoTitleCtrl.text.trim(),
                            subtitle: _videoSubCtrl.text.trim(),
                            isActive: true,
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Background video published to User App!',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.publish_rounded, size: 18),
                        label: const Text('Publish Video'),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Text(
                    'Reels Playlist Queue (${store.activeReels.length} Active — plays back-to-back)',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: ChocolettyColors.cocoaDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...store.reels.map(
                    (r) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.movie_creation_outlined),
                      title: Text(
                        r.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(r.fileName),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: r.isActive,
                            onChanged: (_) => store.toggleReelActive(r.id),
                          ),
                          IconButton(
                            onPressed: () => store.removeReelVideo(r.id),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _reelTitleCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Next Reel Title',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _reelFileCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Reel Video File (.mp4)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          if (_reelTitleCtrl.text.trim().isEmpty) return;
                          store.addReelVideo(
                            ReelVideoItem(
                              id: 'reel-${DateTime.now().microsecondsSinceEpoch}',
                              title: _reelTitleCtrl.text.trim(),
                              subtitle: 'Queued in Reels playlist',
                              fileName: _reelFileCtrl.text.trim().isEmpty
                                  ? 'new_reel.mp4'
                                  : _reelFileCtrl.text.trim(),
                            ),
                          );
                          _reelTitleCtrl.clear();
                          _reelFileCtrl.clear();
                        },
                        child: const Text('+ Add Reel'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),
          Row(
            children: [
              const Text(
                'Sealing & QA Station Queue',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: ChocolettyColors.cocoaDark,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => widget.onNavigateTab(1),
                child: const Text('Open Full Pipeline'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (sealingBatches.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No batches currently waiting at the sealing station.',
                  style: TextStyle(color: ChocolettyColors.mutedText),
                ),
              ),
            )
          else
            ...sealingBatches.map(
              (batch) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${batch.batchCode} • ${batch.recipeName}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: ChocolettyColors.cocoaDark,
                                ),
                              ),
                            ),
                            StatusPill(
                              label: batch.stage.label,
                              color: ChocolettyColors.berrySeal,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${batch.targetUnits} units • ${batch.sealType.label} • Chocolatier: ${batch.assignedChocolatier}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: ChocolettyColors.mutedText,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            StatusPill(
                              label:
                                  '${batch.temperTempC.toStringAsFixed(1)}°C',
                              color: ChocolettyColors.milkCocoa,
                              icon: Icons.thermostat_rounded,
                            ),
                            const Spacer(),
                            FilledButton(
                              onPressed: batch.stage.next == null
                                  ? null
                                  : () => store.advanceBatchStage(batch.id),
                              child: Text(
                                batch.stage.next == null
                                    ? 'Done'
                                    : 'Move to ${batch.stage.next!.shortLabel}',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (lowStock.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const Text(
                  'Low Stock Alerts',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: ChocolettyColors.cocoaDark,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => widget.onNavigateTab(3),
                  child: const Text('Manage Stock'),
                ),
              ],
            ),
            ...lowStock.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text(
                      item.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Stock: ${item.stockQty} ${item.unit} (Reorder <= ${item.reorderLevel} ${item.unit})',
                    ),
                    trailing: OutlinedButton(
                      onPressed: () => store.restockIngredient(item.id, 10),
                      child: const Text('+10 Restock'),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
