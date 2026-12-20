# rupa_rempah_app

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Payment and shipping API keys

The PHP endpoints read `MIDTRANS_SERVER_KEY` and `RAJAONGKIR_API_KEY` from
`backend/api/local_secrets.php`. Keep this local file out of version control
and do not include either key in the Flutter app. The API directory blocks
direct HTTP access to the secrets file with `.htaccess`.

The payment endpoint uses Midtrans Sandbox and recalculates product and
shipping amounts on the server before creating a transaction.
