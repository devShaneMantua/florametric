import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import '../models/sensor_reading.dart';
import '../models/plant_profile.dart';
import '../services/plant_profile_service.dart';
import '../widgets/threshold_editors.dart';
import '../widgets/threshold_summary.dart';
import '../theme.dart';

class PlantProfileScreen extends StatefulWidget {
  final ReadingStatus? overallStatus;

  const PlantProfileScreen({super.key, this.overallStatus});

  @override
  State<PlantProfileScreen> createState() => _PlantProfileScreenState();
}

class _PlantProfileScreenState extends State<PlantProfileScreen> {
  bool _editMode = false;
  bool _loading = true;

  String _plantName   = 'Monstera Deliciosa';

  PlantProfile _profile = PlantProfile.defaults();

  // Threshold controllers
  late TextEditingController _lightCriticalCtrl;
  late TextEditingController _lightLowCtrl;
  late TextEditingController _humidityCriticalCtrl;
  late TextEditingController _humidityLowCtrl;
  late TextEditingController _soilCriticalCtrl;
  late TextEditingController _soilLowCtrl;
  late TextEditingController _tempCritLowCtrl;
  late TextEditingController _tempLowCtrl;
  late TextEditingController _tempHighCtrl;
  late TextEditingController _tempCritHighCtrl;
  String _species     = 'Swiss Cheese';
  String _location    = 'Living Room';
  String _startDate   = 'Mar 15, 2023';
  String _description = '';

  // Photo: on mobile we keep the file path; on web (and after reload) we
  // decode the base64 string stored in SharedPreferences.
  String? _imagePath;   // mobile only
  Uint8List? _imageBytes; // decoded for display on both platforms

  late TextEditingController _nameCtrl;
  late TextEditingController _speciesCtrl;
  late TextEditingController _locationCtrl;
  late TextEditingController _dateCtrl;
  late TextEditingController _descCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl     = TextEditingController();
    _speciesCtrl  = TextEditingController();
    _locationCtrl = TextEditingController();
    _dateCtrl     = TextEditingController();
    _descCtrl     = TextEditingController();

    _lightCriticalCtrl = TextEditingController();
    _lightLowCtrl = TextEditingController();
    _humidityCriticalCtrl = TextEditingController();
    _humidityLowCtrl = TextEditingController();
    _soilCriticalCtrl = TextEditingController();
    _soilLowCtrl = TextEditingController();
    _tempCritLowCtrl = TextEditingController();
    _tempLowCtrl = TextEditingController();
    _tempHighCtrl = TextEditingController();
    _tempCritHighCtrl = TextEditingController();

    _loadPrefs();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _speciesCtrl.dispose();
    _locationCtrl.dispose();
    _dateCtrl.dispose();
    _descCtrl.dispose();

    _lightCriticalCtrl.dispose();
    _lightLowCtrl.dispose();
    _humidityCriticalCtrl.dispose();
    _humidityLowCtrl.dispose();
    _soilCriticalCtrl.dispose();
    _soilLowCtrl.dispose();
    _tempCritLowCtrl.dispose();
    _tempLowCtrl.dispose();
    _tempHighCtrl.dispose();
    _tempCritHighCtrl.dispose();

    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final imageB64 = prefs.getString('plant_image_b64');
    final profile = await PlantProfileService.load();

