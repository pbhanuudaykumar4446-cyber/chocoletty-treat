import 'package:chocoletty_core/chocoletty_core.dart';
import 'package:flutter/material.dart';

class ProductionSealingScreen extends StatelessWidget {
  const ProductionSealingScreen({super.key, required this.store});

  final ChocolettyStore store;

  @override
  Widget build(BuildContext context) {
    final batches = store.batches;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Making & Sealing Pipeline'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () => _openNewBatchDialog(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New Batch'),
            ),
          ),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        itemCount: batches.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final batch = batches[index];
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CocoaSwatchBadge(
                        cocoaBase: batch.cocoaBase,
                        compact: true,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        batch.batchCode,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: ChocolettyColors.cocoaDark,
                        ),
                      ),
                      const Spacer(),
                      StatusPill(
                        label: batch.sealType.badgeText,
                        color: ChocolettyColors.berrySeal,
                        icon: Icons.verified_user_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    batch.recipeName,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: ChocolettyColors.cocoaDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${batch.targetUnits} units • Chocolatier: ${batch.assignedChocolatier} • Started ${formatShortDateTime(batch.startedAt)}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: ChocolettyColors.mutedText,
                    ),
                  ),
                  if (batch.linkedOrderCodes.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Linked Orders: ${batch.linkedOrderCodes.join(', ')}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: ChocolettyColors.milkCocoa,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  ProductionPipelineBar(currentStage: batch.stage),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StatusPill(
                        label:
                            'Temp ${batch.temperTempC.toStringAsFixed(1)}°C',
                        color: ChocolettyColors.cocoaRich,
                        icon: Icons.thermostat_rounded,
                      ),
                      StatusPill(
                        label:
                            'Moisture ${batch.moisturePercent.toStringAsFixed(1)}%',
                        color: ChocolettyColors.milkCocoa,
                        icon: Icons.water_drop_outlined,
                      ),
                      StatusPill(
                        label: batch.sealIntegrityPassed
                            ? 'Seal QA: PASS'
                            : 'Seal QA: HOLD',
                        color: batch.sealIntegrityPassed
                            ? ChocolettyColors.mintVerified
                            : ChocolettyColors.amberAlert,
                        icon: batch.sealIntegrityPassed
                            ? Icons.check_circle_outline
                            : Icons.error_outline,
                      ),
                    ],
                  ),
                  if (batch.notes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      batch.notes,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: ChocolettyColors.mutedText,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _openQualityDialog(context, batch),
                        icon: const Icon(Icons.tune_rounded, size: 18),
                        label: const Text('Temper & Seal QA'),
                      ),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: batch.stage.next == null
                            ? null
                            : () => store.advanceBatchStage(batch.id),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                        label: Text(
                          batch.stage.next == null
                              ? 'Ready for Sale'
                              : 'Advance -> ${batch.stage.next!.shortLabel}',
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
    );
  }

  void _openQualityDialog(BuildContext context, ProductionBatch batch) {
    final tempCtrl =
        TextEditingController(text: batch.temperTempC.toStringAsFixed(1));
    final moistureCtrl =
        TextEditingController(text: batch.moisturePercent.toStringAsFixed(1));
    final notesCtrl = TextEditingController(text: batch.notes);
    bool sealPassed = batch.sealIntegrityPassed;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('QA & Sealing • ${batch.batchCode}'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: tempCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Tempering / Stage Temp (°C)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: moistureCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Moisture % (Target < 1.0%)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Foil / Wax Seal Integrity Passed'),
                      value: sealPassed,
                      onChanged: (v) => setDialogState(() => sealPassed = v),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Chocolatier / Sealing Notes',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    store.updateBatchQuality(
                      batch.id,
                      temperTempC: double.tryParse(tempCtrl.text),
                      moisturePercent: double.tryParse(moistureCtrl.text),
                      sealIntegrityPassed: sealPassed,
                      notes: notesCtrl.text,
                    );
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Save QA'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openNewBatchDialog(BuildContext context) {
    final recipeCtrl = TextEditingController();
    final unitsCtrl = TextEditingController(text: '40');
    final chefCtrl = TextEditingController(text: 'Ananya Rao');
    final notesCtrl = TextEditingController();
    CocoaBase selectedBase = CocoaBase.dark70;
    SealType selectedSeal = SealType.goldFoil;
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Start Making & Sealing Batch'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: recipeCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Recipe Name'),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter recipe name'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<CocoaBase>(
                        value: selectedBase,
                        decoration:
                            const InputDecoration(labelText: 'Cacao Base'),
                        items: CocoaBase.values
                            .map(
                              (b) => DropdownMenuItem(
                                value: b,
                                child: Text(b.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDialogState(() => selectedBase = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<SealType>(
                        value: selectedSeal,
                        decoration: const InputDecoration(
                          labelText: 'Sealing & Packaging Method',
                        ),
                        items: SealType.values
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(s.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDialogState(() => selectedSeal = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: unitsCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Target Units'),
                        validator: (v) {
                          final parsed = int.tryParse(v ?? '');
                          if (parsed == null || parsed <= 0) {
                            return 'Enter valid unit count';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: chefCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Assigned Chocolatier',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: notesCtrl,
                        decoration: const InputDecoration(labelText: 'Notes'),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    store.createProductionBatch(
                      recipeName: recipeCtrl.text,
                      cocoaBase: selectedBase,
                      targetUnits: int.parse(unitsCtrl.text),
                      sealType: selectedSeal,
                      chocolatier: chefCtrl.text,
                      notes: notesCtrl.text,
                    );
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Launch Batch'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
