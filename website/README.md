# موقع بيت الشواء

موقع ثابت بلا خادم: ارفع محتويات هذا المجلد كما هي (ما عدا `tools` و`README.md`).

## قبل النشر
استبدل `https://SITE-DOMAIN` في `index.html` بعنوان الموقع، وإلا فلن تظهر صورة المشاركة في واتساب وفيسبوك.

## تعديل ساعات العمل
الساعات في ثلاثة مواضع داخل `index.html`، ويجب أن تتطابق:
- `openingHours`: حالة "مفتوح الآن".
- `hours` داخل `venuesData`: النص الظاهر للزائر.
- `openingHoursSpecification` أعلى الملف: ما يقرأه جوجل.

قصاب الرفاعي بلا حالة لأن ساعاته غير محددة. أضف له سطراً في `openingHours` بالمفتاح `refai`.

## عند إضافة أصناف Tailwind جديدة
`site.css` مولّد، فأعد توليده من داخل هذا المجلد:

```bash
npx tailwindcss@3.4.17 -c tools/tailwind.config.js -i tools/tailwind.css -o assets/site.css --minify
```

`assets/vendor/icons.js` يحوي الأيقونات المستخدمة فقط من Lucide 0.460.0.
