# موقع بيت الشواء

موقع ثابت بلا خادم: ارفع محتويات هذا المجلد كما هي (ما عدا `tools` و`README.md`).

الموقع مضبوط على الدومين `https://brisket.ly/`. إذا تغيّر، عدّله في أعلى `index.html`.

## تعديل ساعات العمل
الساعات في ثلاثة مواضع داخل `index.html`، ويجب أن تتطابق:
- `openingHours`: حالة "مفتوح الآن".
- `hours` داخل `venuesData`: النص الظاهر للزائر.
- `openingHoursSpecification` أعلى الملف: ما يقرأه جوجل.

ساعات قصاب الرفاعي تقريبية (`approximateHours`)، لذلك تظهر بصيغة "غالباً" ولا تُرسل إلى جوجل.

## عند إضافة أصناف Tailwind جديدة
`site.css` مولّد، فأعد توليده من داخل هذا المجلد:

```bash
npx tailwindcss@3.4.17 -c tools/tailwind.config.js -i tools/tailwind.css -o assets/site.css --minify
```

`assets/vendor/icons.js` يحوي الأيقونات المستخدمة فقط من Lucide 0.460.0.
