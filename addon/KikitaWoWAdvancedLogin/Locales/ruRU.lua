local _, ns = ...
ns.L=ns.L or KikitaLocale.New()
ns.L.Add("ruRU",{
    ["addon.description"]="Настройки запоминания пароля и автоматического входа",
    ["data.invalid"]="Некорректные настройки Advanced Login.",
    ["data.unknownField"]="Неизвестное поле настроек Advanced Login.",
    ["data.corrupt"]="Неизвестная или повреждённая версия настроек. Исходные данные сохранены.",
    ["data.badValues"]="Некорректные настройки.",
    ["data.revision"]="Исчерпана ревизия настроек.",
    ["legacy.check"]="Не удалось проверить старую запись.",
    ["legacy.unknown"]="Старая запись неизвестного формата оставлена без изменений.",
    ["legacy.unconfirmed"]="Очистка старой записи не подтверждена.",
    ["legacy.reload"]="%s Перезагрузите интерфейс для передачи отключения программе.",
    ["import.schema"]="Неподдерживаемая схема Advanced Login.",
    ["import.notLoaded"]="Настройки ещё не загружены.",
    ["import.consent"]="Сначала включите нужные разрешения в окне Advanced Login.",
    ["import.summary"]="Настройки Advanced Login. Пароль и профиль остаются на этом ПК.",
    ["import.changed"]="Настройки изменились. Повторите импорт.",
    ["import.rollback"]="Настройки изменились. Откат отменён.",
    ["status.info"]="Настройки передаются программе после перезагрузки интерфейса.",
    ["status.changed"]="Настройки изменены. Перезагрузите UI, чтобы программа получила их.",
    ["window.hint"]="Пароль хранится в диспетчере учётных данных Windows. Для настройки откройте Advanced Login в настольной программе Kikita.",
    ["check.remember"]="Запоминать пароль для выбранного профиля",
    ["check.auto"]="Автоматический вход (включает запоминание)",
    ["button.forget"]="Забыть пароль",
    ["button.export"]="Экспорт",
    ["button.import"]="Импорт",
    ["button.reload"]="Перезагрузить UI",
},function(n)
    local one,ten=n%10,n%100
    if one==1 and ten~=11 then return 1 end
    if one>=2 and one<=4 and (ten<12 or ten>14) then return 2 end
    return 3
end,1)
