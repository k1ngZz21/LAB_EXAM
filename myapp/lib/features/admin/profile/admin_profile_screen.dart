import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class AdminProfileData {
  const AdminProfileData({
    required this.fullName,
    required this.email,
    required this.username,
  });

  final String fullName;
  final String email;
  final String username;
}

class AdminProfileScreen extends StatefulWidget {
  const AdminProfileScreen({
    required this.fullName,
    required this.email,
    required this.username,
    required this.onSave,
    super.key,
  });

  final String fullName;
  final String email;
  final String username;
  final ValueChanged<AdminProfileData> onSave;

  @override
  State<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends State<AdminProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _usernameController;
  final _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.fullName);
    _emailController = TextEditingController(text: widget.email);
    _usernameController = TextEditingController(text: widget.username);
  }

  @override
  void didUpdateWidget(covariant AdminProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fullName != widget.fullName &&
        _nameController.text != widget.fullName) {
      _nameController.text = widget.fullName;
    }
    if (oldWidget.email != widget.email &&
        _emailController.text != widget.email) {
      _emailController.text = widget.email;
    }
    if (oldWidget.username != widget.username &&
        _usernameController.text != widget.username) {
      _usernameController.text = widget.username;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _saveChanges() {
    if (!_formKey.currentState!.validate()) return;

    widget.onSave(
      AdminProfileData(
        fullName: _nameController.text.trim(),
        email: _emailController.text.trim(),
        username: _usernameController.text.trim(),
      ),
    );
    _passwordController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth < 600 ? 16.0 : 28.0;

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            27,
            horizontalPadding,
            32,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1050),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Admin Profile',
                    style: TextStyle(
                      color: AppColors.darkCoffee,
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Manage your account details and password.',
                    style: TextStyle(color: AppColors.oliveGreen, fontSize: 13),
                  ),
                  const SizedBox(height: 24),
                  LayoutBuilder(
                    builder: (context, cardConstraints) {
                      final profileCard = _IdentityCard(
                        fullName: widget.fullName,
                        email: widget.email,
                        username: widget.username,
                      );
                      final formCard = _profileForm();

                      if (cardConstraints.maxWidth >= 820) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(width: 290, child: profileCard),
                            const SizedBox(width: 18),
                            Expanded(child: formCard),
                          ],
                        );
                      }

                      return Column(
                        children: [
                          profileCard,
                          const SizedBox(height: 18),
                          formCard,
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _profileForm() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.darkCoffee.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Personal information',
              style: TextStyle(
                color: AppColors.darkCoffee,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 18),
            _ProfileField(
              label: 'Full name',
              controller: _nameController,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter your full name.'
                  : null,
            ),
            const SizedBox(height: 14),
            _ProfileField(
              label: 'Email address',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                final email = value?.trim() ?? '';
                if (!email.contains('@') || !email.contains('.')) {
                  return 'Enter a valid email address.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            _ProfileField(
              label: 'Username',
              controller: _usernameController,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a username.'
                  : null,
            ),
            const SizedBox(height: 20),
            const Divider(color: AppColors.warmBeige),
            const SizedBox(height: 15),
            const Text(
              'Change password',
              style: TextStyle(
                color: AppColors.darkCoffee,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Leave blank to keep your current password.',
              style: TextStyle(color: AppColors.oliveGreen, fontSize: 11),
            ),
            const SizedBox(height: 12),
            _ProfileField(
              label: 'New password',
              controller: _passwordController,
              obscureText: true,
              validator: (value) {
                if (value != null && value.isNotEmpty && value.length < 8) {
                  return 'Use at least 8 characters.';
                }
                return null;
              },
            ),
            const SizedBox(height: 22),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: _saveChanges,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: const Text('Save changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.validator,
  });

  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.darkCoffee,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 7),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          validator: validator,
          decoration: InputDecoration(hintText: label, errorMaxLines: 2),
        ),
      ],
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({
    required this.fullName,
    required this.email,
    required this.username,
  });

  final String fullName;
  final String email;
  final String username;

  @override
  Widget build(BuildContext context) {
    final nameParts = fullName.trim().split(RegExp(r'\s+'));
    final initials = nameParts.length > 1
        ? '${nameParts.first[0]}${nameParts.last[0]}'.toUpperCase()
        : fullName.isEmpty
        ? 'A'
        : fullName[0].toUpperCase();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.darkCoffee.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 42,
            backgroundColor: AppColors.warmBeige,
            child: Text(
              initials,
              style: const TextStyle(
                color: AppColors.darkCoffee,
                fontSize: 25,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.darkCoffee,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Bookstore Administrator',
            style: TextStyle(color: AppColors.oliveGreen, fontSize: 11),
          ),
          const SizedBox(height: 21),
          const Divider(color: AppColors.warmBeige),
          const SizedBox(height: 11),
          _IdentityDetail(icon: Icons.email_outlined, value: email),
          const SizedBox(height: 14),
          _IdentityDetail(icon: Icons.alternate_email, value: username),
        ],
      ),
    );
  }
}

class _IdentityDetail extends StatelessWidget {
  const _IdentityDetail({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.oliveGreen),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.darkCoffee, fontSize: 12),
          ),
        ),
      ],
    );
  }
}
