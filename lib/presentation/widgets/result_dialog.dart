import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../domain/entities/mrz_result.dart';
import '../providers/app_provider.dart';
import '../providers/scan_provider.dart';

class ResultDialog extends StatefulWidget {
  final MRZResult result;
  final bool isPostMode;

  const ResultDialog({
    super.key,
    required this.result,
    required this.isPostMode,
  });

  @override
  State<ResultDialog> createState() => _ResultDialogState();
}

class _ResultDialogState extends State<ResultDialog> {
  @override
  void initState() {
    super.initState();
    // If URL is set, auto-upload based on requirements?
    // Requirement says: "Mode switch: POST mode / LOCAL mode".
    // If in POST mode, we should have probably uploaded already or trigger here.
    // Let's assume the CameraScreen triggers upload if in POST mode, and this dialog shows status or success.

    // However, "Response handling: If response body contains JSON key message, display it"
    // implies we might stay on camera or show a small feedback.
    // LOCAL Mode -> Display parsed MRZ fields + Share.

    // Let's check mode here or control strictly from CameraScreen.
    // If the dialog is shown, it's likely primarily for Local mode or detailed review.

    // Actually, requirement: "POST Mode -> ... If response ... Success icon (~2s)... Error icon".
    // So POST mode might not show this full dialog unless there is an error or specific need.
    // LOCAL Mode -> Display parsed MRZ fields.
  }

  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.all(16), child: buildIt(context));
  }

  Widget buildIt(BuildContext context) {
    final appProvider = context.watch<AppProvider>();
    final isPostMode =
        widget.isPostMode &&
        appProvider.serverUrl != null &&
        appProvider.serverUrl!.isNotEmpty;

    return AlertDialog(
      title: const Text("Scan Result"),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildField("Format", widget.result.format.name.toUpperCase()),
            _buildField("Document Type", widget.result.documentType),
            _buildField("Document Country", widget.result.documentCountry),
            _buildField("Surname", widget.result.surname),
            _buildField("Given Names", widget.result.givenNames),
            _buildField("Doc Number", widget.result.documentNumber),
            _buildField("Nationality", widget.result.nationality),
            _buildField("Birth Date", widget.result.dateOfBirth.toString()),
            _buildField("Sex", widget.result.sex),
            _buildField("Expiry", widget.result.dateOfExpiry.toString()),
            _buildField("Optional", widget.result.optionalData),
            _buildField("Optional 2", widget.result.optionalData2),

            if (isPostMode) ...[
              const Divider(),
              Consumer<ScanProvider>(
                builder: (context, scan, child) {
                  if (scan.isProcessing) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (scan.uploadSuccess) {
                    return const Text(
                      "Uploaded Successfully",
                      style: TextStyle(color: Colors.green),
                    );
                  }
                  if (scan.uploadStatusMessage != null) {
                    return Text(
                      "Error: ${scan.uploadStatusMessage}",
                      style: const TextStyle(color: Colors.red),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            // ignore: deprecated_member_use
            Share.share(widget.result.toText());
          },
          child: const Text("Share"),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
            context.read<ScanProvider>().clearResult();
          },
          child: const Text("Close"),
        ),
      ],
    );
  }

  Widget _buildField(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 160,
            child: Text(
              "$label:",
              style: TextStyle(fontStyle: FontStyle.italic),
            ),
          ),
          Expanded(
            child: Text(
              value ?? "N/A",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
