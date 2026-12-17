import 'package:flutter/material.dart';

import '../core/state/toast_store.dart';

/// Floating top flash toast delegated to unified [ToastStore] so every
/// success, error, info, and logout toast shares one identical top card design.
void showFlashToast(
  BuildContext context,
  String message, {
  bool isSuccess = true,
}) {
  if (isSuccess) {
    ToastStore.showSuccess(context, message);
  } else {
    ToastStore.showError(context, message);
  }
}
