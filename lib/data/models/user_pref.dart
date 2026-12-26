/// 用户偏好键值模型。
class UserPref {
  const UserPref({
    required this.key,
    this.value,
  });

  final String key;
  final String? value;

  Map<String, Object?> toMap() => <String, Object?>{
        'key': key,
        'value': value,
      };

  factory UserPref.fromMap(Map<String, Object?> map) => UserPref(
        key: (map['key'] as String?) ?? '',
        value: map['value'] as String?,
      );
}
