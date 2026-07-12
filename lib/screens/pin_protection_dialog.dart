import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/storage_service.dart';

class PinProtectionDialog {
  PinProtectionDialog._();

  // --------------------------------------------------
  // Verify an existing PIN
  // --------------------------------------------------

  static Future<bool> verifyIfRequired(
      BuildContext context, {
        required String reason,
      }) async {
    final bool hasPin =
    await StorageService.hasPin();

    if (!hasPin) {
      return true;
    }

    if (!context.mounted) {
      return false;
    }

    final TextEditingController controller =
    TextEditingController();

    String? errorText;
    bool isChecking = false;

    final bool? result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (
          BuildContext dialogContext,
          ) {
        return StatefulBuilder(
          builder: (
              BuildContext context,
              StateSetter setDialogState,
              ) {
            Future<void> verifyPin() async {
              if (isChecking) {
                return;
              }

              final String enteredPin =
              controller.text.trim();

              if (enteredPin.isEmpty) {
                setDialogState(() {
                  errorText = 'Enter your PIN.';
                });

                return;
              }

              setDialogState(() {
                isChecking = true;
                errorText = null;
              });

              final bool valid =
              await StorageService.verifyPin(
                enteredPin,
              );

              if (!dialogContext.mounted) {
                return;
              }

              if (valid) {
                Navigator.of(dialogContext).pop(
                  true,
                );

                return;
              }

              setDialogState(() {
                isChecking = false;
                errorText =
                'Incorrect PIN. Try again.';
              });
            }

            return AlertDialog(
              icon: const Icon(
                Icons.lock_rounded,
                size: 42,
                color: Color(0xFFD7B56D),
              ),
              title: const Text(
                'PIN Required',
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    reason,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    obscureText: true,
                    keyboardType:
                    TextInputType.number,
                    maxLength: 6,
                    inputFormatters:
                    <TextInputFormatter>[
                      FilteringTextInputFormatter
                          .digitsOnly,
                    ],
                    decoration: InputDecoration(
                      labelText: 'Enter PIN',
                      errorText: errorText,
                      counterText: '',
                      prefixIcon: const Icon(
                        Icons.pin_rounded,
                      ),
                      border:
                      const OutlineInputBorder(),
                    ),
                    onSubmitted: (_) {
                      verifyPin();
                    },
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: isChecking
                      ? null
                      : () {
                    Navigator.of(
                      dialogContext,
                    ).pop(false);
                  },
                  child: const Text('CANCEL'),
                ),
                FilledButton(
                  onPressed:
                  isChecking ? null : verifyPin,
                  child: isChecking
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child:
                    CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Text('VERIFY'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();

    return result ?? false;
  }

  // --------------------------------------------------
  // Create or change a PIN
  // --------------------------------------------------

  static Future<bool> setOrChangePin(
      BuildContext context,
      ) async {
    final bool existingPin =
    await StorageService.hasPin();

    if (!context.mounted) {
      return false;
    }

    if (existingPin) {
      final bool verified =
      await verifyIfRequired(
        context,
        reason:
        'Enter your current PIN before changing it.',
      );

      if (!verified || !context.mounted) {
        return false;
      }
    }

    final TextEditingController pinController =
    TextEditingController();

    final TextEditingController
    confirmationController =
    TextEditingController();

    String? errorText;
    bool isSaving = false;

    final bool? saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (
          BuildContext dialogContext,
          ) {
        return StatefulBuilder(
          builder: (
              BuildContext context,
              StateSetter setDialogState,
              ) {
            Future<void> savePin() async {
              if (isSaving) {
                return;
              }

              final String pin =
              pinController.text.trim();

              final String confirmation =
              confirmationController.text
                  .trim();

              if (pin.length < 4 ||
                  pin.length > 6) {
                setDialogState(() {
                  errorText =
                  'PIN must contain 4 to 6 digits.';
                });

                return;
              }

              if (pin != confirmation) {
                setDialogState(() {
                  errorText =
                  'The PIN values do not match.';
                });

                return;
              }

              setDialogState(() {
                isSaving = true;
                errorText = null;
              });

              await StorageService.savePin(pin);

              if (!dialogContext.mounted) {
                return;
              }

              Navigator.of(dialogContext).pop(
                true,
              );
            }

            return AlertDialog(
              icon: const Icon(
                Icons.security_rounded,
                size: 42,
                color: Color(0xFFD7B56D),
              ),
              title: Text(
                existingPin
                    ? 'Change Security PIN'
                    : 'Create Security PIN',
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Text(
                    'Use a 4 to 6 digit PIN.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: pinController,
                    autofocus: true,
                    obscureText: true,
                    maxLength: 6,
                    keyboardType:
                    TextInputType.number,
                    inputFormatters:
                    <TextInputFormatter>[
                      FilteringTextInputFormatter
                          .digitsOnly,
                    ],
                    decoration:
                    const InputDecoration(
                      labelText: 'New PIN',
                      counterText: '',
                      prefixIcon: Icon(
                        Icons.pin_outlined,
                      ),
                      border:
                      OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller:
                    confirmationController,
                    obscureText: true,
                    maxLength: 6,
                    keyboardType:
                    TextInputType.number,
                    inputFormatters:
                    <TextInputFormatter>[
                      FilteringTextInputFormatter
                          .digitsOnly,
                    ],
                    decoration: InputDecoration(
                      labelText: 'Confirm PIN',
                      counterText: '',
                      prefixIcon: const Icon(
                        Icons.check_circle_outline,
                      ),
                      border:
                      const OutlineInputBorder(),
                      errorText: errorText,
                    ),
                    onSubmitted: (_) {
                      savePin();
                    },
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () {
                    Navigator.of(
                      dialogContext,
                    ).pop(false);
                  },
                  child: const Text('CANCEL'),
                ),
                FilledButton(
                  onPressed:
                  isSaving ? null : savePin,
                  child: isSaving
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child:
                    CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Text('SAVE PIN'),
                ),
              ],
            );
          },
        );
      },
    );

    pinController.dispose();
    confirmationController.dispose();

    return saved ?? false;
  }

  // --------------------------------------------------
  // Remove an existing PIN
  // --------------------------------------------------

  static Future<bool> removePin(
      BuildContext context,
      ) async {
    final bool hasPin =
    await StorageService.hasPin();

    if (!hasPin) {
      return true;
    }

    if (!context.mounted) {
      return false;
    }

    final bool verified =
    await verifyIfRequired(
      context,
      reason:
      'Enter your PIN before removing protection.',
    );

    if (!verified || !context.mounted) {
      return false;
    }

    final bool? confirmed =
    await showDialog<bool>(
      context: context,
      builder: (
          BuildContext dialogContext,
          ) {
        return AlertDialog(
          icon: const Icon(
            Icons.lock_open_rounded,
            color: Colors.orangeAccent,
            size: 42,
          ),
          title: const Text(
            'Remove PIN Protection?',
          ),
          content: const Text(
            'Important alarm settings will no longer require a PIN.',
            textAlign: TextAlign.center,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(
                  dialogContext,
                ).pop(false);
              },
              child: const Text('CANCEL'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(
                  dialogContext,
                ).pop(true);
              },
              child: const Text('REMOVE'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return false;
    }

    await StorageService.removePin();

    return true;
  }
}