import 'dart:io';

/// Whether [address] names this machine: `localhost` or a loopback address,
/// whose traffic never leaves it, so plain HTTP to it is safe.
bool isLoopback(Uri address) =>
    address.host == 'localhost' ||
    (InternetAddress.tryParse(address.host)?.isLoopback ?? false);
