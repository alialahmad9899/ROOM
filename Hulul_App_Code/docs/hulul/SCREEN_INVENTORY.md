# HULUL — جرد واجهات ومسارات التطبيق قبل إعادة التصميم

**تاريخ الجرد:** 2026-12-12  
**الفرع:** `HLUL`  
**الغرض:** خريطة تقنية للعمل، وليست مرجعاً بصرياً.

## 1. ملخص المستودع

- إجمالي ملفات Dart داخل `lib/`: **173**.
- ملفات UI المرشحة في هذا الجرد: **66**.
- هذه الأرقام تمثل ملفات واجهات وشاشات ومكونات مساعدة، وليست ادعاءً بوجود 66 شاشة منفصلة.
- تطبيق العميل والإدارة ينتجان من قاعدة Flutter واحدة، ويحدّد `appFlavor` و`isAdminApp` تجربة الدور والتنقل.

## 2. ملفات الواجهات حسب المجال

### تنظيم المعاملات
- `features/arrange/ui/arrange_labels.dart`
- `features/arrange/ui/arrange_screen.dart`

### الدخول والحساب
- `features/auth/login_screen.dart`
- `features/auth/wrong_app_screen.dart`
- `features/consents/consents_screen.dart`
- `features/onboarding/welcome_screen.dart`
- `features/profile/ui/profile_screen.dart`
- `features/settings/settings_screen.dart`

### الطلبات والملفات
- `features/requests/ui/case_file_screen.dart`
- `features/requests/ui/lawyer_case_actions.dart`
- `features/requests/ui/new_messages_strip.dart`
- `features/requests/ui/new_request_screen.dart`
- `features/requests/ui/offer_widgets.dart`
- `features/requests/ui/papers_widgets.dart`
- `features/requests/ui/request_detail_screen.dart`
- `features/requests/ui/request_widgets.dart`
- `features/requests/ui/requests_screen.dart`
- `features/requests/ui/vollmacht_card.dart`

### المحادثات والمكالمات
- `features/chat/ui/case_timeline.dart`
- `features/chat/ui/chat_locked.dart`
- `features/chat/ui/chat_screen.dart`
- `features/chat/ui/send_to_office.dart`
- `features/chat/ui/thread_composer.dart`
- `features/chat/ui/voice_note_field.dart`
- `features/chat/ui/voice_widgets.dart`
- `features/call/ui/call_screen.dart`
- `features/call/ui/call_test_screen.dart`

### المواعيد والاستشارات
- `features/consult/ui/booking_page.dart`
- `features/consult/ui/bookings_screen.dart`
- `features/consult/ui/consult_labels.dart`
- `features/consult/ui/consult_screen.dart`
- `features/consult/ui/pay_now.dart`

### الخدمات والمختصون والدليل
- `features/authority/ui/authority_screen.dart`
- `features/directory/ui/directory_screen.dart`
- `features/directory/ui/place_detail_screen.dart`
- `features/help/help_screen.dart`
- `features/interpret/ui/interpret_screen.dart`
- `features/interpret/ui/translators_screen.dart`
- `features/legal/legal_screen.dart`
- `features/letters/ui/letters_screen.dart`
- `features/providers/ui/partner_profile_screen.dart`
- `features/providers/ui/partner_terms_screen.dart`
- `features/providers/ui/provider_screen.dart`
- `features/vollmacht/vollmacht_screen.dart`

### الصفحة الرئيسية والمستندات
- `features/home/home_screen.dart`
- `features/documents/ui/attachments_widgets.dart`
- `features/documents/ui/scan_screen.dart`

### الاشتراكات
- `features/subscription/ui/cancel_screen.dart`
- `features/subscription/ui/plans_screen.dart`

### المحفظة والوثائق الشخصية
- `features/wallet/ui/backup_card.dart`
- `features/wallet/ui/member_screen.dart`
- `features/wallet/ui/my_card_screen.dart`
- `features/wallet/ui/profile_share_card.dart`
- `features/wallet/ui/quick_add.dart`
- `features/wallet/ui/renew_screen.dart`
- `features/wallet/ui/share_office.dart`
- `features/wallet/ui/wallet_doc_screen.dart`
- `features/wallet/ui/wallet_labels.dart`
- `features/wallet/ui/wallet_screen.dart`

### الإدارة والمكتب
- `features/office/ui/clients_screen.dart`
- `features/office/ui/office_message.dart`
- `features/office/ui/office_numbers.dart`
- `features/office/ui/office_profile.dart`
- `features/office/ui/office_reports_screens.dart`
- `features/office/ui/provider_applications.dart`
- `features/office/ui/staff_screen.dart`

## 3. المسارات الحالية التي يجب الحفاظ على توافقها

### مسارات مشتركة أو مرتبطة بالحساب
`/welcome`, `/login`, `/signup`, `/profile`, `/settings`, `/consents`, `/help`, `/plans`, `/cancel-subscription`, `/legal/:doc`, `/inbox`, `/news`.

### مسارات الخدمات والعميل
`/`, `/authority`, `/authority/:id`, `/new-request`, `/requests`, `/request/:id`, `/case/:agency`, `/bookings`, `/booking/:id`, `/consult`, `/arrange`, `/arranged/:id`, `/wallet`, `/directory`, `/place`, `/interpret`, `/translators`, `/provider`, `/partner`, `/t/:code`, `/vollmacht`, `/call/:id`, `/call-office`, `/call-out/:client`, `/talk`.

### مسارات الإدارة
`/` (يعرض لوحة اليوم داخل flavor الإدارة)، `/clients`, `/client/:id`, `/staff`, `/office-late`, `/office-money`, `/office-announce`, `/office-directory`.

**تنبيه:** `/office` يحوّل إلى `/`، و`/chat` و`/talk` لديهما تحويلات توافقية مرتبطة ببنية المحادثات الحالية. هذه التحويلات والروابط القديمة والإشعارات يجب ألا تنكسر في التصميم الجديد.

## 4. ملاحظات تنفيذية مهمة

- ملف `core/router/app_router.dart` هو نقطة فحص رئيسية لفهم shell والتنقل الحاليين.
- `features/office/ui/clients_screen.dart` يحتوي أكثر من شاشة/منطقة إدارية، وليس مجرد قائمة عملاء.
- مجلدات `requests` و`chat` و`consult` و`wallet` تحتوي شاشات ومكونات تفاعلية جزئية؛ إعادة تصميم الشاشة الأم وحدها لا تكفي.
- `app_theme.dart` و`app_router.dart` يحتويان افتراضات بصرية قديمة. يجب ألا تُستخدم مكوناتهما البصرية كأساس جديد، مع المحافظة على منطق التوجيه والـ guards والـ badges والـ providers.
- لا يُعاد تصميم المكون بمعزل عن الحالة التي يعرضها أو الإجراء الذي ينفذه.

## 5. حالة هذا الجرد

هذا جرد أولي مبني على شجرة الملفات وملف GoRouter. قبل تنفيذ كل مجال، يجب فتح الملفات ذات الصلة وتسجيل الـ providers والـ repositories والـ callbacks والـ keys والـ route destinations الفعلية. لا يُعد هذا الجرد بديلاً عن التدقيق التفصيلي لتدفقات البيانات.
