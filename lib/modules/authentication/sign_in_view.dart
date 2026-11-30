import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import 'sign_in_controller.dart';

class SignInView extends GetView<SignInController> {
  const SignInView({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Sign in')),
      body: SafeArea(
        child: Form(
          key: controller.formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.page),
            children: [
              Text('Save places and track your tests', style: text.headlineSmall),
              const SizedBox(height: AppSpacing.sm),
              Text('Browsing and speed testing never need an account.', style: text.bodyMedium),
              const SizedBox(height: AppSpacing.lg),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(color: AppColors.sampleSoft, borderRadius: AppRadius.mdRadius),
                child: Text(
                  'Preview sign-in: no account is created and nothing leaves this device. '
                  'Firebase Authentication will replace this screen.',
                  style: text.bodySmall!.copyWith(color: AppColors.sampleText),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              TextFormField(
                controller: controller.nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: const InputDecoration(labelText: 'Name'),
                validator: controller.validateName,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: controller.emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: 'Email'),
                validator: controller.validateEmail,
                onFieldSubmitted: (_) => controller.submit(),
              ),
              const SizedBox(height: AppSpacing.xl),
              Obx(
                () => FilledButton(
                  onPressed: controller.submitting.value ? null : controller.submit,
                  child: controller.submitting.value
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Continue'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