    setState(() {
      _profile = profile;

      _plantName    = prefs.getString('plant_name')        ?? _plantName;
      _species      = prefs.getString('plant_species')     ?? _species;
      _location     = prefs.getString('plant_location')    ?? _location;
      _startDate    = prefs.getString('plant_date')        ?? _startDate;
      _description  = prefs.getString('plant_description') ?? _description;
      if (imageB64 != null && imageB64.isNotEmpty) {
        _imageBytes = base64Decode(imageB64);
      }

      _loading = false;
    });
  }

  int _parseIntCtrl(TextEditingController c, int fallback) {
    final v = int.tryParse(c.text.trim());
    return (v ?? fallback).clamp(0, 100);
  }

  double _parseDoubleCtrl(TextEditingController c, double fallback) {
    final v = double.tryParse(c.text.trim());
    return v ?? fallback;
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();

    final name  = _nameCtrl.text.trim().isNotEmpty  ? _nameCtrl.text.trim()     : _plantName;
    final spec  = _speciesCtrl.text.trim().isNotEmpty ? _speciesCtrl.text.trim() : _species;
    final loc   = _locationCtrl.text.trim().isNotEmpty ? _locationCtrl.text.trim(): _location;
    final date  = _dateCtrl.text.trim().isNotEmpty   ? _dateCtrl.text.trim()     : _startDate;
    final desc  = _descCtrl.text.trim();

    await prefs.setString('plant_name',        name);
    await prefs.setString('plant_species',     spec);
    await prefs.setString('plant_location',    loc);
    await prefs.setString('plant_date',        date);
    await prefs.setString('plant_description', desc);

    final defaults = PlantProfile.defaults();
    final newProfile = _profile.copyWith(
      thresholds: {
        SensorType.light: SensorThresholds.percent(
          criticalMax: _parseIntCtrl(_lightCriticalCtrl, defaults.thresholds[SensorType.light]!.criticalMax),
          lowMax: _parseIntCtrl(_lightLowCtrl, defaults.thresholds[SensorType.light]!.lowMax),
        ),
        SensorType.humidity: SensorThresholds.percent(
          criticalMax: _parseIntCtrl(_humidityCriticalCtrl, defaults.thresholds[SensorType.humidity]!.criticalMax),
          lowMax: _parseIntCtrl(_humidityLowCtrl, defaults.thresholds[SensorType.humidity]!.lowMax),
        ),
        SensorType.soil: SensorThresholds.percent(
          criticalMax: _parseIntCtrl(_soilCriticalCtrl, defaults.thresholds[SensorType.soil]!.criticalMax),
          lowMax: _parseIntCtrl(_soilLowCtrl, defaults.thresholds[SensorType.soil]!.lowMax),
        ),
        SensorType.temperature: SensorThresholds.temperature(
          tempCriticalLowC: _parseDoubleCtrl(_tempCritLowCtrl, (defaults.thresholds[SensorType.temperature]!.tempCriticalLowC ?? 10)),
          tempLowC: _parseDoubleCtrl(_tempLowCtrl, (defaults.thresholds[SensorType.temperature]!.tempLowC ?? 18)),
          tempHighC: _parseDoubleCtrl(_tempHighCtrl, (defaults.thresholds[SensorType.temperature]!.tempHighC ?? 30)),
          tempCriticalHighC: _parseDoubleCtrl(_tempCritHighCtrl, (defaults.thresholds[SensorType.temperature]!.tempCriticalHighC ?? 35)),
        ),
      },
    );

    await PlantProfileService.save(newProfile);

    setState(() {
      _profile = newProfile;
      _plantName   = name;
      _species     = spec;
      _location    = loc;
      _startDate   = date;
      _description = desc;
      _editMode    = false;
    });
  }

  void _enterEditMode() {
    _nameCtrl.text     = _plantName;
    _speciesCtrl.text  = _species;
    _locationCtrl.text = _location;
    _dateCtrl.text     = _startDate;
    _descCtrl.text     = _description;

    final lightT = _profile.thresholds[SensorType.light]!;
    final humT = _profile.thresholds[SensorType.humidity]!;
    final soilT = _profile.thresholds[SensorType.soil]!;
    final tempT = _profile.thresholds[SensorType.temperature]!;

    _lightCriticalCtrl.text = lightT.criticalMax.toString();
    _lightLowCtrl.text = lightT.lowMax.toString();
    _humidityCriticalCtrl.text = humT.criticalMax.toString();
    _humidityLowCtrl.text = humT.lowMax.toString();
    _soilCriticalCtrl.text = soilT.criticalMax.toString();
    _soilLowCtrl.text = soilT.lowMax.toString();

    _tempCritLowCtrl.text = (tempT.tempCriticalLowC ?? 10).toStringAsFixed(0);
    _tempLowCtrl.text = (tempT.tempLowC ?? 18).toStringAsFixed(0);
    _tempHighCtrl.text = (tempT.tempHighC ?? 30).toStringAsFixed(0);
    _tempCritHighCtrl.text = (tempT.tempCriticalHighC ?? 35).toStringAsFixed(0);

    setState(() => _editMode = true);
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    final b64   = base64Encode(bytes);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('plant_image_b64', b64);

    setState(() {
      _imageBytes = bytes;
      if (!kIsWeb) _imagePath = picked.path;
    });
  }

  String get _statusLabel {
    switch (widget.overallStatus) {
      case ReadingStatus.critical: return 'Critical';
      case ReadingStatus.low:      return 'Low';
      case null:                   return 'Unknown';
      default:                     return 'Healthy';
    }
  }

  Color get _statusBg {
    switch (widget.overallStatus) {
      case ReadingStatus.critical: return AppTheme.critContainer;
      case ReadingStatus.low:      return AppTheme.lowContainer;
      default:                     return AppTheme.goodContainer;
    }
  }

  Color get _statusFg {
    switch (widget.overallStatus) {
      case ReadingStatus.critical: return AppTheme.critOnContainer;
      case ReadingStatus.low:      return AppTheme.lowColor;
      default:                     return AppTheme.goodOnContainer;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppTheme.bg,
        body: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: LayoutBuilder(builder: (context, constraints) {
        return constraints.maxWidth >= 700
            ? _buildDesktop(context)
            : _buildMobile(context);
      }),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Mobile

  Widget _buildMobile(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 52, 20, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(Icons.local_florist_rounded,
                            color: AppTheme.primary, size: 20),
                        const SizedBox(width: 6),
                        const Text('FLORAMETRIC',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primary,
                              letterSpacing: 0.08,
                            )),
                      ]),
                      const SizedBox(height: 6),
                      const Text('Plant Profile',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                            letterSpacing: -0.8,
                            height: 1.2,
                          )),
                      const Text('About my plant.',
                          style: TextStyle(
                              fontSize: 14, color: AppTheme.textMuted)),
                    ],
                  ),
                ),
                if (!_editMode)
                  TextButton.icon(
                    onPressed: _enterEditMode,
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('EDIT'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primary,
                      textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: AppTheme.panel,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.border.withOpacity(0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: _pickImage,
                  child: ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(16)),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: _buildPlantImage(),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: _editMode ? _buildEditForm() : _buildViewContent(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Desktop

  Widget _buildDesktop(BuildContext context) {
    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 32),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Plant Profile',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                                letterSpacing: -0.8,
                              )),
                          Text('About my plant.',
                              style: TextStyle(
                                  fontSize: 14, color: AppTheme.textMuted)),
                        ],
                      ),
                    ),
                    if (!_editMode)
                      TextButton.icon(
                        onPressed: _enterEditMode,
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('EDIT'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.primary,
                          textStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.panel,
                    borderRadius: BorderRadius.circular(16),
                    border:
                        Border.all(color: AppTheme.border.withOpacity(0.4)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: _pickImage,
                        child: ClipRRect(
                          borderRadius: const BorderRadius.horizontal(
                              left: Radius.circular(16)),
                          child: SizedBox(
                            width: 280,
                            height: 340,
                            child: _buildPlantImage(),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: _editMode
                              ? _buildEditForm()
                              : _buildViewContent(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 48),
                Center(
                  child: Text('© 2026 FloraMetric',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textMuted.withOpacity(0.6),
                      )),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Plant image widget

  Widget _buildPlantImage() {
    Widget imgWidget;

    if (_imageBytes != null) {
      imgWidget = Image.memory(_imageBytes!, fit: BoxFit.cover);
    } else if (_imagePath != null && !kIsWeb) {
      imgWidget = Image.file(File(_imagePath!), fit: BoxFit.cover);
    } else {
      imgWidget = Container(
        color: AppTheme.containerLow,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.local_florist_rounded,
                size: 64, color: AppTheme.primary.withOpacity(0.3)),
            const SizedBox(height: 8),
            Text('Tap to add photo',
                style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.textMuted.withOpacity(0.6))),
          ],
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        imgWidget,
        if (_imageBytes != null || _imagePath != null)
          Positioned(
            bottom: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.4),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.photo_camera,
                  size: 16, color: Colors.white),
            ),
          ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // View mode

  Widget _buildViewContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('PLANT NAME',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppTheme.primary,
              letterSpacing: 0.8,
            )),
        const SizedBox(height: 4),
        Text(_plantName,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
              letterSpacing: -0.5,
            )),
        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(child: _InfoField(label: 'LOCATION', value: _location)),
            Expanded(
                child: _InfoField(label: 'START DATE', value: _startDate)),
          ],
        ),

        const SizedBox(height: 16),
        Divider(color: AppTheme.border.withOpacity(0.4)),
        const SizedBox(height: 16),

        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: _InfoField(label: 'SPECIES', value: _species)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text('STATUS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textMuted,
                      letterSpacing: 0.6,
                    )),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: _statusBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _statusFg,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),

        Divider(color: AppTheme.border.withOpacity(0.4)),
        const SizedBox(height: 16),
        const Text('HEALTHY RANGES',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppTheme.textMuted,
              letterSpacing: 0.6,
            )),
        const SizedBox(height: 10),
        ThresholdSummary(profile: _profile),

        if (_description.isNotEmpty) ...[
          const SizedBox(height: 16),
          Divider(color: AppTheme.border.withOpacity(0.4)),
          const SizedBox(height: 16),
          const Text('DESCRIPTION',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppTheme.textMuted,
                letterSpacing: 0.6,
              )),
          const SizedBox(height: 4),
          Text(_description,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textPrimary,
                height: 1.5,
              )),
        ],
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Edit form

  Widget _buildEditForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('EDIT PLANT PROFILE',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppTheme.primary,
              letterSpacing: 0.8,
            )),
        const SizedBox(height: 16),
        _FormField(controller: _nameCtrl, label: 'Plant Name'),
        const SizedBox(height: 12),
        _FormField(controller: _speciesCtrl, label: 'Species'),
        const SizedBox(height: 12),
        _FormField(controller: _locationCtrl, label: 'Location'),
        const SizedBox(height: 12),
        _FormField(controller: _dateCtrl, label: 'Start Date'),
        const SizedBox(height: 12),
        _FormField(
          controller: _descCtrl,
          label: 'Description',
          maxLines: 3,
        ),

        const SizedBox(height: 20),
        Divider(color: AppTheme.border.withOpacity(0.4)),
        const SizedBox(height: 16),
        const Text(
          'HEALTHY RANGES (LOCAL)',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppTheme.textMuted,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 10),

        ThresholdSection(
          title: 'Light (%)',
          leftLabel: 'Critical ≤',
          leftCtrl: _lightCriticalCtrl,
          rightLabel: 'Low ≤',
          rightCtrl: _lightLowCtrl,
        ),
        const SizedBox(height: 10),
        ThresholdSection(
          title: 'Humidity (%)',
          leftLabel: 'Critical ≤',
          leftCtrl: _humidityCriticalCtrl,
          rightLabel: 'Low ≤',
          rightCtrl: _humidityLowCtrl,
        ),
        const SizedBox(height: 10),
        ThresholdSection(
          title: 'Soil moisture (%)',
          leftLabel: 'Critical ≤',
          leftCtrl: _soilCriticalCtrl,
          rightLabel: 'Low ≤',
          rightCtrl: _soilLowCtrl,
        ),
        const SizedBox(height: 10),

        TemperatureThresholdSection(
          title: 'Temperature (°C)',
          critLowCtrl: _tempCritLowCtrl,
          lowCtrl: _tempLowCtrl,
          highCtrl: _tempHighCtrl,
          critHighCtrl: _tempCritHighCtrl,
        ),

        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _editMode = false),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppTheme.border),
                  foregroundColor: AppTheme.textMuted,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Cancel',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _savePrefs,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Save',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Helper widgets

class _InfoField extends StatelessWidget {
  final String label;
  final String value;

  const _InfoField({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppTheme.textMuted,
              letterSpacing: 0.6,
            )),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: AppTheme.textPrimary,
            )),
      ],
    );
  }
}

class _FormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final int maxLines;
  final TextInputType? keyboardType;

  const _FormField({
    required this.controller,
    required this.label,
    this.maxLines = 1,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        alignLabelWithHint: maxLines > 1,
        labelStyle: const TextStyle(
          color: AppTheme.textMuted,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        filled: true,
        fillColor: AppTheme.containerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      style: const TextStyle(
        fontSize: 15,
        color: AppTheme.textPrimary,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}
