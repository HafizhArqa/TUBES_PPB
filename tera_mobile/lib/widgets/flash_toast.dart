import 'package:flutter/material.dart';

import '../core/state/toast_store.dart';

// Tampilkan notifikasi toast melayang di atas layar lewat ToastStore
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
