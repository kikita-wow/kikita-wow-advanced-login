# Kikita WoW Advanced Login

## Обязательно прочитать

Перед анализом и изменениями получить и полностью прочитать актуальный [основной контракт](https://github.com/kikita-wow/.github/blob/main/AGENTS.md) и соблюдать его. Локальная копия — `../.github/AGENTS.md`. Если актуальный контракт недоступен, явно сообщить об этом и не продолжать зависимую разработку на предположениях.

Темы: [вход и платформы](../.github/docs/platforms-and-login.md), [настройки и экспорт](../.github/docs/registration-and-export.md), [интерфейс и языки](../.github/docs/ui.md), [выпуск](../.github/docs/release.md).

## Что это

Игровой аддон настроек входа, ID `advanced-login`, команда `/kial`. Сам вход выполняет настольный хост из репозитория `kikita-wow-addon-manager`.

## Где что лежит

- `addon/KikitaWoWAdvancedLogin` — аддон. `tools/build.py` — ZIP, `tests/` — тесты.
- `archive/prelogin-prototype` — прежний прототип.

## Особенности

- Использовать KikitaWoWUI и общий нативный fallback.
- Аддон владеет только настройками разрешений. Пароли, профили и системные пути в SavedVariables и экспорт не записываются.
- Изменения разрешений передаются хосту после явной перезагрузки UI. Автовход требует запоминания. Импорт не выдаёт новые разрешения.
- Прототип в `archive/prelogin-prototype` использовал обратимое кодирование CVar. Его нельзя включать в поставку или переносить его пароль в новое хранилище.
- Не изменять клиент и его защитные проверки.

## Проверка

Нужен Lupa с Lua 5.1.

```
python tools/build.py
python tests/run.py
```

С отдельным UI: `python tests/run.py --ui ../kikita-wow-ui/KikitaWoWUI`. Обновить общие файлы: `python tools/build.py --sync`. ZIP тестировать в порядке TOC без заранее созданного KikitaUI.
