class UserSettings {
  final String? email;
  final String timezone;
  final bool defaultReminderEnabled;

  /// Minutes since midnight in the user's timezone.
  final int defaultReminderMinutesOfDay;
  final String defaultReminderMessage;

  const UserSettings({
    this.email,
    required this.timezone,
    this.defaultReminderEnabled = false,
    this.defaultReminderMinutesOfDay = 9 * 60,
    this.defaultReminderMessage = 'Time to work on your streak',
  });

  Map<String, dynamic> toJson() => {
        if (email != null) 'email': email,
        'timezone': timezone,
        'defaultReminderEnabled': defaultReminderEnabled,
        'defaultReminderMinutesOfDay': defaultReminderMinutesOfDay,
        'defaultReminderMessage': defaultReminderMessage,
      };

  factory UserSettings.fromJson(Map<String, dynamic> j) => UserSettings(
        email: j['email'] as String?,
        timezone: j['timezone'] as String? ?? 'UTC',
        defaultReminderEnabled: j['defaultReminderEnabled'] as bool? ?? false,
        defaultReminderMinutesOfDay:
            j['defaultReminderMinutesOfDay'] as int? ?? 9 * 60,
        defaultReminderMessage: j['defaultReminderMessage'] as String? ??
            'Time to work on your streak',
      );

  UserSettings copyWith({
    String? email,
    String? timezone,
    bool? defaultReminderEnabled,
    int? defaultReminderMinutesOfDay,
    String? defaultReminderMessage,
  }) =>
      UserSettings(
        email: email ?? this.email,
        timezone: timezone ?? this.timezone,
        defaultReminderEnabled:
            defaultReminderEnabled ?? this.defaultReminderEnabled,
        defaultReminderMinutesOfDay:
            defaultReminderMinutesOfDay ?? this.defaultReminderMinutesOfDay,
        defaultReminderMessage:
            defaultReminderMessage ?? this.defaultReminderMessage,
      );
}
