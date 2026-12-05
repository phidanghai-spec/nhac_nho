// Màn hình Đăng ký / Đăng nhập cục bộ (100% offline) theo phong cách Warm Editorial Bento.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../../domain/entities/user_settings.dart';
import '../theme/app_theme.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _displayNameController = TextEditingController();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isRegister = true;
  bool _obscurePassword = true;
  bool _submitting = false;
  ExperiencePersona _selectedPersona = ExperiencePersona.standard;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _detectInitialMode();
  }

  Future<void> _detectInitialMode() async {
    try {
      final accounts = await ref.read(authRepositoryProvider).getAllAccounts();
      if (mounted) {
        setState(() {
          _isRegister = accounts.isEmpty;
        });
      }
    } catch (_) {
      // Giữ mặc định Đăng ký nếu không đọc được danh sách tài khoản.
    }
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final authController = ref.read(authControllerProvider.notifier);
      if (_isRegister) {
        final result = await authController.register(
          displayName: _displayNameController.text,
          identifier: _identifierController.text,
          password: _passwordController.text,
          personaMode: _selectedPersona,
        );
        if (!mounted) return;
        if (!result.success) {
          setState(() {
            _errorMessage =
                result.errorMessage ?? 'Không thể tạo tài khoản lúc này.';
          });
          return;
        }
        final currentSettings =
            ref.read(userSettingsProvider).value ?? const UserSettings();
        await ref.read(userSettingsProvider.notifier).save(
              currentSettings.copyWith(personaMode: _selectedPersona),
            );
        if (mounted) {
          context.go('/onboarding');
        }
      } else {
        final result = await authController.login(
          identifier: _identifierController.text,
          password: _passwordController.text,
        );
        if (!mounted) return;
        if (!result.success || result.account == null) {
          setState(() {
            _errorMessage =
                result.errorMessage ?? 'Thông tin đăng nhập chưa chính xác.';
          });
          return;
        }
        final account = result.account!;
        final currentSettings =
            ref.read(userSettingsProvider).value ?? const UserSettings();
        await ref.read(userSettingsProvider.notifier).save(
              currentSettings.copyWith(personaMode: account.personaMode),
            );
        if (!mounted) return;
        if (account.hasCompletedProfileSetup) {
          context.go('/home');
        } else {
          context.go('/onboarding');
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Đã xảy ra sự cố khi xử lý thông tin. Vui lòng thử lại.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = BentoPalette.of(context, persona: _selectedPersona);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: palette.surfaceBase,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'NHẮC NHỞ · NHỊP SỐNG KHOA HỌC',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: palette.accentSage,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isRegister
                        ? 'Khởi tạo hồ sơ sinh hoạt của riêng bạn'
                        : 'Chào mừng bạn quay lại',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: palette.inkPrimary,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isRegister
                        ? 'Thiết lập tài khoản cục bộ để cá nhân hóa lịch ăn uống, giấc ngủ và nhắc uống thuốc.'
                        : 'Đăng nhập để tiếp tục theo dõi lịch sinh hoạt và thói quen đã lưu trên thiết bị.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: palette.inkSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _ModeToggleBar(
                    isRegister: _isRegister,
                    palette: palette,
                    reduceMotion: reduceMotion,
                    onChanged: (register) {
                      setState(() {
                        _isRegister = register;
                        _errorMessage = null;
                      });
                    },
                  ),
                  const SizedBox(height: 20),
                  if (_errorMessage != null) ...[
                    Container(
                      key: const Key('auth_error_banner'),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.accentCoralSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: palette.accentCoral),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            LucideIcons.circleAlert,
                            size: 20,
                            color: palette.accentCoral,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: palette.inkPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: palette.surfaceCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: palette.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_isRegister) ...[
                          TextField(
                            key: const Key('auth_display_name'),
                            controller: _displayNameController,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Họ tên hiển thị',
                              hintText: 'VD: Minh Anh',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        TextField(
                          key: const Key('auth_identifier'),
                          controller: _identifierController,
                          textInputAction: TextInputAction.next,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Tên đăng nhập / SĐT / Email',
                            hintText: 'VD: minhanh hoặc 0901234567',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          key: const Key('auth_password'),
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: 'Mật khẩu',
                            hintText: 'Ít nhất 4 ký tự',
                            border: const OutlineInputBorder(),
                            suffixIcon: Semantics(
                              label: _obscurePassword
                                  ? 'Hiện mật khẩu'
                                  : 'Ẩn mật khẩu',
                              button: true,
                              child: IconButton(
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                                icon: Icon(
                                  _obscurePassword
                                      ? LucideIcons.eye
                                      : LucideIcons.eyeOff,
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (_isRegister) ...[
                          const SizedBox(height: 20),
                          Text(
                            'CHẾ ĐỘ GIAO DIỆN PHÙ HỢP',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: palette.inkSecondary,
                              letterSpacing: 0.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: ExperiencePersona.values.map((persona) {
                              final selected = _selectedPersona == persona;
                              final shortLabel = switch (persona) {
                                ExperiencePersona.standard => 'Tiêu chuẩn',
                                ExperiencePersona.seniorEasy =>
                                  'Người lớn tuổi',
                                ExperiencePersona.kidsFun => 'Trẻ em',
                              };
                              return _TonalOptionChip(
                                label: shortLabel,
                                selected: selected,
                                palette: palette,
                                onTap: () {
                                  setState(() => _selectedPersona = persona);
                                },
                              );
                            }).toList(),
                          ),
                        ],
                        const SizedBox(height: 24),
                        ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 54),
                          child: FilledButton(
                            key: const Key('auth_submit_button'),
                            onPressed: _submitting ? null : _submit,
                            child: _submitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    _isRegister
                                        ? 'Tạo tài khoản & Thiết lập hồ sơ'
                                        : 'Đăng nhập',
                                    textAlign: TextAlign.center,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: palette.bentoTodo,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: palette.cardBorder),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.shieldCheck,
                          size: 18,
                          color: palette.accentSage,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '100% lưu cục bộ trên máy — bảo mật tuyệt đối',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.inkPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeToggleBar extends StatelessWidget {
  const _ModeToggleBar({
    required this.isRegister,
    required this.palette,
    required this.reduceMotion,
    required this.onChanged,
  });

  final bool isRegister;
  final BentoPalette palette;
  final bool reduceMotion;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.bentoTodo,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              key: const Key('auth_tab_register'),
              label: 'Đăng ký',
              selected: isRegister,
              palette: palette,
              reduceMotion: reduceMotion,
              textStyle: theme.textTheme.labelLarge,
              onTap: () => onChanged(true),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SegmentButton(
              key: const Key('auth_tab_login'),
              label: 'Đăng nhập',
              selected: !isRegister,
              palette: palette,
              reduceMotion: reduceMotion,
              textStyle: theme.textTheme.labelLarge,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    super.key,
    required this.label,
    required this.selected,
    required this.palette,
    required this.reduceMotion,
    required this.textStyle,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final BentoPalette palette;
  final bool reduceMotion;
  final TextStyle? textStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 180),
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? palette.surfaceCard : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? palette.cardBorder : Colors.transparent,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: textStyle?.copyWith(
              color: selected ? palette.inkPrimary : palette.inkSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _TonalOptionChip extends StatelessWidget {
  const _TonalOptionChip({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final BentoPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? palette.accentSageSoft : palette.bentoTodo,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? theme.colorScheme.primary : palette.cardBorder,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(
                  LucideIcons.check,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: palette.inkPrimary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
