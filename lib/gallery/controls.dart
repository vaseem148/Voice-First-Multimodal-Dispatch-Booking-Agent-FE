import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/gallery/parts.dart';

class ButtonSection extends StatefulWidget {
  const new({super.key});

  @override
  State<ButtonSection> createState() => _ButtonSectionState();
}

class _ButtonSectionState extends State<ButtonSection> {
  bool _busy = false;

  Future<void> _work() async {
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    const gap = Space.x3;
    return Section(
      title: context.tr('Buttons', 'الأزرار'),
      children: [
        Wrap(
          spacing: gap,
          runSpacing: gap,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            NButton.sun(context.tr('Yes, book it', 'نعم، احجز'), busy: _busy, onPressed: _work),
            NButton(context.tr('See the booking', 'عرض الحجز'), onPressed: () {}),
            NButton.mist(context.tr('Another time', 'وقت آخر'), onPressed: () {}),
            NButton.line(context.tr('Cancel the visit', 'إلغاء الزيارة'), danger: true, onPressed: () {}),
            NButton.bare(context.tr('Show more', 'عرض المزيد'), onPressed: () {}),
          ],
        ),
        const SizedBox(height: gap),
        Wrap(
          spacing: gap,
          runSpacing: gap,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            NButton.sun(context.tr('Working', 'جارٍ العمل'), busy: true, onPressed: () {}),
            NButton(context.tr('Working', 'جارٍ العمل'), busy: true, onPressed: () {}),
            NButton.sun(context.tr('Not yet', 'ليس بعد'), onPressed: null),
            NButton(context.tr('Not yet', 'ليس بعد'), onPressed: null),
            NButton.mist(context.tr('Not yet', 'ليس بعد'), onPressed: null),
          ],
        ),
        const SizedBox(height: gap),
        Wrap(
          spacing: gap,
          runSpacing: gap,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            NButton(
              context.tr('Find a unit', 'ابحث عن وحدة'),
              icon: NIcons.van,
              size: ButtonSize.small,
              onPressed: () {},
            ),
            NButton.mist(
              context.tr('Call Hana', 'اتصل بهناء'),
              icon: NIcons.phone,
              size: ButtonSize.small,
              onPressed: () {},
            ),
            NButton.mist(context.tr('Calendar', 'التقويم'), icon: NIcons.calendar, onPressed: () {}),
            NButton.bare(context.tr('Administrator', 'مدير'), trailing: NIcons.forward, onPressed: () {}),
            NButton.sun(
              context.tr('I am leaving', 'أنا منطلق'),
              icon: NIcons.van,
              size: ButtonSize.large,
              onPressed: () {},
            ),
            NRound(
              NIcons.camera,
              label: context.tr('Photo', 'صورة'),
              look: RoundLook.sheet,
              small: false,
              onPressed: () {},
            ),
            NRound(NIcons.pin, label: context.tr('Place', 'الموقع'), look: RoundLook.sheet, onPressed: () {}),
            NRound(NIcons.calendar, label: context.tr('Bookings', 'حجوزاتي'), dot: true, onPressed: () {}),
            NRound(NIcons.send, label: context.tr('Send', 'إرسال'), look: RoundLook.ink, onPressed: () {}),
            NRound(NIcons.close, label: context.tr('Close', 'إغلاق'), look: RoundLook.sunken, onPressed: () {}),
          ],
        ),
      ],
    );
  }
}

class FieldSection extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => Section(
    title: context.tr('Fields', 'الحقول'),
    children: [
      Beside(
        children: [
          NField(
            label: context.tr('Name', 'الاسم'),
            example: context.tr('Layla Mansour', 'ليلى منصور'),
            help: context.tr('As the technician should read it', 'كما سيقرؤه الفني'),
          ),
          NField(
            label: context.tr('E-mail', 'البريد الإلكتروني'),
            leftToRight: true,
            controller: TextEditingController(text: 'layla@example'),
            error: context.tr('Write it like name@example.com', 'اكتبه مثل name@example.com'),
          ),
          NField(label: context.tr('Phone', 'الهاتف'), prefix: '+971', leftToRight: true, example: '50 000 0163'),
          NField(
            label: context.tr('Password', 'كلمة المرور'),
            secret: true,
            controller: TextEditingController(text: 'a quiet morning'),
            help: context.tr('At least 10 characters', '١٠ أحرف على الأقل'),
          ),
          NField(
            label: context.tr('How to find you', 'كيف نجدك'),
            example: context.tr('Gate code, floor, where to park', 'رمز البوابة، الطابق، مكان الوقوف'),
            maxLines: 4,
          ),
          NField(
            label: context.tr('Switched off', 'غير متاح'),
            enabled: false,
            controller: TextEditingController(text: context.tr('Demo account', 'حساب تجريبي')),
          ),
        ],
      ),
    ],
  );
}

