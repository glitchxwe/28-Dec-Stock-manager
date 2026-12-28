# Uploading StockFlow to GitHub from Mobile Chrome

GitHub's mobile/tablet Chrome UI works smoothly when you know which method fits best. Pick **Option A** (fastest) or **Option B** (direct browser upload without any terminal).

## Option A — Fastest: GitHub Codespaces / Web Terminal (Recommended on Tablet Chrome)

1. Open [github.com](https://github.com) in Chrome and tap **+** → **New repository**.
2. Name it `stockflow` and tap **Create repository** (check **Add a README file**).
3. On your new repo page, tap **Code** → **Codespaces** → **Create codespace on main**.
4. Inside the browser editor, drag and drop `stockflow_flutter_project.zip` into the file explorer (or tap the menu → **Upload**).
5. In the bottom terminal, run:
   ```bash
   unzip -o stockflow_flutter_project.zip -d .
   rm stockflow_flutter_project.zip
   git add .
   git commit -m "Initial StockFlow Flutter app"
   git push
   ```

## Option B — Pure Mobile Chrome UI (No Terminal)

Because mobile Chrome's file picker cannot select nested folders at once, upload files by folder:

1. Extract `stockflow_flutter_project.zip` in your phone/tablet Files app first.
2. In your GitHub repository, tap **Add file** → **Upload files** to upload the root files:
   - `pubspec.yaml`
   - `analysis_options.yaml`
   - `.gitignore`
   - `README.md`
   - `GITHUB_MOBILE_UPLOAD_GUIDE.md`
3. For each subfolder, tap **Add file** → **Create new file** and type the path with a slash `/` (GitHub automatically creates the folder when you type `/`). Example:
   - Type `lib/main.dart` → paste/commit → then use **Upload files** inside `lib/` to upload multiple files in that folder at once!

### Folder Upload Checklist

1. **Root**: `pubspec.yaml`, `analysis_options.yaml`, `.gitignore`, `README.md`, `GITHUB_MOBILE_UPLOAD_GUIDE.md`
2. **`.github/workflows/`**: `flutter_ci.yml`
3. **`lib/`**: `main.dart`
4. **`lib/core/`**: `app_theme.dart`, `id_generator.dart`, `rbac.dart`
5. **`lib/models/`**: `app_settings.dart`, `product.dart`, `stock_movement.dart`, `user_profile.dart`
6. **`lib/providers/`**: `stockflow_provider.dart`
7. **`lib/services/`**: `backup_service.dart`, `format_utils.dart`, `local_db_service.dart`
8. **`lib/widgets/`**: `profile_switch_dialog.dart`, `stock_adjustment_sheet.dart`
9. **`lib/screens/`**: `dashboard_screen.dart`, `home_shell.dart`, `inventory_screen.dart`, `ledger_screen.dart`, `login_screen.dart`, `product_form_screen.dart`, `scanner_screen.dart`, `team_settings_screen.dart`
10. **`test/`**: `id_generator_test.dart`

## Running in FlutLab (Browser IDE)

Once pushed to GitHub, open [flutlab.io](https://flutlab.io/) in Chrome → **Create Project** → **Import from GitHub** → select your `stockflow` repository → press **Build** / **Run**. Because StockFlow uses Hive with JSON maps instead of code generation, no `build_runner` step is needed.
