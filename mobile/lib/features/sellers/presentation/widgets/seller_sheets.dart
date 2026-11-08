import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/core/theme/app_palette.dart';
import 'package:stockcheck_mobile/core/widgets/app_text_field.dart';
import 'package:stockcheck_mobile/core/widgets/primary_button.dart';
import 'package:stockcheck_mobile/core/widgets/status_badge.dart';
import 'package:stockcheck_mobile/features/sellers/domain/models/seller_model.dart';
import 'package:stockcheck_mobile/features/sellers/presentation/controllers/sellers_controller.dart';

/// Backend rule for usernames (`CreateUserRequest`): `^[A-Za-z0-9_.]{3,50}$`.
final RegExp _usernamePattern = RegExp(r'^[A-Za-z0-9_.]{3,50}$');
const int _minPasswordLength = 6;

enum SellerAction { edit, password, deactivate, activate }

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.child, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.textTheme.headlineSmall),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, size: 18, color: p.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: p.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    this.enabled = true,
    this.validator,
    this.textInputAction,
  });

  final TextEditingController controller;
  final String label;
  final bool enabled;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      controller: widget.controller,
      label: widget.label,
      enabled: widget.enabled,
      obscureText: _obscure,
      validator: widget.validator,
      textInputAction: widget.textInputAction,
      suffix: IconButton(
        tooltip: _obscure ? 'Показать пароль' : 'Скрыть пароль',
        icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
        onPressed: () => setState(() => _obscure = !_obscure),
      ),
    );
  }
}

String? _passwordRules(String? value) {
  if (value == null || value.isEmpty) return 'Введите пароль';
  if (value.length < _minPasswordLength) {
    return 'Пароль должен содержать не менее $_minPasswordLength символов';
  }
  return null;
}

// ---------------------------------------------------------------------------
// Detail / actions
// ---------------------------------------------------------------------------

/// Seller summary with the available actions. Pops a [SellerAction].
class SellerDetailSheet extends StatelessWidget {
  const SellerDetailSheet({super.key, required this.seller});

  final SellerModel seller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);

    return _SheetFrame(
      title: seller.displayName,
      subtitle: '@${seller.username}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: StatusBadge(
              label: seller.active ? 'Активен' : 'Деактивирован',
              color: seller.active ? p.success : p.warning,
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(SellerAction.edit),
            child: const Text('Изменить данные'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(SellerAction.password),
            child: const Text('Сменить пароль'),
          ),
          const SizedBox(height: 10),
          seller.active
              ? OutlinedButton(
                  onPressed: () =>
                      Navigator.of(context).pop(SellerAction.deactivate),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.error,
                    side: BorderSide(color: p.error.withValues(alpha: 0.4)),
                  ),
                  child: const Text('Деактивировать'),
                )
              : PrimaryButton(
                  label: 'Активировать',
                  onPressed: () =>
                      Navigator.of(context).pop(SellerAction.activate),
                ),
          const SizedBox(height: 12),
          Text(
            seller.active
                ? 'Деактивированный продавец не сможет войти заново. История его продаж сохранится.'
                : 'Продавец сейчас не может войти в приложение.',
            style: theme.textTheme.bodySmall?.copyWith(color: p.textSecondary),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Create
// ---------------------------------------------------------------------------

/// Fields mirror the backend `CreateUserRequest`: username, password,
/// firstName (optional), lastName (optional). Pops `true` on success.
class CreateSellerSheet extends ConsumerStatefulWidget {
  const CreateSellerSheet({super.key});

  @override
  ConsumerState<CreateSellerSheet> createState() => _CreateSellerSheetState();
}

class _CreateSellerSheetState extends ConsumerState<CreateSellerSheet> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _firstName.dispose();
    _lastName.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await ref
        .read(sellersControllerProvider.notifier)
        .create(
          username: _username.text.trim(),
          password: _password.text,
          firstName: _firstName.text,
          lastName: _lastName.text,
        );
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      title: 'Новый продавец',
      subtitle: 'Продавец будет привязан к вашему бизнесу автоматически.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) _InlineError(_error!),
            AppTextField(
              controller: _username,
              label: 'Логин',
              hint: 'Например, seller01',
              enabled: !_busy,
              textInputAction: TextInputAction.next,
              validator: (value) {
                final v = value?.trim() ?? '';
                if (v.isEmpty) return 'Введите логин';
                if (!_usernamePattern.hasMatch(v)) {
                  return 'От 3 до 50 символов: латиница, цифры, «_» и «.»';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _PasswordField(
              controller: _password,
              label: 'Пароль',
              enabled: !_busy,
              textInputAction: TextInputAction.next,
              validator: _passwordRules,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _firstName,
              label: 'Имя (необязательно)',
              enabled: !_busy,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _lastName,
              label: 'Фамилия (необязательно)',
              enabled: !_busy,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 24),
            PrimaryButton(label: 'Создать', isLoading: _busy, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Edit
// ---------------------------------------------------------------------------

class EditSellerSheet extends ConsumerStatefulWidget {
  const EditSellerSheet({super.key, required this.seller});

  final SellerModel seller;

  @override
  ConsumerState<EditSellerSheet> createState() => _EditSellerSheetState();
}

class _EditSellerSheetState extends ConsumerState<EditSellerSheet> {
  late final _firstName = TextEditingController(text: widget.seller.firstName ?? '');
  late final _lastName = TextEditingController(text: widget.seller.lastName ?? '');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await ref
        .read(sellersControllerProvider.notifier)
        .update(
          widget.seller.id,
          firstName: _firstName.text,
          lastName: _lastName.text,
        );
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      title: 'Данные продавца',
      subtitle: 'Логин: @${widget.seller.username} (изменить нельзя)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) _InlineError(_error!),
          AppTextField(
            controller: _firstName,
            label: 'Имя',
            enabled: !_busy,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _lastName,
            label: 'Фамилия',
            enabled: !_busy,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 24),
          PrimaryButton(label: 'Сохранить', isLoading: _busy, onPressed: _submit),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Password
// ---------------------------------------------------------------------------

class ChangePasswordSheet extends ConsumerStatefulWidget {
  const ChangePasswordSheet({super.key, required this.seller});

  final SellerModel seller;

  @override
  ConsumerState<ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends ConsumerState<ChangePasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await ref
        .read(sellersControllerProvider.notifier)
        .update(widget.seller.id, newPassword: _password.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      title: 'Новый пароль',
      subtitle: widget.seller.displayName,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) _InlineError(_error!),
            _PasswordField(
              controller: _password,
              label: 'Новый пароль',
              enabled: !_busy,
              textInputAction: TextInputAction.next,
              validator: _passwordRules,
            ),
            const SizedBox(height: 16),
            _PasswordField(
              controller: _confirm,
              label: 'Повторите пароль',
              enabled: !_busy,
              textInputAction: TextInputAction.done,
              validator: (value) =>
                  value != _password.text ? 'Пароли не совпадают' : null,
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Сменить пароль',
              isLoading: _busy,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
