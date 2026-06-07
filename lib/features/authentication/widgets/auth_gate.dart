import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/service_providers.dart';
import '../../../core/theme/app_colors.dart';

/// PIN verification dialog. Returns true if authenticated.
Future<bool> showPinVerifyDialog(BuildContext context, WidgetRef ref) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _PinDialog(ref: ref),
  );
  return result ?? false;
}

class _PinDialog extends StatefulWidget {
  final WidgetRef ref;

  const _PinDialog({required this.ref});

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  String _pin = '';
  String? _error;
  bool _isFirstTime = false;
  String? _firstPin;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkIfFirstTime();
  }

  Future<void> _checkIfFirstTime() async {
    final authService = widget.ref.read(authServiceProvider);
    final hasPin = await authService.isPinSet();
    setState(() {
      _isFirstTime = !hasPin;
      _isLoading = false;
    });
  }

  void _addDigit(String digit) {
    if (_pin.length >= 6) return;
    setState(() {
      _pin += digit;
      _error = null;
    });
    if (_pin.length == 4) {
      _verifyOrSet();
    }
  }

  void _removeDigit() {
    if (_pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  Future<void> _verifyOrSet() async {
    final authService = widget.ref.read(authServiceProvider);

    if (_isFirstTime) {
      if (_firstPin == null) {
        // First entry
        setState(() {
          _firstPin = _pin;
          _pin = '';
        });
      } else {
        // Confirm entry
        if (_pin == _firstPin) {
          await authService.setPin(_pin);
          if (mounted) Navigator.pop(context, true);
        } else {
          setState(() {
            _error = 'PINs don\'t match. Try again.';
            _pin = '';
            _firstPin = null;
          });
        }
      }
    } else {
      final valid = await authService.verifyPin(_pin);
      if (valid) {
        if (mounted) Navigator.pop(context, true);
      } else {
        setState(() {
          _error = 'Wrong PIN. Try again.';
          _pin = '';
        });
      }
    }
  }

  String get _title {
    if (_isLoading) return '';
    if (_isFirstTime) {
      return _firstPin == null ? 'Set your PIN' : 'Confirm your PIN';
    }
    return 'Enter your PIN';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Dialog(
      backgroundColor: AppColors.secondarySurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_rounded,
                size: 40, color: AppColors.primaryAccent),
            const SizedBox(height: 16),
            Text(
              _title,
              style: const TextStyle(
                color: AppColors.primaryText,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            if (_isFirstTime && _firstPin == null)
              Text(
                'Choose a 4-digit PIN',
                style: TextStyle(color: AppColors.mutedText, fontSize: 13),
              ),
            const SizedBox(height: 20),

            // PIN dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (i) {
                final filled = i < _pin.length;
                return Container(
                  width: 16,
                  height: 16,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color:
                        filled ? AppColors.primaryAccent : Colors.transparent,
                    border: Border.all(
                      color: filled
                          ? AppColors.primaryAccent
                          : AppColors.mutedText,
                      width: 2,
                    ),
                  ),
                );
              }),
            ),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.error, fontSize: 13),
              ),
            ],

            const SizedBox(height: 24),

            // Numpad
            ...List.generate(3, (row) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(3, (col) {
                    final digit = '${row * 3 + col + 1}';
                    return _NumKey(
                      label: digit,
                      onTap: () => _addDigit(digit),
                    );
                  }),
                ),
              );
            }),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Cancel button
                _NumKey(
                  label: '✕',
                  onTap: () => Navigator.pop(context, false),
                  isAction: true,
                ),
                _NumKey(
                  label: '0',
                  onTap: () => _addDigit('0'),
                ),
                _NumKey(
                  label: '⌫',
                  onTap: _removeDigit,
                  isAction: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NumKey extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool isAction;

  const _NumKey({
    required this.label,
    required this.onTap,
    this.isAction = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          width: 60,
          height: 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isAction
                ? Colors.transparent
                : AppColors.cardSurface,
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isAction ? AppColors.mutedText : AppColors.primaryText,
              fontSize: isAction ? 20 : 22,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
