import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_text_field.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = Provider.of<AuthProvider>(context, listen: false).appUser;
    if (user != null) {
      _nameController.text = user.displayName;
      _phoneController.text = user.phoneNumber;
      _addressController.text = user.address;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    
    return Scaffold(
      appBar: AppBar(title: const Text('Chỉnh sửa thông tin')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            CustomTextField(controller: _nameController, label: 'Họ tên'),
            const SizedBox(height: 12),
            CustomTextField(controller: _phoneController, label: 'Số điện thoại', keyboardType: TextInputType.phone),
            const SizedBox(height: 12),
            CustomTextField(controller: _addressController, label: 'Địa chỉ', maxLines: 2),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: authProvider.isLoading ? null : () async {
                  final success = await authProvider.updateProfile(
                    displayName: _nameController.text,
                    phoneNumber: _phoneController.text,
                    address: _addressController.text,
                  );
                  if (success && mounted) Navigator.pop(context);
                },
                child: authProvider.isLoading ? const CircularProgressIndicator() : const Text('Lưu thay đổi'),
              ),
            )
          ],
        ),
      ),
    );
  }
}