import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shtong/common/common.dart';
import 'package:flutter/services.dart';

String sharedDeviceIdOf(String vendorId) =>
    sha256.convert(utf8.encode('besthubs-device:$vendorId')).toString();

Future<String?> sharedDeviceId() async {
  try {
    final channel = MethodChannel(
      system.isIOS ? '$packageName/service' : '$packageName/app',
    );
    final vendorId = await channel.invokeMethod<String>('vendorDeviceId');
    if (vendorId == null || vendorId.isEmpty) return null;
    return sharedDeviceIdOf(vendorId);
  } catch (_) {
    return null;
  }
}
