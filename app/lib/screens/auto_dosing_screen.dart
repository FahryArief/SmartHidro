import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/auto_config_model.dart';
import '../models/auto_state_model.dart';
import '../providers/hydro_provider.dart';

class AutoDosingScreen extends StatefulWidget {
  const AutoDosingScreen({super.key});

  @override
  State<AutoDosingScreen> createState() => _AutoDosingScreenState();
}

class _AutoDosingScreenState extends State<AutoDosingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double>   _pulseAnim;

  // Local config state (sebelum disimpan)
  AutoConfigModel _localConfig = const AutoConfigModel();
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prov = context.read<HydroProvider>();
      await prov.loadAutoConfig();
      setState(() {
        _localConfig = prov.autoConfig;
        _hasChanges  = false;
      });
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _applyChange(AutoConfigModel updated) {
    setState(() {
      _localConfig = updated;
      _hasChanges  = true;
    });
  }

  Future<void> _saveConfig() async {
    final prov = context.read<HydroProvider>();
    final ok   = await prov.saveAutoConfig(_localConfig);
    if (mounted) {
      setState(() => _hasChanges = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? '✅ Konfigurasi tersimpan & dikirim ke ESP32' : '❌ Gagal menyimpan'),
          backgroundColor: ok ? const Color(0xFF1B5E20) : const Color(0xFF7F0000),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E1A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Sistem Cerdas',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        actions: [
          if (_hasChanges)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                onPressed: context.watch<HydroProvider>().isSavingConfig
                    ? null
                    : _saveConfig,
                icon: context.watch<HydroProvider>().isSavingConfig
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Color(0xFF00E676)),
                      )
                    : const Icon(Icons.save_rounded, color: Color(0xFF00E676), size: 18),
                label: const Text(
                  'Simpan',
                  style: TextStyle(
                      color: Color(0xFF00E676), fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
      body: Consumer<HydroProvider>(
        builder: (context, prov, _) {
          final machine = prov.autoMachineState;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Status Card ───
                _buildStatusCard(machine),
                const SizedBox(height: 20),

                // ─── Master Toggle ───
                _buildMasterToggle(prov),
                const SizedBox(height: 20),

                // ─── Pengaturan EC ───
                _buildSectionHeader('💧 Parameter EC (Nutrisi)', 'Dosis otomatis berdasarkan nilai EC sensor TDS'),
                const SizedBox(height: 12),
                _buildEcSettings(),
                const SizedBox(height: 20),

                // ─── Pengaturan pH ───
                _buildSectionHeader('🧪 Parameter pH', 'Monitoring saja — pompa pH belum tersedia'),
                const SizedBox(height: 12),
                _buildPhSettings(),
                const SizedBox(height: 20),

                // ─── Pengaturan Umum ───
                _buildSectionHeader('⚙️ Pengaturan Umum', null),
                const SizedBox(height: 12),
                _buildGeneralSettings(),
                const SizedBox(height: 24),

                // ─── Log Aktivitas ───
                _buildSectionHeader('📋 Log Aktivitas Otomatis',
                    '${prov.autoLog.length} entri terakhir'),
                const SizedBox(height: 12),
                _buildAutoLog(prov.autoLog),

                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  // ─────────────────────────────────────────
  // STATUS MESIN CARD
  // ─────────────────────────────────────────
  Widget _buildStatusCard(AutoStateModel machine) {
    final isActive = machine.isActive;
    final Color accent = isActive ? const Color(0xFF00B0FF) : const Color(0xFF00E676);
    final Color bg     = isActive
        ? const Color(0xFF0D1B2A)
        : const Color(0xFF0D1A12);

    return AnimatedBuilder(
      animation: _pulseAnim,
      builder: (_, __) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: accent.withOpacity(isActive ? _pulseAnim.value * 0.6 : 0.3),
              width: 1.5,
            ),
            boxShadow: isActive
                ? [BoxShadow(color: accent.withOpacity(0.15 * _pulseAnim.value), blurRadius: 20)]
                : [],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(machine.statusEmoji, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        machine.statusLabel,
                        style: TextStyle(
                          color: accent,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        _localConfig.enabled ? 'Auto-dosing AKTIF' : 'Auto-dosing NONAKTIF',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (machine.lastAction.isNotEmpty && machine.lastAction != '-') ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded,
                          color: accent.withOpacity(0.7), size: 15),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          machine.lastAction,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.75),
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (machine.retryCount > 0) ...[
                const SizedBox(height: 8),
                _retryChips(machine.retryCount),
              ]
            ],
          ),
        );
      },
    );
  }

  Widget _retryChips(int count) {
    return Row(
      children: [
        const Icon(Icons.replay_rounded, color: Color(0xFFFFD740), size: 14),
        const SizedBox(width: 6),
        Text(
          'Retry ke-$count',
          style: const TextStyle(color: Color(0xFFFFD740), fontSize: 12),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────
  // MASTER TOGGLE
  // ─────────────────────────────────────────
  Widget _buildMasterToggle(HydroProvider prov) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _localConfig.enabled
              ? const Color(0xFF00E676).withOpacity(0.4)
              : Colors.white.withOpacity(0.08),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _localConfig.enabled
                  ? const Color(0xFF00E676).withOpacity(0.15)
                  : Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.auto_mode_rounded,
              color: _localConfig.enabled ? const Color(0xFF00E676) : Colors.white38,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Auto-Dosing Nutrisi',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
                ),
                Text(
                  _localConfig.enabled
                      ? 'Sistem akan otomatis dosis jika EC di bawah batas'
                      : 'Aktifkan untuk mulai otomasi',
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.45), fontSize: 12),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: _localConfig.enabled,
            onChanged: (v) {
              _applyChange(_localConfig.copyWith(enabled: v));
              HapticFeedback.lightImpact();
            },
            activeColor: const Color(0xFF00E676),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  // SECTION HEADER
  // ─────────────────────────────────────────
  Widget _buildSectionHeader(String title, String? subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
        if (subtitle != null) ...[
          const SizedBox(height: 3),
          Text(subtitle,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.4), fontSize: 12)),
        ]
      ],
    );
  }

  // ─────────────────────────────────────────
  // EC SETTINGS
  // ─────────────────────────────────────────
  Widget _buildEcSettings() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(const Color(0xFF00B0FF)),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildNumberField(
                  label: 'EC Min (mS/cm)',
                  value: _localConfig.ecMin,
                  min: 0.1,
                  max: 3.0,
                  step: 0.1,
                  decimals: 1,
                  onChanged: (v) => _applyChange(_localConfig.copyWith(ecMin: v)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildNumberField(
                  label: 'EC Max (mS/cm)',
                  value: _localConfig.ecMax,
                  min: 0.5,
                  max: 5.0,
                  step: 0.1,
                  decimals: 1,
                  onChanged: (v) => _applyChange(_localConfig.copyWith(ecMax: v)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildNumberField(
                  label: 'Dosis (detik)',
                  value: _localConfig.ecDoseSec.toDouble(),
                  min: 1,
                  max: 60,
                  step: 1,
                  decimals: 0,
                  onChanged: (v) =>
                      _applyChange(_localConfig.copyWith(ecDoseSec: v.round())),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildNumberField(
                  label: 'Jeda (menit)',
                  value: _localConfig.ecWaitMin.toDouble(),
                  min: 1,
                  max: 60,
                  step: 1,
                  decimals: 0,
                  onChanged: (v) =>
                      _applyChange(_localConfig.copyWith(ecWaitMin: v.round())),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Preview alur
          _buildFlowPreview(
            'Jika EC < ${_localConfig.ecMin.toStringAsFixed(1)}',
            '→ Dosis ${_localConfig.ecDoseSec}s',
            '→ Tunggu ${_localConfig.ecWaitMin} mnt',
            '→ Cek ulang',
            const Color(0xFF00B0FF),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  // PH SETTINGS (monitoring only)
  // ─────────────────────────────────────────
  Widget _buildPhSettings() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(const Color(0xFFFFD740)),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildNumberField(
                  label: 'pH Min',
                  value: _localConfig.phMin,
                  min: 4.0,
                  max: 7.0,
                  step: 0.1,
                  decimals: 1,
                  onChanged: (v) => _applyChange(_localConfig.copyWith(phMin: v)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildNumberField(
                  label: 'pH Max',
                  value: _localConfig.phMax,
                  min: 5.0,
                  max: 8.0,
                  step: 0.1,
                  decimals: 1,
                  onChanged: (v) => _applyChange(_localConfig.copyWith(phMax: v)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFD740).withOpacity(0.07),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFFD740).withOpacity(0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_rounded,
                    color: Color(0xFFFFD740), size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'pH hanya dimonitor. Pompa pH Up/Down belum terpasang. '
                    'Sistem akan memberi peringatan jika pH di luar rentang.',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.55), fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  // GENERAL SETTINGS
  // ─────────────────────────────────────────
  Widget _buildGeneralSettings() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(const Color(0xFFB39DDB)),
      child: _buildNumberField(
        label: 'Batas Retry (kali)',
        value: _localConfig.maxRetries.toDouble(),
        min: 1,
        max: 10,
        step: 1,
        decimals: 0,
        onChanged: (v) => _applyChange(_localConfig.copyWith(maxRetries: v.round())),
      ),
    );
  }

  // ─────────────────────────────────────────
  // NUMBER FIELD dengan stepper
  // ─────────────────────────────────────────
  Widget _buildNumberField({
    required String label,
    required double value,
    required double min,
    required double max,
    required double step,
    required int decimals,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: 11,
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Row(
            children: [
              _stepBtn(Icons.remove_rounded, () {
                final nv = (value - step).clamp(min, max);
                final rounded = double.parse(nv.toStringAsFixed(decimals));
                onChanged(rounded);
                HapticFeedback.selectionClick();
              }),
              Expanded(
                child: Text(
                  value.toStringAsFixed(decimals),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
              ),
              _stepBtn(Icons.add_rounded, () {
                final nv = (value + step).clamp(min, max);
                final rounded = double.parse(nv.toStringAsFixed(decimals));
                onChanged(rounded);
                HapticFeedback.selectionClick();
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: Colors.white70, size: 16),
      ),
    );
  }

  // ─────────────────────────────────────────
  // FLOW PREVIEW
  // ─────────────────────────────────────────
  Widget _buildFlowPreview(
      String trigger, String step1, String step2, String step3, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.account_tree_rounded, color: color, size: 14),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$trigger  $step1  $step2  $step3',
              style: TextStyle(color: color.withOpacity(0.85), fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  // AUTO LOG
  // ─────────────────────────────────────────
  Widget _buildAutoLog(List<AutoLogEntry> logs) {
    if (logs.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFF111827),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(Icons.history_rounded,
                color: Colors.white.withOpacity(0.2), size: 36),
            const SizedBox(height: 10),
            Text(
              'Belum ada log aktivitas.\nAktifkan auto-dosing untuk mulai.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.3), fontSize: 13),
            ),
          ],
        ),
      );
    }

    return Column(
      children: logs.asMap().entries.map((e) {
        final i   = e.key;
        final log = e.value;
        final isFirst = i == 0;
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Timeline dot
              Column(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(top: 6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isFirst
                          ? const Color(0xFF00E676)
                          : Colors.white.withOpacity(0.2),
                      boxShadow: isFirst
                          ? [const BoxShadow(
                              color: Color(0x4000E676), blurRadius: 6)]
                          : [],
                    ),
                  ),
                  if (i < logs.length - 1)
                    Container(
                      width: 1,
                      height: 40,
                      color: Colors.white.withOpacity(0.08),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isFirst
                        ? const Color(0xFF0D2218)
                        : const Color(0xFF111827),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isFirst
                          ? const Color(0xFF00E676).withOpacity(0.3)
                          : Colors.white.withOpacity(0.06),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        log.msg,
                        style: TextStyle(
                          color: isFirst
                              ? Colors.white
                              : Colors.white.withOpacity(0.7),
                          fontSize: 12.5,
                          fontWeight: isFirst
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _logChip(
                              'EC ${log.ec.toStringAsFixed(2)}',
                              const Color(0xFF00B0FF)),
                          const SizedBox(width: 6),
                          _logChip(
                              'pH ${log.ph.toStringAsFixed(2)}',
                              const Color(0xFFFFD740)),
                          const Spacer(),
                          Text(
                            '${log.time ~/ 3600}h ${(log.time % 3600) ~/ 60}m uptime',
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.3),
                                fontSize: 10),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _logChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }

  // ─────────────────────────────────────────
  // CARD DECORATION
  // ─────────────────────────────────────────
  BoxDecoration _cardDecoration(Color accent) {
    return BoxDecoration(
      color: const Color(0xFF111827),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: accent.withOpacity(0.2)),
    );
  }
}
