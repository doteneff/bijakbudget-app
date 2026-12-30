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

  Future<void> _pickAvatar() => attempt(context, () async {
        // Resizing keeps the upload well under the server's 2 MB limit.
        final file = await ImagePicker().pickImage(
            source: ImageSource.gallery, maxWidth: 512, imageQuality: 85);
        if (file == null) return;
        final user = await ref
            .read(apiProvider)
            .uploadAvatar(await file.readAsBytes(), file.name);
        ref.read(sessionProvider.notifier).updateUser(user);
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
                child: CircleAvatar(
                  radius: 52,
                  backgroundColor: Colors.white,
                  child:
                      Avatar(name: user.name, url: user.avatarUrl, radius: 48),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                    onPressed: _pickAvatar, child: const Text('Ganti foto')),
                if (user.avatarUrl != null)
                  TextButton(
                      onPressed: _removeAvatar,
                      child: const Text('Hapus foto')),
              ],
            ),
            const SizedBox(height: 12),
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
            const SizedBox(height: 24),
            BusyButton('Simpan', onPressed: _save),
          ],
        ),
      ),
    );
  }
}
