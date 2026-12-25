import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_phoenix/flutter_phoenix.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:pref/pref.dart';
import 'package:prefs/prefs.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../generated/l10n.dart';
import '../utils/languages.dart';
import '../utils/sound_helper.dart';
import '../utils/storage_helper.dart';
import '../utils/tts_helper.dart';
import '../widgets/automatic_instruction_settings.dart';
import '../widgets/subtitle_appearance_settings.dart';
import 'oss_license_page.dart';
import 'default_workouts_page.dart';
import 'workout_import_dialog.dart';

/// change some settings of the app and display licenses
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  SettingsPageState createState() => SettingsPageState();
}

class SettingsPageState extends State<SettingsPage> {
  String _license = '';
  bool _retryingTts = false;

  @override
  void initState() {
    super.initState();
    _loadLicense();
  }

  Future<void> _retryTts() async {
    setState(() => _retryingTts = true);
    await TTSHelper.init();
    if (mounted) setState(() => _retryingTts = false);
  }

  void _loadLicense() async {
    var lic = await rootBundle.loadString('LICENSE');
    if (mounted)
      setState(() {
        _license = lic;
      });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(S.of(context).settings),
      ),
      body: PrefPage(
        children: [
          PrefTitle(
            title: Text(
              S.of(context).general,
            ),
          ),
          PrefLabel(
            title: const Text('Default workouts'),
            subtitle: const Text(
                'Enable or disable built-in workouts; edits are kept'),
            onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DefaultWorkoutsPage())),
          ),
          PrefDropdown(
            title: Text(S.of(context).language),
            items: Languages.languages
                .map(
                  (lang) => DropdownMenuItem(
                    value: lang.localeCode,
                    child: Text(lang.displayName),
                  ),
                )
                .toList(),
            onChange: (String? value) {
              var lang = Languages.fromLocaleCode(value!);
              setState(() {
                S.load(Locale(lang.localeCode));
                TTSHelper.setLanguage(lang.languageCode);
              });
            },
            pref: 'lang',
          ),
          PrefDropdown(
            title: Text(S.of(context).theme),
            pref: 'theme',
            onChange: (_) {
              Phoenix.rebirth(context);
            },
            items: [
              DropdownMenuItem(
                value: 'dark',
                child: Text(S.of(context).theme_dark),
              ),
              DropdownMenuItem(
                value: 'light',
                child: Text(S.of(context).theme_light),
              ),
              DropdownMenuItem(
                value: 'system',
                child: Text(S.of(context).theme_system),
              ),
            ],
          ),
          PrefSwitch(
            title: Text(S.of(context).keepScreenAwake),
            pref: 'wakelock',
          ),
          PrefSwitch(
            title: Text(S.of(context).settingHalfway),
            pref: 'halftime',
          ),
          PrefSwitch(
            title: Text(S.of(context).playTickEverySecond),
            pref: 'ticks',
          ),
          PrefSwitch(
            title: Text(S.of(context).expanded_setlist),
            subtitle: Text(S.of(context).expanded_setlist_info),
            pref: 'expanded_setlist',
          ),
          PrefTitle(
            title: Text(
              S.of(context).backup,
            ),
          ),
          PrefLabel(
            title: Text(S.of(context).export),
            onTap: exportAllWorkouts,
          ),
          PrefLabel(
            title: Text(S.of(context).import),
            onTap: () async {
              final count = await showWorkoutImport(context);
              if (count == null || !context.mounted) return;
              Fluttertoast.showToast(msg: S.of(context).importedCount(count));
            },
          ),
          PrefTitle(
            title: Text(
              S.of(context).soundOutput,
            ),
          ),
          PrefRadio(
            title: Text(S.of(context).noSound),
            value: 'none',
            pref: 'sound',
            subtitle: Text(S.of(context).noSoundDesc),
            onSelect: () {
              TTSHelper.stopInstructions();
              TTSHelper.useTTS = false;
              SoundHelper.useSound = false;
            },
          ),
          PrefRadio(
            title: Text(S.of(context).useTTS),
            value: 'tts',
            pref: 'sound',
            subtitle: Text(S.of(context).useTTSDesc),
            disabled: !TTSHelper.available,
            onSelect: () {
              TTSHelper.stopInstructions();
              TTSHelper.useTTS = true;
              SoundHelper.useSound = false;
            },
          ),
          PrefRadio(
            title: Text(S.of(context).useSound),
            value: 'beep',
            pref: 'sound',
            subtitle: Text(S.of(context).useSoundDesc),
            onSelect: () {
              TTSHelper.stopInstructions();
              TTSHelper.useTTS = false;
              SoundHelper.useSound = true;
            },
          ),
          PrefTitle(
            title: Text(
              S.of(context).tts,
            ),
          ),
          if (!TTSHelper.available)
            ListTile(
              title: Text(kIsWeb
                  ? 'TTS is unavailable in this web app.'
                  : 'Text-to-Speech is unavailable'),
              subtitle: const Text(
                  'Check that a speech engine and voice data are installed in your device settings, then retry. After recovery, select Use Text-to-Speech above.'),
              trailing: kIsWeb
                  ? null
                  : TextButton(
                      onPressed: _retryingTts ? null : _retryTts,
                      child: Text(_retryingTts ? 'Retrying…' : 'Retry'),
                    ),
            ),
          PrefDropdown(
            title: Text(S.of(context).ttsEngine),
            pref: 'tts_engine',
            subtitle: Text(S.of(context).ttsEngineDesc),
            items: TTSHelper.engines
                .map(
                  (e) => DropdownMenuItem(
                    value: e,
                    child: Text(e),
                  ),
                )
                .toList(),
            disabled: !TTSHelper.available,
            onChange: (String? value) {
              if (value != null) _retryTts();
            },
          ),
          PrefDropdown(
            title: Text(S.of(context).ttsVoice),
            pref: 'tts_voice',
            subtitle: Text(S.of(context).ttsVoiceDesc),
            items: TTSHelper.voices
                .where(
                  (voice) =>
                      voice.locale == Prefs.getString('tts_lang', 'en-US'),
                )
                .toList()
                .asMap()
                .entries
                .map(
                  (voice) => DropdownMenuItem(
                    value: voice.value.name,
                    child: Text(
                      '${S.of(context).voice} ${voice.key + 1} (${voice.value.name})',
                    ),
                  ),
                )
                .toList(),
            disabled: !TTSHelper.available,
            onChange: (String? value) {
              TTSHelper.flutterTts.setVoice({
                "name": value!,
                "locale": Prefs.getString('tts_lang', 'en-US'),
              });
            },
          ),
          const AutomaticInstructionSettings(),
          const SubtitleAppearanceSettings(),
          PrefSwitch(
            title: Text(S.of(context).announceUpcomingExercise),
            pref: 'tts_next_announce',
            subtitle: Text(S.of(context).AnnounceUpcomingExerciseDesc),
            disabled: !TTSHelper.available,
          ),
          const PrefTitle(title: Text('About and privacy')),
          const PrefLabel(
            title: Text('General fitness tool'),
            subtitle: Text(
                'This app is not a medical device and does not diagnose, treat, cure or prevent medical conditions. Consult a qualified healthcare professional for medical advice.'),
          ),
          PrefLabel(
            title: const Text('Privacy policy'),
            subtitle: const Text(
                'How workouts, barcode lookups, speech and exports use data'),
            onTap: () => launchUrlString(
                'https://pragament.github.io/flutter_fitness_app/privacy.html'),
          ),
          PrefLabel(
            title: const Text('App website and support'),
            onTap: () => launchUrlString(
                'https://pragament.github.io/flutter_fitness_app/'),
          ),
          PrefTitle(
            title: Text(
              S.of(context).licenses,
            ),
          ),
          PrefLabel(
            title: Text(S.of(context).viewOnGithub),
            subtitle: Text(S.of(context).reportIssuesOrRequestAFeature),
            onTap: () {
              launchUrlString(
                'https://github.com/Pragament/flutter_fitness_app',
              );
            },
          ),
          PrefLabel(
            title: Text(S.of(context).viewLicense),
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => Dialog(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          S.of(context).title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(_license),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          PrefLabel(
            title: Text(S.of(context).viewOSSLicenses),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const OssLicensesPage(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
