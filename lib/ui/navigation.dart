import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/app_settings.dart';
import '../data/design_record.dart';
import '../domain/models/mix_design_input.dart';
import 'result/result_screen.dart';
import 'wizard/design_wizard.dart';

Future<DesignRecord?> openNewDesign(
  BuildContext context, {
  int? projectId,
}) async {
  final settings = context.read<AppSettings>();
  final initialInput = MixDesignInput(batchVolume: settings.defaultBatchVolume);
  final record = await Navigator.of(context).push<DesignRecord>(
    MaterialPageRoute(
      builder: (_) => DesignWizardScreen(
        initialInput: initialInput,
        initialProjectId: projectId,
      ),
    ),
  );
  if (record?.id != null && context.mounted) {
    await openResult(context, record!.id!);
  }
  return record;
}

Future<DesignRecord?> openEditDesign(
  BuildContext context,
  DesignRecord design,
) async {
  final record = await Navigator.of(context).push<DesignRecord>(
    MaterialPageRoute(
      builder: (_) => DesignWizardScreen(
        initialInput: design.input,
        initialProjectId: design.projectId,
        initialTitle: design.title,
        editingDesignId: design.id,
      ),
    ),
  );
  if (record?.id != null && context.mounted) {
    await Navigator.of(context).pushReplacement<DesignRecord, DesignRecord>(
      MaterialPageRoute(builder: (_) => ResultScreen(designId: record!.id!)),
    );
  }
  return record;
}

Future<void> openResult(BuildContext context, int designId) {
  return Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => ResultScreen(designId: designId)),
  );
}
