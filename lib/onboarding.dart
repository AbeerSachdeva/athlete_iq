import 'package:flutter/material.dart';

import 'main.dart';
import 'training.dart';
import 'brand_logo.dart';
import 'training_camera.dart';
import 'performance_ui.dart';

class AthleteProfile {
  final String name, email;
  String get role => 'Athlete';
  final List<String> sports;
  const AthleteProfile({
    required this.name,
    required this.email,
    required this.sports,
  });
}

// Session-only prototype accounts. Never persisted or sent to a server.
class DemoAccount {
  final AthleteProfile profile;
  final String password;
  const DemoAccount(this.profile, this.password);
}

final Map<String, DemoAccount> _accounts = {};

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});
  void open(BuildContext context, bool signIn) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => AccountPage(signIn: signIn)),
  );
  @override
  Widget build(BuildContext context) => PerformanceWelcome(
    onSignup: () => open(context, false),
    onSignIn: () => open(context, true),
  );
}

final _buttonStyle = FilledButton.styleFrom(
  backgroundColor: lime,
  foregroundColor: ivory,
  padding: const EdgeInsets.all(19),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
);

class AccountPage extends StatefulWidget {
  final bool signIn;
  const AccountPage({super.key, required this.signIn});
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      other = TextEditingController();
  final selected = <String>{};
  String? error;
  bool obscure = true;
  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    other.dispose();
    super.dispose();
  }

  void submit() {
    FocusScope.of(context).unfocus();
    setState(() => error = null);
    if (!form.currentState!.validate()) return;
    final address = email.text.trim().toLowerCase();
    late AthleteProfile profile;
    if (widget.signIn) {
      final account = _accounts[address];
      if (account == null || account.password != password.text) {
        setState(
          () => error = 'Email or password is incorrect. Create a demo account first if you haven’t already.',
        );
        return;
      }
      profile = account.profile;
    } else {
      if (selected.isEmpty) {
        setState(
          () => error = 'Choose at least one sport to complete your profile.',
        );
        return;
      }
      if (_accounts.containsKey(address)) {
        setState(
          () => error =
              'An account with this email already exists. Please sign in.',
        );
        return;
      }
      profile = AthleteProfile(
        name: name.text.trim(),
        email: address,
        sports: normalizeSports(
          selected.map((s) => s == 'Other' ? other.text.trim() : s).toList(),
        ),
      );
      _accounts[address] = DemoAccount(profile, password.text);
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => ProfileHome(profile: profile)),
      (route) => false,
    );
  }

  Widget field(
    String label,
    TextEditingController controller, {
    bool secret = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: TextFormField(
      controller: controller,
      obscureText: secret && obscure,
      keyboardType: label == 'Email address'
          ? TextInputType.emailAddress
          : TextInputType.text,
      autocorrect: !secret,
      enableSuggestions: !secret,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: paper,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        suffixIcon: secret
            ? IconButton(
                tooltip: obscure ? 'Show password' : 'Hide password',
                onPressed: () => setState(() => obscure = !obscure),
                icon: Icon(
                  obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              )
            : null,
      ),
      validator: (v) {
        if (v == null || v.trim().isEmpty) {
          return 'Enter your ${label.toLowerCase()}.';
        }
        if (label == 'Email address' &&
            !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v.trim())) {
          return 'Enter a valid email address.';
        }
        if (secret && !widget.signIn && v.length < 8) {
          return 'Use at least 8 characters.';
        }
        return null;
      },
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.signIn ? 'Sign in' : 'Create account')),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AthleteLogo(width: 100, onDark: true),
                  const SizedBox(height: 18),
                  Text(
                    widget.signIn ? 'Welcome back.' : 'Let’s get to know you.',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.signIn ? 'Sign in to your ATHLETEIQ demo profile.' : 'One profile. All your sports. Your journey starts here.',
                    style: const TextStyle(color: muted, height: 1.6),
                  ),
                  const SizedBox(height: 28),
                  if (!widget.signIn) field('Full name', name),
                  field('Email address', email),
                  field('Password', password, secret: true),
                  if (!widget.signIn) ...[
                    const Text(
                      'What do you play?',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 19,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Choose all that apply. You can select multiple sports.',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                    const SizedBox(height: 13),
                    Wrap(
                      spacing: 9,
                      runSpacing: 8,
                      children: [...sports, 'Other']
                          .map(
                            (s) => FilterChip(
                              label: Text(s),
                              selected: selected.contains(s),
                              selectedColor: blue.withValues(alpha: .14),
                              onSelected: (v) => setState(() {
                                if (v) {
                                  selected.add(s);
                                } else {
                                  selected.remove(s);
                                }
                              }),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 18),
                    if (selected.contains('Other'))
                      field('Other sports (separate with commas)', other),
                  ],
                  if (!widget.signIn) ...[
                    OutlinedButton.icon(
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        showDragHandle: true,
                        builder: (_) => SafeArea(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(24),
                            child: const Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Set up your workout camera',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 16),
                                TrainingCamera(),
                              ],
                            ),
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.videocam_outlined),
                      label: const Text('Try workout camera (optional)'),
                    ),
                    const SizedBox(height: 18),
                  ],
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: submit,
                      style: _buttonStyle,
                      child: Text(widget.signIn ? 'Sign in' : 'Create account'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AccountPage(signIn: !widget.signIn),
                        ),
                      ),
                      child: Text(
                        widget.signIn
                            ? 'New here? Create account'
                            : 'Already have an account? Sign in',
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Demo only: use a sample password, not a real one. Accounts and profiles are stored in memory and reset when the app restarts.',
                    style: TextStyle(color: muted, fontSize: 11, height: 1.6),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class ProfileHome extends StatelessWidget {
  final AthleteProfile profile;
  const ProfileHome({super.key, required this.profile});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: AthleteHome(profile: profile),
    floatingActionButton: FloatingActionButton.small(
      tooltip: 'Your profile',
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.name,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${profile.email} • ${profile.role}',
                  style: const TextStyle(color: muted),
                ),
                const SizedBox(height: 20),
                const Text(
                  'YOUR SPORTS',
                  style: TextStyle(
                    color: muted,
                    fontSize: 11,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: profile.sports
                      .map((s) => Chip(label: Text(s)))
                      .toList(),
                ),
                const SizedBox(height: 20),
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const WelcomePage()),
                      (_) => false,
                    );
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      ),
      child: const Icon(Icons.person_outline),
    ),
  );
}