class ChipSection extends StatefulWidget {
  const new({super.key});

  @override
  State<ChipSection> createState() => _ChipSectionState();
}

class _ChipSectionState extends State<ChipSection> {
  int _tab = 0;
  int _reason = 1;

  @override
  Widget build(BuildContext context) => Section(
    title: context.tr('Chips, badges, tabs', 'الرقائق والشارات والتبويبات'),
    children: [
      NChips(
        children: [
          NChip(context.tr('My AC is not cooling', 'المكيف لا يبرّد'), icon: NIcons.ac, onPressed: () {}),
          NChip(context.tr('Water is leaking', 'عندي تسريب ماء'), icon: NIcons.plumbing, onPressed: () {}),
          NChip(context.tr('I need a tow truck', 'أحتاج سطحة'), icon: NIcons.tow, onPressed: () {}),
          NChip(context.tr('JVC', 'قرية جميرا الدائرية'), icon: NIcons.pin),
          NChip(context.tr('When?', 'متى؟'), icon: NIcons.clock, empty: true),
        ],
      ),
      const SizedBox(height: Space.x4),
      Wrap(
        spacing: Space.x2,
        runSpacing: Space.x2,
        children: [
          for (final (i, reason) in [
            context.tr('I do not need it any more', 'لم أعد أحتاجها'),
            context.tr('I found somebody else', 'وجدت شخصاً آخر'),
            context.tr('Something else', 'سبب آخر'),
          ].indexed)
            NChip(reason, flat: true, selected: _reason == i, onPressed: () => setState(() => _reason = i)),
        ],
      ),
      const SizedBox(height: Space.x5),
      Wrap(
        spacing: Space.x2,
        runSpacing: Space.x2,
        children: [
          NBadge(context.tr('Quote open', 'عرض مفتوح')),
          NBadge.good(context.tr('Booked', 'تم الحجز')),
          NBadge.warn(context.tr('At risk', 'في خطر')),
          NBadge.bad(context.tr('Late', 'متأخر')),
          NBadge(context.tr('WhatsApp', 'واتساب'), icon: NIcons.chat),
        ],
      ),
      const SizedBox(height: Space.x5),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: NTabs(
          value: _tab,
          onChanged: (tab) => setState(() => _tab = tab),
          tabs: [
            NTab(0, context.tr('All', 'الكل'), count: context.tr('23', '٢٣')),
            NTab(1, context.tr('At risk', 'في خطر'), count: context.tr('2', '٢')),
            NTab(2, context.tr('Without unit', 'بلا وحدة'), count: context.tr('1', '١')),
          ],
        ),
      ),
    ],
  );
}

