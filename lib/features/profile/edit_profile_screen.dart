import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/models/models.dart';
import '../../core/providers/session_provider.dart';
import '../../core/widgets/ui.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final AppUser _initial = ref.read(sessionProvider).user!;
  late final _name = TextEditingController(text: _initial.name);
  late final _username = TextEditingController(text: _initial.username ?? '');
  late final _phone = TextEditingController(text: _initial.phone ?? '');

  bool _uploading = false;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await attempt(context, () async {
      final user = await ref.read(apiProvider).updateProfile({
        'name': _name.text.trim(),
        'username': _username.text.trim(),
        'phone': _phone.text.trim(),
      });
      ref.read(sessionProvider.notifier).updateUser(user);
    });
    if (ok && mounted) {
      showMessage(context, 'Profil disimpan');
      Navigator.pop(context);
    }
  }

  Future<void> _photoMenu(AppUser user) async {
    final url = user.avatarUrl;
    final choice = await openSheet<_PhotoChoice>(
        context, _PhotoSheet(hasPhoto: url != null));
    if (choice == null || !mounted) return;
    switch (choice) {
      case _PhotoChoice.view:
        if (url != null) {
          await openPhoto(context, 'Foto profil', avatarImage(url));
        }
      case _PhotoChoice.gallery:
        await _pickAvatar(ImageSource.gallery);
      case _PhotoChoice.camera:
        await _pickAvatar(ImageSource.camera);
      case _PhotoChoice.remove:
        final sure = await confirm(context,
            title: 'Hapus foto profil?',
            message: 'Inisial nama kamu akan tampil sebagai gantinya.',
            action: 'Hapus');
        if (sure && mounted) await _removeAvatar();
    }
  }

  Future<void> _pickAvatar(ImageSource source) => attempt(context, () async {
        // Resizing keeps the upload well under the server's 2 MB limit.
        final file = await ImagePicker()
            .pickImage(source: source, maxWidth: 512, imageQuality: 85);
        if (file == null || !mounted) return;
        setState(() => _uploading = true);
        try {
          final user = await ref
              .read(apiProvider)
              .uploadAvatar(await file.readAsBytes(), file.name);
          ref.read(sessionProvider.notifier).updateUser(user);
        } finally {
          if (mounted) setState(() => _uploading = false);
        }
      });

  Future<void> _removeAvatar() => attempt(context, () async {
        final user = await ref.read(apiProvider).deleteAvatar();
        ref.read(sessionProvider.notifier).updateUser(user);
      });

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(sessionProvider.select((s) => s.user)) ?? _initial;
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profil')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Aura(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: _PhotoButton(user,
                    busy: _uploading, onTap: () => _photoMenu(user)),
              ),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama'),
              validator: (v) =>
                  (v?.trim().isEmpty ?? true) ? 'Masukkan nama' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _username,
              autocorrect: false,
              decoration: const InputDecoration(
                  labelText: 'Username (opsional)', prefixText: '@'),
              validator: (v) => (v?.trim().isEmpty ?? true) ||
                      RegExp(r'^[a-zA-Z0-9_.]{3,30}$').hasMatch(v!.trim())
                  ? null
                  : '3–30 huruf, angka, titik, atau garis bawah',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration:
                  const InputDecoration(labelText: 'Nomor telepon (opsional)'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: user.email,
              enabled: false,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 18),
            BusyButton('Simpan', onPressed: _save),
          ],
        ),
      ),
    );
  }
}

enum _PhotoChoice { view, gallery, camera, remove }

/// The avatar with a camera badge. Tapping it opens the photo choices.
class _PhotoButton extends StatelessWidget {
  final AppUser user;
  final bool busy;
  final VoidCallback onTap;

  const _PhotoButton(this.user, {required this.busy, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: 'Foto profil',
      child: Semantics(
        button: true,
        child: Pressable(
          child: GestureDetector(
            onTap: busy ? null : onTap,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircleAvatar(
                  radius: 52,
                  backgroundColor: Colors.white,
                  child:
                      Avatar(name: user.name, url: user.avatarUrl, radius: 48),
                ),
                if (busy)
                  const CircleAvatar(
                    radius: 48,
                    backgroundColor: Colors.black45,
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.white,
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: colors.brightness == Brightness.dark
                          ? colors.surface
                          : colors.primary,
                      child: const Icon(PhosphorIconsFill.camera,
                          size: 17, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoSheet extends StatelessWidget {
  final bool hasPhoto;

  const _PhotoSheet({required this.hasPhoto});

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    Widget row(IconData icon, String label, _PhotoChoice choice,
            [Color? color]) =>
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 18),
          leading: Icon(icon, color: color),
          title: Text(label,
              style: TextStyle(fontWeight: FontWeight.w600, color: color)),
          onTap: () => Navigator.pop(context, choice),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Foto profil',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Material(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            if (hasPhoto)
              row(PhosphorIconsRegular.eye, 'Lihat foto', _PhotoChoice.view),
            row(PhosphorIconsRegular.image, 'Pilih dari galeri',
                _PhotoChoice.gallery),
            row(PhosphorIconsRegular.camera, 'Ambil foto', _PhotoChoice.camera),
            if (hasPhoto)
              row(PhosphorIconsRegular.trash, 'Hapus foto', _PhotoChoice.remove,
                  error),
          ]),
        ),
      ],
    );
  }
}
