local _, ns = ...
ns.L=ns.L or KikitaLocale.New()
ns.L.Add("ruRU",{
    ["addon.description"]="Вход в игру: имя, пароль и кнопка «Войти»",
    ["data.invalid"]="Некорректные настройки Advanced Login.",
    ["data.unknownField"]="Неизвестное поле настроек Advanced Login.",
    ["data.corrupt"]="Неизвестная или повреждённая версия настроек. Исходные данные сохранены.",
    ["data.badValues"]="Некорректные настройки.",
    ["data.revision"]="Исчерпана ревизия настроек.",
    ["legacy.check"]="Не удалось проверить старую запись.",
    ["legacy.unknown"]="Старая запись неизвестного формата оставлена без изменений.",
    ["legacy.unconfirmed"]="Очистка старой записи не подтверждена.",
    ["legacy.reload"]="%s Перезагрузите интерфейс.",
    ["import.schema"]="Неподдерживаемая схема Advanced Login.",
    ["import.notLoaded"]="Настройки ещё не загружены.",
    ["import.consent"]="Сначала включите нужные разрешения в окне Advanced Login.",
    ["import.summary"]="Настройки Advanced Login. Пароль и профиль остаются на этом ПК.",
    ["import.changed"]="Настройки изменились. Повторите импорт.",
    ["import.rollback"]="Настройки изменились. Откат отменён.",
    ["window.title"]="Вход в игру",
    ["switch.fill"]="Вводить имя и пароль",
    ["switch.fillHelp"]="Программа вводит их при запуске игры.",
    ["switch.submit"]="Нажимать «Войти»",
    ["switch.submitHelp"]="Вход без вашего участия.",
    ["hint.off"]="Чтобы программа входила за вас, включите первый переключатель. Пароль задаётся в самой программе.",
    ["hint.on"]="Пароль задаётся в программе Kikita: «Вход в игру».",
    ["pending.settings"]="Перезагрузите интерфейс, чтобы программа получила настройки.",
    ["pending.forgot"]="Перезагрузите интерфейс: программа удалит сохранённый пароль.",
    ["confirm.title"]="Забыть пароль?",
    ["confirm.text"]="Программа удалит сохранённый пароль после перезагрузки интерфейса. Чтобы входить снова, его придётся ввести заново.",
    ["confirm.accept"]="Забыть",
    ["button.forget"]="Забыть пароль",
    ["button.export"]="Экспорт",
    ["button.import"]="Импорт",
    ["button.reload"]="Перезагрузить",
},function(n)
    local one,ten=n%10,n%100
    if one==1 and ten~=11 then return 1 end
    if one>=2 and one<=4 and (ten<12 or ten>14) then return 2 end
    return 3
end,1)