class CardSection extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => Section(
    title: context.tr('Cards and rows', 'البطاقات والصفوف'),
    children: [
      Beside(
        minWidth: 340,
        children: [
          NCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(context.tr('Earlier', 'سابقاً'), style: context.type.heading),
                NRow(
                  leading: const NPic(NIcons.plumbing, size: 46),
                  title: context.tr('Kitchen tap replaced', 'تبديل حنفية المطبخ'),
                  subtitle: context.tr('2 December, Joseph Daniel', '٢ ديسمبر، جوزيف دانيال'),
                  trailing: NButton.mist(
                    context.tr('Book again', 'احجز مجدداً'),
                    size: ButtonSize.small,
                    onPressed: () {},
                  ),
                ),
                const NLine(),
                NRow(
                  leading: const NPic(NIcons.lockout, size: 46),
                  title: context.tr('Locked out of the car', 'المفتاح داخل السيارة'),
                  subtitle: context.tr('14 November, Bilal Hassan', '١٤ نوفمبر، بلال حسن'),
                  trailing: const NIcon(NIcons.forward, size: 18),
                  onPressed: () {},
                ),
              ],
            ),
          ),
          NCard(
            onPressed: () {},
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(context.tr('The whole card leads on', 'البطاقة كلها رابط'), style: context.type.heading),
                const SizedBox(height: Space.x3),
                NCard.sunken(
                  child: Row(
                    children: [
                      NAvatar(context.tr('BH', 'بح'), size: 46),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(context.tr('Bilal Hassan', 'بلال حسن'), style: context.type.strong),
                            Text(
                              context.tr('White Toyota HiAce', 'تويوتا هايس بيضاء'),
                              style: context.type.small.copyWith(color: context.colors.inkSoft),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: Space.x2),
                      const NPlate('N 04821'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          NCard(
            padding: const EdgeInsets.symmetric(horizontal: Space.x1, vertical: Space.x1),
            child: Wrap(
              children: [
                NStat(figure: context.tr('23', '٢٣'), label: context.tr('open jobs', 'مهام مفتوحة'), onPressed: () {}),
                NStat(
                  figure: context.tr('2', '٢'),
                  label: context.tr('at risk', 'في خطر'),
                  icon: NIcons.timer,
                  color: context.colors.warn,
                ),
                NStat(
                  figure: context.tr('1', '١'),
                  label: context.tr('late', 'متأخرة'),
                  icon: NIcons.warning,
                  color: context.colors.bad,
                ),
                NStat(
                  figure: context.tr('14', '١٤'),
                  unit: context.tr('of 31', 'من ٣١'),
                  label: context.tr('units free', 'وحدات متاحة'),
                ),
              ],
            ),
          ),
        ],
      ),
    ],
  );
}

typedef _Job = ({String code, String service, String place, String time, int price, BadgeLook look, String state});

class TableSection extends StatefulWidget {
  const new({super.key});

  @override
  State<TableSection> createState() => _TableSectionState();
}

class _TableSectionState extends State<TableSection> {
  bool _ascending = true;

  @override
  Widget build(BuildContext context) {
    final rows = <_Job>[
      (
        code: 'ND-482137',
        service: context.tr('Battery jump-start', 'تشغيل بطارية السيارة'),
        place: context.tr('Mall of the Emirates', 'مول الإمارات'),
        time: context.tr('18:11', '١٨:١١'),
        price: 153,
        look: BadgeLook.plain,
        state: context.tr('On the way', 'في الطريق'),
      ),
      (
        code: 'ND-730452',
        service: context.tr('AC not cooling', 'المكيف لا يبرّد'),
        place: context.tr('JVC', 'قرية جميرا الدائرية'),
        time: context.tr('20:00', '٢٠:٠٠'),
        price: 228,
        look: BadgeLook.good,
        state: context.tr('Accepted', 'مقبول'),
      ),
      (
        code: 'ND-655018',
        service: context.tr('Leaking pipe or tap', 'تسريب ماسورة أو صنبور'),
        place: context.tr('Dubai Marina', 'دبي مارينا'),
        time: context.tr('17:40', '١٧:٤٠'),
        price: 218,
        look: BadgeLook.bad,
        state: context.tr('Late', 'متأخر'),
      ),
    ]..sort((a, b) => _ascending ? a.price.compareTo(b.price) : b.price.compareTo(a.price));
    String price(int amount) => context.tr('AED $amount', '${_arabic('$amount')} درهم');
    return Section(
      title: context.tr('Table', 'الجدول'),
      children: [
        if (context.isWide)
          NCard(
            padding: const EdgeInsets.all(Space.x2),
            child: NTable<_Job>(
              label: context.tr('Jobs', 'المهام'),
              rows: rows,
              onOpen: (_) {},
              isOpen: (row) => row.code == 'ND-730452',
              columns: [
                NColumn(
                  context.tr('Number', 'الرقم'),
                  width: 104,
                  cell: (context, row) => Ltr(row.code, style: context.type.strong.copyWith(fontSize: 14)),
                ),
                NColumn(context.tr('Service', 'الخدمة'), flex: 3, cell: (context, row) => Text(row.service)),
                NColumn(context.tr('Place', 'المكان'), flex: 2, cell: (context, row) => Text(row.place)),
                NColumn(
                  context.tr('State', 'الحالة'),
                  flex: 2,
                  cell: (context, row) => switch (row.look) {
                    BadgeLook.good => NBadge.good(row.state),
                    BadgeLook.warn => NBadge.warn(row.state),
                    BadgeLook.bad => NBadge.bad(row.state),
                    BadgeLook.plain => NBadge(row.state),
                  },
                ),
                NColumn(context.tr('Due', 'الموعد'), width: 64, figures: true, cell: (context, row) => Text(row.time)),
                NColumn(
                  context.tr('Price', 'السعر'),
                  width: 92,
                  figures: true,
                  ascending: _ascending,
                  onSort: () => setState(() => _ascending = !_ascending),
                  cell: (context, row) => Text(price(row.price)),
                ),
              ],
            ),
          )
        else
          NCard(
            padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x1),
            child: Column(
              children: [
                for (final (i, row) in rows.indexed) ...[
                  if (i > 0) const NLine(),
                  NRow(
                    title: row.service,
                    subtitle: '${row.place}${context.tr(', ', '، ')}${row.time}',
                    trailing: Text(price(row.price), style: context.type.strong),
                    onPressed: () {},
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  static String _arabic(String digits) =>
      String.fromCharCodes(digits.codeUnits.map((unit) => unit >= 0x30 && unit <= 0x39 ? unit + 0x630 : unit));
}

class OverlaySection extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => Section(
    title: context.tr('Dialog, sheet, menu, toast', 'الحوار واللوحة والقائمة والإشعار'),
    children: [
      Wrap(
        spacing: Space.x3,
        runSpacing: Space.x3,
        children: [
          NButton.mist(
            context.tr('Ask before something costs money', 'اسأل قبل ما يكلّف مالاً'),
            onPressed: () => showGalleryDialog(context),
          ),
          NButton.mist(
            context.tr('Sheet for a task', 'لوحة لمهمة'),
            onPressed: () => showNSheet<void>(
              context,
              title: context.tr('What did you do?', 'ماذا أنجزت؟'),
              builder: (context) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NField(
                    label: context.tr('Note', 'ملاحظة'),
                    example: context.tr('Filter cleaned, gas refilled', 'تنظيف الفلتر وتعبئة الغاز'),
                    maxLines: 4,
                  ),
                  const SizedBox(height: Space.x5),
                  NButton(context.tr('Done', 'تم'), expand: true, onPressed: () => Navigator.of(context).pop()),
                ],
              ),
            ),
          ),
          NMenu(
            title: context.tr('This job', 'هذه المهمة'),
            items: [
              NMenuItem(context.tr('Navigate', 'التوجيه'), icon: NIcons.navigate, onPressed: () {}),
              NMenuItem(context.tr('Call Hana', 'اتصل بهناء'), icon: NIcons.phone, onPressed: () {}),
              NMenuItem(
                context.tr('I cannot go on', 'لا أستطيع المتابعة'),
                icon: NIcons.warning,
                danger: true,
                line: true,
                onPressed: () {},
              ),
            ],
            builder: (context, open) => NButton.mist(context.tr('Menu', 'القائمة'), icon: NIcons.menu, onPressed: open),
          ),
          NButton.mist(
            context.tr('Say what has happened', 'أخبر بما حدث'),
            onPressed: () =>
                showNToast(context, context.tr('The visit is cancelled', 'أُلغيت الزيارة'), icon: NIcons.check),
          ),
          NButton.mist(
            context.tr('Toast with a button', 'إشعار مع زر'),
            onPressed: () => showNToast(
              context,
              context.tr('New job in Al Barsha', 'مهمة جديدة في البرشاء'),
              icon: NIcons.bell,
              action: context.tr('Open', 'افتح'),
              onAction: () {},
            ),
          ),
        ],
      ),
    ],
  );
}

/// The question before a visit is cancelled, as an example.
Future<bool?> showGalleryDialog(BuildContext context) => showNDialog<bool>(
  context,
  title: context.tr('Cancel this visit?', 'إلغاء هذه الزيارة؟'),
  text: context.tr('Bilal has already left. Cancelling costs AED 50.', 'بلال انطلق بالفعل. الإلغاء يكلّف ٥٠ درهماً.'),
  answers: [
    NAnswer(context.tr('Cancel the visit', 'إلغاء الزيارة'), true, look: ButtonLook.ink, danger: true),
    NAnswer(context.tr('Keep it', 'أبقِ الموعد'), false),
  ],
);

class StateSection extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => Section(
    title: context.tr('Empty, loading, wrong', 'فارغ، تحميل، خطأ'),
    children: [
      Beside(
        children: [
          NCard(
            padding: EdgeInsets.zero,
            child: NEmpty(
              icon: NIcons.calendar,
              title: context.tr('Your visits will be here', 'ستظهر زياراتك هنا'),
              action: NButton(context.tr('Talk to Nida', 'تحدّث مع نداء'), onPressed: () {}),
            ),
          ),
          NCard(
            padding: EdgeInsets.zero,
            child: NEmpty(
              title: context.tr('Nida does not answer', 'نداء لا تجيب'),
              text: context.tr('Check your connection.', 'تحقق من اتصالك.'),
              action: NButton(context.tr('Try again', 'حاول مجدداً'), onPressed: () {}),
              detail: '01975b20-0000-7000-8000-00000000f1a2',
            ),
          ),
          NTicket(
            stub: NBones(
              label: context.tr('Loading', 'جارٍ التحميل'),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      NBone(width: 52, height: 52, radius: Radii.pic),
                      SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [NBone(width: 150, height: 18), SizedBox(height: 8), NBone(width: 110)],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 18),
                  NBone(width: 210, height: 16),
                ],
              ),
            ),
            pay: NBones(label: context.tr('Loading', 'جارٍ التحميل'), child: const NTicketBones()),
          ),
        ],
      ),
    ],
  );
}
