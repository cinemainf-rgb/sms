class MikrotikProfileSpec {
  final int code;
  final String name;
  final double fullPrice; // السعر الكامل للباقة (يُستخدم أيضاً عند التجديد)
  final String quotaLabel;
  final int validityDays;

  const MikrotikProfileSpec({
    required this.code,
    required this.name,
    required this.fullPrice,
    required this.quotaLabel,
    required this.validityDays,
  });
}

class MikrotikConstants {
  MikrotikConstants._();

  // البروفايلات الثابتة المعتمدة
  static const List<int> allowedProfileCodes = [20, 50, 100, 200];

  static const Map<int, MikrotikProfileSpec> profiles = {
    20: MikrotikProfileSpec(
      code: 20,
      name: 'باقة 20',
      fullPrice: 20.0,
      quotaLabel: '2 GB',
      validityDays: 3,
    ),
    50: MikrotikProfileSpec(
      code: 50,
      name: 'باقة 50',
      fullPrice: 50.0,
      quotaLabel: '8 GB',
      validityDays: 15,
    ),
    100: MikrotikProfileSpec(
      code: 100,
      name: 'باقة 100',
      fullPrice: 100.0,
      quotaLabel: '20 GB',
      validityDays: 30,
    ),
    200: MikrotikProfileSpec(
      code: 200,
      name: 'باقة 200',
      fullPrice: 200.0,
      quotaLabel: '45 GB',
      validityDays: 30,
    ),
  };

  // قاعدة التجديد: بنفس الكود وبسعر الباقة الجديدة كاملة وليس فرق السعر
  static const bool renewWithSameCode = true;
  static const bool chargeFullNewProfilePriceOnRenew = true;

  static double getRenewalCharge(int newProfileCode) {
    final spec = profiles[newProfileCode];
    if (spec == null) {
      throw ArgumentError('بروفايل غير مدعوم: $newProfileCode');
    }
    return spec.fullPrice;
  }
}
