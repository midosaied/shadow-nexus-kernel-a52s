<div align="center">

<img src="assets/banner.png" alt="Shadow Nexus Kernel" width="100%">

# Shadow Nexus Kernel

**SNK v1.0.2 · الاسم الكودي OBSIDIAN · من Shadow Engineering**

كيرنال لينكس 5.4 جاهز لـ KernelSU-Next لموبايل **Samsung Galaxy A52s 5G (`SM-A528B` / `a52sxq`)**،
مع Zygisk Next + Vector شغّالين بعد ريبوت عادي، وشبكة BBR/CAKE، وأدوات TTL/HL، وزيب يتفلّش من الريكفري.

![License](https://img.shields.io/badge/license-GPL--2.0-red)
![Device](https://img.shields.io/badge/device-SM--A528B-lightgrey)
![Kernel](https://img.shields.io/badge/linux-5.4.302-blue)
![Root](https://img.shields.io/badge/root-KernelSU--Next-orange)

[English](README.md) · [العربية](README.ar.md) · [Releases](https://github.com/midosaied/shadow-nexus-kernel-a52s/releases) · [FAQ](docs/FAQ.md)

</div>

<div dir="rtl">

---

## الهوية

| | |
|---|---|
| العلامة | SHADOW NEXUS |
| الكيرنال | Shadow Nexus Kernel (SNK v1.0.2، الاسم الكودي OBSIDIAN) |
| المطوّر | Shadow Engineering |
| الريبو | `shadow-nexus-kernel-a52s` |
| الزيب | `ShadowNexus-A528B-v1.0.2.zip` |

شعارات البانر دعاية مش قياسات: جدول الحالة تحت بيقول اللي اتأكد فعلاً. اسم إصدار الكيرنال (`uname -r`) **ماتغيّرش عمداً**: موديولات الفيندور بتتحقق منه وهترفض تتحمّل لو اتغيّر.

## ده إيه؟

وصفة بناء + باتشات + CI workflow (مش نسخة كاملة من سورس الكيرنال) بتطلّع كيرنال قابل للتفليش لـ Galaxy A52s 5G على روم مبني على LineageOS.

المشكلة اللي بيحلها: مع طريقة KernelSU-Next المعتادة (**kprobes**) تشغيل الموديولات في مرحلة البوت ماكانش بيشتغل على الجهاز ده، فـ Zygisk Next و Vector (Xposed) مكانوش بيشتغلوا بعد الريبوت. البناء بـ **manual hooks** حلّ المشكلة. التفاصيل: [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md).

## المميزات

| الميزة | الفايدة |
|---|---|
| KernelSU-Next (فرع legacy) بـ **manual hooks** | الروت شغّال، الموديولات بتشتغل في البوت، و Zygisk Next و Vector بيبدأوا لوحدهم |
| BBR + fq_codel (افتراضي، خيار `tweaks`) | إعدادات افتراضية لـ TCP والطوابير |
| CAKE qdisc | متاح لتنظيم الـ hotspot والتثبيت |
| أهداف `TTL` / `HL` في iptables | تغيير TTL / hop-limit للتثبيت |
| خيار Samsung USB VID/PID | تحويل معرّفات Google العامة لمعرّفات سامسونج وقت ربط الـ UDC |
| ABI guard | الـ CI يرفض أي بناء بتتغير فيه CRC للرموز المصدّرة عن baseline سليم (يحمي موديولات الفيندور) |
| إصلاح تسجيل المدير | مسح مدير KernelSU-Next وتثبيته تاني بيتسجّل من غير ريبوت (`manager_fix`، التفاصيل في [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md)) |
| موديول `shadownexus_tuning` | تظبيط تشغيل اختياري (read-ahead) |
| مثبّت الريكفري | بيعيد تغليف الـ boot **الحالي** بتاعك، ويعمل باك أب قبل الكتابة، ويتحقق بعدها |
| سكريبتات فحص وقياس | `tools/snk-check.sh` و`snk-net.sh` و`snk-battery.sh` ([docs/TESTING.md](docs/TESTING.md)) |

## الحالة: إيه اللي اتجرّب وإيه اللي لأ

| البند | الحالة |
|---|---|
| البوت ومدير KernelSU-Next ورموز الـ hooks ونشاطها الفعلي | اتجرّب على جهاز واحد |
| Zygisk Next + Vector بعد ريبوت عادي | اتجرّب على جهاز واحد |
| مسح المدير وتثبيته تاني من غير ريبوت | اتجرّب على جهاز واحد ببناء v1.0.2-test (خيار `manager_fix`) |
| توافق المدير مع الدرايفر (uapi) | الـ pin القديم `e5f5ec9` (uapi 6) **ماطابقش** المدير المنشور v3.4.2 (uapi 5): تابات Superuser وModules بتختفي. الـ pin الجديد `465490a` (uapi 5): الجهاز بوّت، والمدير v3.4.2 بيظهر Working والـ uapi متطابق (33314-5 / 33355-5)، والتابات موجودة، وحفظ بروفايل التطبيق اشتغل، و`snk-check.sh` 22 نجاح / 0 تحذير / 0 فشل. اتجرّب على جهاز واحد. التفاصيل: [docs/MANAGER-COMPAT.md](docs/MANAGER-COMPAT.md) |
| BBR الافتراضي، وCAKE وTTL وHL، وخيار VID/PID | اتجرّب على جهاز واحد (إعدادات وتشغيل) |
| مثبّت الريكفري (باك أب، إعادة تغليف، تحقق) | اتجرّب على جهاز واحد |
| فحص `snk-check.sh` | 23 نجاح / 0 تحذير / 0 فشل بسكريبت v1.0.1 على بناء الـ release v1.0.1 (العدد بيتغيّر لما بنضيف فحوصات) |
| بناء الـ CI | اشتغل بنجاح على GitHub Actions، والبناء الناتج بيبوّت على الجهاز |
| ABI baseline + guard | الـ baseline متصدّر من بناء اتجرّب، وتشغيلات CI بعدها عدّت بدون أي فرق |
| موديول التيونينج | اتجرّب على جهاز واحد: read-ahead من 128 لـ 512 على `sda`-`sdf` بدون أخطاء. خيارات swappiness / VFS / zram فاضية افتراضياً و**ماتجرّبتش** |
| البطارية وقت الخمول | اختبار واحد 80 دقيقة بشاشة مطفية: النزول أقل من دقة عدّاد البطارية (أقل من 1% تقريباً). **اختبار واحد وجهاز واحد: مش benchmark** |
| سرعة الشبكة والـ latency | **مفيش ادعاء.** أول قياس تأثر بخط غير مستقر وغير حاسم |
| Multi-Gen LRU (خيار `mglru`) | **للبحث فقط: بيفشل في الـ ABI guard** (9,259 من 13,940 CRC بتتغير). ماتفلّشوش |
| أجهزة / رومات / One UI تانية | **مش مدعومة ومش متجرّبة** |
| تحسينات أداء / بطارية | **مفيش ادعاء. ماتقاسش.** |

## المدعوم

- الجهاز: Samsung Galaxy A52s 5G، `SM-A528B` / `a52sxq`
- الكيرنال: Linux `5.4.302` (سورس qgki / sm7325)
- الروم المجرّب: Infinity-X (مبني على LineageOS، أندرويد 17)، البوتلودر مفتوح

التفاصيل: [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md).

## التثبيت (مختصر)

1. **خد نسخة احتياطية من الـ boot الحالي** (المثبّت بيعمل برضو بس احتفظ بنسختك).
2. نزّل `ShadowNexus-A528B-v1.0.2.zip` و`SHA256SUMS` من [Releases](https://github.com/midosaied/shadow-nexus-kernel-a52s/releases) وتأكد من الـ checksum.
3. ادخل ريكفري مخصص، فلّش الزيب، واعمل ريبوت.
4. شغّل فحص الصحة: `su -c "sh snk-check.sh"`.

الخطوات الكاملة والتحقق والاسترجاع: [docs/INSTALL.md](docs/INSTALL.md).

## ابنيه بنفسك

اعمل Fork للريبو وشغّل **Actions ← Build Shadow Nexus Kernel (a52sxq) ← Run workflow**. سورس الكيرنال و KernelSU-Next مثبّتين بالكوميت. التفاصيل: [docs/BUILDING.md](docs/BUILDING.md).

## التوثيق

- [إزاي بيشتغل](docs/HOW-IT-WORKS.md)
- [التثبيت والاسترجاع](docs/INSTALL.md)
- [البناء](docs/BUILDING.md)
- [الاختبار والقياس](docs/TESTING.md)
- [التوافق](docs/COMPATIBILITY.md)
- [الأسئلة الشائعة](docs/FAQ.md)
- [توافق المدير مع الدرايفر](docs/MANAGER-COMPAT.md)
- [حل المشاكل](docs/TROUBLESHOOTING.md)
- [ABI guard](docs/ABI-GUARD.md)
- [الدليل الكامل بالعربي](docs/GUIDE.ar.md)
- [موديول التيونينج](docs/TUNING-MODULE.md)
- [سجل التغييرات](CHANGELOG.md) · [المساهمة](CONTRIBUTING.md) · [الأمان](SECURITY.md) · [التراخيص](NOTICE.md)

## قيود معروفة

- **درايفر KernelSU-Next مثبّت على `465490a` (17 أكتوبر 2026، uapi 5)** عشان المدير المنشور يطابقه، وإصلاحات legacy الأحدث مش داخلة لحد ما ينزل مدير بـ uapi أحدث ([docs/MANAGER-COMPAT.md](docs/MANAGER-COMPAT.md)).
- **IFB مقفول عمداً**: بيغيّر `struct sk_buff` وبيكسر موديولات الفيندور الجاهزة (بوتلوب).
- **مفيش إخفاء روت ولا SUSFS ولا حيل attestation.** البوتلودر يفضل مفتوح؛ نتايج Play Integrity القوية والتطبيقات ذات الحماية الصارمة مش هتعدّي. المشروع مش بيساعد في تخطيها.
- بت Knox اتحرق بفتح البوتلودر ومينفعش يرجع.
- تفليش كيرنال ممكن يعمل بوتلوب أو يبوّظ الجهاز. المسؤولية عليك.

## الشكر والتراخيص

باختصار: لينكس و KernelSU-Next تحت GPL-2.0، وملفات الريبو نفسها تحت GPL-2.0، والمثبّت بيضم بينارى تابعة لجهات تانية. القائمة الكاملة ومصادر السورس: [NOTICE.md](NOTICE.md).

## إخلاء مسؤولية

بدون أي ضمان. المشروع غير تابع لسامسونج ولا LineageOS ولا فريق KernelSU-Next.

</div>
