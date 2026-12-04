# 🌷 Sogol Date — نسخه ۱.۳

سایت دعوت قرار فارسی، راست‌چین و موبایل‌محور با طراحی شیشه‌ای/سه‌بعدی، گل رز SVG، فونت فارسی خوانا، دکمه «نه» شوخی‌آمیز، هشت انتخاب غذا و ارسال امن پاسخ به تلگرام.

## نصب آسان روی VPS

روی Ubuntu یا Debian با دسترسی root این دستور را اجرا کن:

```bash
curl -fsSL https://raw.githubusercontent.com/SherlookHolmz/Site-love/main/install.sh -o /tmp/sogol-install.sh && sudo bash /tmp/sogol-install.sh
```

نصب‌کننده توکن ربات و Chat ID را می‌پرسد. توکن هنگام تایپ مخفی است و فقط در `/opt/sogol-date/.env` ذخیره می‌شود؛ آن را در GitHub یا HTML قرار نده.

- دامنه داری؟ دامنه را وارد کن و قبلش DNS را به IP سرور وصل کن. ایمیل را هم وارد کن تا Certbot برای HTTPS تلاش کند.
- دامنه نداری؟ دامنه را خالی بگذار؛ سایت از طریق `http://SERVER_IP:3000` در دسترس خواهد بود.

بعد از نصب:

```bash
sudo systemctl status sogol-date
sudo journalctl -u sogol-date -f
curl http://127.0.0.1:3000/api/health
```

## ربات تلگرام

1. به `@BotFather` پیام بده و `/newbot` را اجرا کن.
2. توکن را بگیر و به ربات خودت `/start` بفرست.
3. Chat ID را از `https://api.telegram.org/botYOUR_TOKEN/getUpdates` بردار.
4. این دو مقدار را هنگام اجرای نصب‌کننده وارد کن.

## توسعه و تست

نیازمند Node.js 18 یا بالاتر است و وابستگی npm خارجی ندارد.

```bash
npm test
npm start
```

تست‌های خودکار بدون توکن واقعی اجرا می‌شوند؛ بعد از نصب، یک بار مسیر انتخاب غذا را با ربات خودت امتحان کن.

سورس کامل برنامه، HTML، بک‌اند Node.js، تست‌ها، نمونه تنظیمات و راهنمای فارسی در قطعه‌های `sogol-date-site.part-*` ذخیره شده و نصب‌کننده آن‌ها را به ترتیب به بسته ZIP تبدیل و روی سرور استخراج می‌کند.
