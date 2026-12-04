# DaggerConnect v5.0.0 (Offline Bundle)

نصب و راه‌اندازی سریع **DaggerConnect v5.0.0** روی سرورهای لینوکس (`x86_64` / `amd64`) با یک دستور `bash`.

## نصب سریع روی سرور (One-line Install)

با دسترسی `root` یکی از دستورات زیر را اجرا کنید:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/xemadx/DaggerConnect-5.0.0/main/setup.sh)
```

یا اگر با `sudo` اجرا می‌کنید:

```bash
curl -fsSL https://raw.githubusercontent.com/xemadx/DaggerConnect-5.0.0/main/setup.sh | sudo bash
```

اسکریپت `setup.sh` فایل‌های بسته را در مسیر `/opt/DaggerConnect-5.0.0` دانلود کرده، صحت‌سنجی `SHA256SUMS` را انجام می‌دهد، دستور `dagger` را در `/usr/local/bin/dagger` می‌سازد و منوی نصب `install.sh` را اجرا می‌کند.

برای باز کردن دوباره منوی مدیریت در آینده کافی است بزنید:

```bash
dagger
```

## ساختار مخزن

- `setup.sh`: اسکریپت دانلود، بررسی چک‌سام و اجرای نصب روی سرور
- `DaggerConnect-5.0.0/`: فایل‌های اصلی بسته
  - `install.sh`
  - `tester.py`
  - `DaggerConnect`
  - `quantom-paqet-x` (آخرین نسخه کامپایل استاتیک از `hanselime/paqet`)
  - `runtime.tar.gz`
  - `runtime-manifest.json`
  - `SHA256SUMS`
