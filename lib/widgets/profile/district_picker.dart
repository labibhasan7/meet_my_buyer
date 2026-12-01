import 'package:flutter/material.dart';
import 'package:meet_my_app_buyer/core/bd_districts.dart';
import 'package:meet_my_app_buyer/theme/app_theme.dart';

/// Searchable list of the 64 districts, grouped by division.
/// Returns the chosen district, or null if dismissed.
Future<District?> showDistrictPicker(BuildContext context, {String? current}) {
  return showModalBottomSheet<District>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _DistrictPicker(current: current),
  );
}

class _DistrictPicker extends StatefulWidget {
  final String? current;
  const _DistrictPicker({this.current});

  @override
  State<_DistrictPicker> createState() => _DistrictPickerState();
}

class _DistrictPickerState extends State<_DistrictPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final groups = districtsByDivision().map((division, list) => MapEntry(
          division,
          q.isEmpty
              ? list
              : list.where((d) => d.name.toLowerCase().contains(q) || division.toLowerCase().contains(q)).toList(),
        ))
      ..removeWhere((_, list) => list.isEmpty);

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.85,
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(color: const Color(0xFFD9D5CD), borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Choose your district',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              autofocus: false,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search districts',
                prefixIcon: const Icon(Icons.search, size: 20),
                isDense: true,
                filled: true,
                fillColor: AppTheme.softSurface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: groups.isEmpty
                ? const Center(child: Text('No district matches.', style: TextStyle(color: Color(0xFF6B665E))))
                : ListView(
                    children: [
                      for (final entry in groups.entries) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                          child: Text(
                            '${entry.key} division'.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: AppTheme.priceText,
                            ),
                          ),
                        ),
                        for (final d in entry.value)
                          ListTile(
                            dense: true,
                            title: Text(d.name, style: const TextStyle(fontSize: 15)),
                            trailing: d.name == widget.current
                                ? const Icon(Icons.check, color: AppTheme.priceText)
                                : null,
                            onTap: () => Navigator.of(context).pop(d),
                          ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
