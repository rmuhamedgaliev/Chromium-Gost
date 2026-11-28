<h3 align="center">
  <img src="extra/chromium-gost-header.png"/>
</h3>

#

[![version](https://img.shields.io/github/release/deemru/Chromium-Gost.svg)](https://github.com/deemru/Chromium-Gost/releases/latest)
[![windows](https://img.shields.io/badge/windows-supported-brightgreen.svg)](https://github.com/deemru/Chromium-Gost/releases/latest)
[![linux](https://img.shields.io/badge/linux-supported-brightgreen.svg)](https://github.com/deemru/Chromium-Gost/releases/latest)
[![macos](https://img.shields.io/badge/macos-supported-brightgreen.svg)](https://github.com/deemru/Chromium-Gost/releases/latest)
[![downloads](https://img.shields.io/github/downloads/deemru/Chromium-Gost/total)](https://github.com/deemru/Chromium-Gost/releases/latest)

[Chromium-Gost](https://github.com/deemru/Chromium-Gost) — веб-браузер с открытым исходным кодом на основе [Chromium](https://ru.wikipedia.org/wiki/Chromium) с поддержкой криптографических алгоритмов ГОСТ при установке [защищённых соединений](https://ru.wikipedia.org/wiki/TLS) через интерфейс [msspi](https://github.com/deemru/msspi)

# [Скачать](https://github.com/deemru/Chromium-Gost/releases/latest)
[Chromium-Gost](https://github.com/deemru/Chromium-Gost) доступен для операционных систем Windows, Linux и MacOS. Вы можете скачать соответствующий дистрибутив в [Chromium-Gost/releases/latest](https://github.com/deemru/Chromium-Gost/releases/latest)

## Изменения в этом форке

Этот форк отличается от [upstream](https://github.com/deemru/Chromium-Gost) только удалением ненужной обвязки:

- движки Яндекса (`yandex_com`, `yandex_by`, `yandex_kz`, `yandex_ru`, `yandex_tr`) полностью удалены из `prepopulated_engines.json` и из региональных списков, вместе с рефералкой `2766495`, параметром `from=cr_gost`, suggest‑URL и CDN‑ассетами;
- поисковик по умолчанию определяется пользователем/регионом без принудительного Яндекса;
- отключена тихая установка встроенных CRX-расширений: CryptoPro plugin v2/v3, «Расширение для плагина Госуслуг» и «Госплагин» (соответствующие патч и копирование бандлов закомментированы в `chromium-gost-prepare.sh`);
- сохранены ГОСТ TLS через `msspi`, egress-замок `services-gate.patch`, брендинг и локальные словари;
- корневые сертификаты Russian Trusted CA остаются **внутри доверенного стора браузера** (файлы `extra/bundled_ca/*.der` компилируются в ресурс Chromium и не устанавливаются в системный store). Клиентские ключи/сертификаты ГОСТ при этом хранятся в системном криптопровайдере (CryptoPro CSP) — браузер их не изолирует; для изоляции используйте отдельного пользователя или контейнер.

Простое обновление с upstream невозможно без конфликтов в `patch/branding.patch`, `patch/search_engines_data.patch` и скриптах prepare — изменения нужно переносить вручную.

## Готовая сборка для CachyOS / Arch (x86_64)

Собран `Chromium-Gost 156.0.8078.114`. Артефакт: `chromium-gost-stable-156.0.8078.114-1.x86_64.rpm`,
SHA256 `4c0e09128de16c6156b91000220980e5e37dc6c26fb9f598bc996a1fb7a0815c`.

Пакет `.deb` не собирается на Arch‑системе без установленных `dpkg-dev`/`devscripts`/`fakeroot`; на CachyOS он не нужен. RPM распаковывается в домашний каталог без root:

```bash
mkdir -p ~/.local/lib ~/.local/bin /tmp/chromium-gost-rpm
rpm2cpio chromium-gost-stable-156.0.8078.114-1.x86_64.rpm | (cd /tmp/chromium-gost-rpm && cpio -idm)
mv /tmp/chromium-gost-rpm/opt/chromium-gost ~/.local/lib/chromium-gost
ln -s ~/.local/lib/chromium-gost/chromium-gost ~/.local/bin/chromium-gost
~/.local/bin/chromium-gost https://www.gosuslugi.ru
```

Проверено headless: `chromium-gost --headless=new --dump-dom https://www.gosuslugi.ru` возвращает DOM портала без TLS‑ошибок. В итоговых `.pak`‑ресурсах строк `yandex` — **0**, записей `Russian Trusted` — **6**.

Для повторной сборки на Arch/CachyOS в `extra/build-shims/` лежат локальные заглушки `dpkg`, `dpkg-query`, `debchange`, `rpm`, `rpmbuild`: они нужны, потому что в системе нет dpkg и системной БД RPM. Добавлять их в PATH следует только на время сборки:

```bash
export PATH=$PWD/extra/build-shims:$PATH
```

## Госуслуги и песочница (CachyOS / Arch)

`gosuslugi.ru` использует обычный TLS 1.3 с сертификатом GlobalSign, поэтому открывается этим браузером **без CryptoPro CSP**. Корневые сертификаты Russian Trusted CA, нужные другим госсайтам, уже вшиты в доверенный стор браузера.

Для сайтов именно на ГОСТ‑TLS и для входа по ЭЦП нужен CryptoPro CSP 5.0: `msspi` грузит `/opt/cprocsp/lib/amd64/libssp.so`. В AUR есть пакет `cryptopro-csp-k1`, но архив `linux-amd64.tgz` выдаётся только после входа на cryptopro.ru — анонимно его не скачать; нужен и лицензионный ключ (есть trial). Без этого ГОСТ‑сайты не откроются ни в какой сборке.

Запуск в песочнице (без root, через `bwrap`):

```bash
chmod +x extra/chromium-gost-sandbox.sh
extra/chromium-gost-sandbox.sh https://www.gosuslugi.ru
```

Скрипт прячет реальный `/home` за пустым tmpfs, даёт отдельные `/tmp`, `/dev` и PID‑namespace, отдельный профиль в `/tmp/chromium-gost-profile`, оставляя доступными только Wayland и сеть. `CRGOST_EGRESS=log` пишет в stderr всё нестраничное. Внутри bwrap браузер запускается с `--no-sandbox`: вложенный Chromium‑sandbox в user namespace не поднимается, зато изоляцию даёт сам bwrap.

Проверено: `extra/chromium-gost-sandbox.sh --headless=new --dump-dom https://www.gosuslugi.ru` возвращает DOM портала.

Для меню KDE в `extra/` есть `chromium-gost.desktop` и `chromium-gost-sandbox.desktop`. Достаточно положить их в `~/.local/share/applications`, а иконку `product_logo_256.png` — в `~/.local/share/icons/hicolor/256x256/apps/chromium-gost.png`, затем выполнить `update-desktop-database ~/.local/share/applications && kbuildsycoca6 --noincremental`. Скрипт песочницы можно положить в `~/.local/bin/chromium-gost-sandbox`, чтобы пункт меню работал через PATH.

Ограничение: **сеть не изолируется** — сайт технически может опросить `127.0.0.1` и LAN. Bwrap не умеет фильтровать IP без root. Для полной изоляции сети нужен `sudo pacman -S firejail` и запуск через `firejail --net --private --private-dev --nosound --no3d ...` (свой netns и loopback). Без root этот пункт обойти нельзя.

CSP в эту песочницу не пробросить: `BindReadOnlyPaths=` в `systemd --user` требует `CAP_SYS_ADMIN`, а у bwrap нет доступа к `/opt/cprocsp` при спрятанном `/home`. Для ГОСТ‑TLS/ЭЦП запускай браузер без песочницы. Для обычных Госуслуг CSP не нужен.

# Принцип работы

- Оригинальная реализация `Chromium` при установке защищённых соединений использует библиотеку [BoringSSL](https://boringssl.googlesource.com/boringssl), которая не поддерживает криптографические алгоритмы  ГОСТ. Для обеспечения работы ГОСТ-алгоритмов используется интерфейс `msspi`, который может поддерживать соответствующие алгоритмы, используя установленный в систему криптопровайдер.

- При запуске браузера определяется наличие технической возможности работы криптографических алгоритмов ГОСТ через интерфейс `msspi`. В случае успеха, при установке очередного защищённого соединения помимо оригинальных идентификаторов алгоритмов в пакете будут отправлены идентификаторы алгоритмов ГОСТ.

- Если сайт поддерживает работу по ГОСТ, он может отреагировать на наличие этих идентификаторов предложением работы на ГОСТ-алгоритмах. Тогда защищённое соединение в рамках `BoringSSL` установлено не будет, так как `BoringSSL` не поддерживает ГОСТ, но поступит сигнал о соответствующей ошибке.

- В случае возникновения подобного сигнала для данного сайта происходит переключение в режим работы интерфейса `msspi`. Если защищённое соединение успешно устанавливается через интерфейс `msspi`, сайт отмечается поддерживающим алгоритмы ГОСТ и все последующие с ним соединения будут использовать интерфейс `msspi`.

- Данный алгоритм максимально прозрачен для пользователя и минимально влияет на опыт взаимодействия с сайтом.

# Обсуждение

Добро пожаловать на форум: https://www.cryptopro.ru/forum2/default.aspx?g=posts&t=9991

# Сборка

[![appveyor](https://img.shields.io/appveyor/ci/deemru/Chromium-Gost.svg?label=appveyor)](https://ci.appveyor.com/project/deemru/Chromium-Gost)

- Освоить сборку оригинального проекта [Chromium](https://chromium.googlesource.com/chromium/src/+/master/docs/README.md) — [Get the code: check out, build, and run Chromium]( https://chromium.googlesource.com/chromium/src/+/master/docs/get_the_code.md)
- Извлечь [Chromium-Gost](https://github.com/deemru/Chromium-Gost)
- Использовать скрипты из `build_linux`, `build_mac` или `build_windows`
- Скорректировать пути — `chromium-gost-env`
- Подготовить сборку — `chromium-gost-prepare`
- Собрать дистрибутив `chromium-gost` — `chromium-gost-build-release`
