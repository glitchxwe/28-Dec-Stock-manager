# StockFlow

**Zero-backend, 100% offline-first inventory management** built with Flutter (Dart), Hive local storage, Riverpod state management, deterministic 16-digit User IDs, and strict Owner/Staff RBAC.

## Key Features

- **100% Offline-First & Zero-Backend**: All users, products, and immutable stock ledger entries live locally on device using Hive JSON boxes—works on Android, iOS, Web, and Desktop with zero `build_runner` code generation.
- **Deterministic 16-Digit User ID**: Normalizes email (`trim().toLowerCase()`), computes SHA-256 (`crypto`), reads the first 8 bytes as an unsigned 64-bit `BigInt` (safe across Dart VM and Web JS), and formats modulo `10^16` zero-padded to 16 numeric digits.
- **Role-Based Access Control (RBAC)**:
  - **Owner**: Full access—product CRUD, deletion, purchase cost & profit margins, inventory valuation, team management, optional 4-digit PIN lock, negative-stock guardrail toggle, full JSON/CSV backup & restore, and Shift Log merging.
  - **Staff**: Day-to-day Stock In / Stock Out, barcode/QR scanning, low-stock alerts, product lookup, and Shift Log export. Restricted from purchase costs, profit margins, master record deletion, and role changes.
- **Offline Onboarding & Data Sync**:
  - **Staff Invite QR / JSON**: Share store catalog and pre-approved staff email without any server. Importing locks that device instance into Staff mode.
  - **Shift Log Sync**: Staff exports daily movements as a JSON file or QR code; Owner scans/imports to merge entries tagged with the staff member's 16-digit ID (deduplicated by movement ID).
- **Immutable Stock Ledger**: Every stock change appends an entry (`movement_id`, `product_id`, `type`, `quantity_delta`, `note`, `timestamp`, `performed_by_user_id`).

## Getting Started

1. Ensure Flutter SDK `>= 3.2.0` is installed (or upload directly to [FlutLab](https://flutlab.io/) / GitHub Codespaces).
2. Install packages:
   ```bash
   flutter pub get
   ```
3. Run unit tests:
   ```bash
   flutter test
   ```
4. Launch the app:
   ```bash
   flutter run
   ```

## Uploading from Mobile Chrome

See `GITHUB_MOBILE_UPLOAD_GUIDE.md` for step-by-step instructions tailored for uploading to GitHub using Chrome on a phone or tablet.
