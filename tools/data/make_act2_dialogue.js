// Диалоги второго акта (этап 07). Тексты реплик — дословно из сценария (§9–16).
// Пишет data/dialogue/<id>.json в формате существующей системы (см. scripts/npc/world_state.gd).
//   node tools/data/make_act2_dialogue.js
const fs = require("fs");
const H = "Герой";
const L = (who, text, cond) => (cond ? { who, text, if: cond } : [who, text]);
const save = (o) => fs.writeFileSync(`data/dialogue/${o.id}.json`, JSON.stringify(o, null, 1));

// ---------------------------------------------------------------- Путник (имени нет)
{
  const P = "Путник";
  save({
    id: "traveler", name: "Путник",
    greetings: [
      { if: { flag: "village_illusion_disabled", not_flag: "traveler_illusion_told" }, node: "after_illusion" },
      { if: { flag: "grandmother_house_visited", not_flag: "traveler_house_told" }, node: "after_house" },
      { if: { flag: "traveler_met" }, node: "repeat" },
      { node: "first" },
    ],
    topics: [],
    nodes: {
      first: {
        do: [{ set: "traveler_met" }, { archive: "npc_traveler" }],
        lines: [L(P, "Это она?"), L(H, "Да."), L(P, "Думал, ты живёшь в каком-нибудь захолустье. А здесь даже крыши целые."),
          L(H, "Раньше так не было."), L(P, "Что именно?"), L(H, "Посмотри на окна. Свет почти в каждом доме."),
          L(P, "Может, начали получать припасы."), L(H, "За такое время?"), L(P, "Ладно. Сначала найдём твоих родных.")],
        then: "before_gate",
      },
      before_gate: {
        lines: [L(P, "Иди домой. Я посмотрю, что творится возле площади."), L(P, "Если найдёшь сестру, возвращайтесь сюда.")],
        then: "end",
      },
      after_house: {
        do: [{ set: "traveler_house_told" }],
        lines: [L(H, "Дома никого."), L(P, "Соседей спрашивал?"), L(H, "Они говорят, что не знают."), L(P, "Совсем никто?"),
          L(H, "Они даже на меня толком не смотрят."), L(P, "Хорошо. Тогда спрашивать будем не соседей. Найди того, кто здесь теперь за главного.")],
        then: "end",
      },
      after_illusion: {
        do: [{ set: "traveler_illusion_told" }],
        lines: [L(P, "Я обошёл три улицы. Половина домов пустая."), L(H, "Но мы же видели людей."), L(P, "Видели."),
          L(P, "Только теперь я не уверен, что всех из них можно было назвать людьми."), L(H, "Мне нужно в лабораторию."),
          L(P, "Тогда не задерживайся. Я останусь возле выхода и посмотрю, не нужна ли кому помощь.")],
        then: "end",
      },
      repeat: {
        lines: [
          L(P, "Иди. Я буду возле площади.", { not_flag: "grandmother_house_visited" }),
          L(P, "Найди того, кто здесь за главного.", { flag: "grandmother_house_visited", not_flag: "village_illusion_disabled" }),
          L(P, "Не задерживайся. Я посмотрю, не нужна ли кому помощь.", { flag: "village_illusion_disabled" }),
        ],
        then: "end",
      },
    },
  });
}

// ---------------------------------------------------------------- Мартин, привратник
{
  const M = "Мартин";
  save({
    id: "martin", name: "Мартин",
    greetings: [
      { if: { flag: "lucius_defeated" }, node: "after_lucius" },
      { if: { flag: "village_illusion_disabled", not_flag: "martin_illusion_told" }, node: "after_illusion" },
      { if: { flag: "martin_met" }, node: "repeat" },
      { node: "first" },
    ],
    topics: [
      { text: "Кто такой Люций?", node: "about_lucius", if: { flag: "martin_met", not_flag: "village_illusion_disabled" } },
    ],
    nodes: {
      first: {
        do: [{ set: "martin_met" }, { set: "village_entered" }, { archive: "npc_martin" }],
        lines: [L(M, "Добрый вечер. Откуда идёшь?"), L(H, "С той стороны горы."), L(M, "Один?"), L(H, "А что?"),
          L(M, "Ничего. Просто записываю тех, кто приходит."), L(H, "Я здесь жил."), L(M, "Правда? Что-то не припоминаю."),
          L(H, "Дом возле площади. Там жила пожилая женщина с двумя детьми."), L(M, "А. Понятно."), L(H, "Она здесь?"),
          L(M, "Лучше спроси у старосты. Я только за воротами слежу.")],
      },
      about_lucius: {
        lines: [L(M, "Он приехал, когда у нас почти закончились припасы."), L(M, "Сейчас всё гораздо лучше."),
          L(H, "И чем он помог?"), L(M, "Лучше послушай его сам. Он часто выступает в часовне.")],
      },
      after_illusion: {
        do: [{ set: "martin_illusion_told" }],
        lines: [L(H, "Что случилось с деревней?"), L(M, "Я не знаю, сколько тебе уже рассказали."), L(H, "Попробуй рассказать сам."),
          L(M, "Мне велели никого не выпускать."), L(H, "А впускать можно?"), L(M, "Да."), L(H, "Почему?"),
          L(M, "Я не спрашивал. И сейчас об этом жалею.")],
        then: "end",
      },
      after_lucius: {
        lines: [L(M, "Восточные ворота открыты. Я проверил."), L(M, "Если собираешься уходить, никто тебя больше не остановит.")],
        then: "end",
      },
      repeat: {
        lines: [L(M, "Староста обычно у себя, возле площади.", { not_flag: "village_illusion_disabled" }),
          L(M, "Я здесь. Больше никого не записываю.", { flag: "village_illusion_disabled" })],
      },
    },
  });
}

// ---------------------------------------------------------------- Марта, гостевой дом
{
  const M = "Марта";
  save({
    id: "martha", name: "Марта",
    greetings: [
      { if: { flag: "sister_rescued", not_flag: "martha_gift" }, node: "after_lucius" },
      { if: { flag: "village_illusion_disabled", not_flag: "martha_illusion_told" }, node: "after_illusion" },
      { if: { flag: "grandmother_house_visited", not_flag: "martha_house_told" }, node: "after_house" },
      { if: { flag: "martha_met" }, node: "repeat" },
      { node: "first" },
    ],
    topics: [],
    nodes: {
      first: {
        do: [{ set: "martha_met" }, { archive: "npc_martha" }],
        lines: [L(M, "Если ищешь комнату, у меня только одна свободная."), L(H, "Я не ночевать. Ищу девочку."), L(M, "Какую?"),
          L(H, "Мою сестру. Мы жили возле площади."), L(M, "Подожди. Ты ведь..."), L("", "Марта внимательно смотрит на героя."),
          L(M, "Господи. Ты вернулся."), L(H, "Вы знаете, где она?"), L(M, "Нет. Прости."),
          L(H, "Вы даже не спросили, как она выглядит."), L(M, "Я помню, как она выглядит."), L(H, "Тогда почему вы ничего не говорите?"),
          L(M, "Потому что не знаю, кто сейчас за дверью."), L(M, "Зайди позже. Пожалуйста.")],
        then: "end",
      },
      after_house: {
        do: [{ set: "martha_house_told" }],
        lines: [L(M, "После той ночи сюда приходили люди старосты."), L(M, "Забрали вещи из нескольких домов."),
          L(H, "Сестру тоже забрали?"), L(M, "Я видела девочку возле приюта. Издалека."),
          L(M, "Не хочу обманывать тебя. Я не уверена, что это была она."), L(M, "Наверху свободная комната. Возьми там, что нужно в дорогу.")],
        then: "end",
      },
      after_illusion: {
        do: [{ set: "martha_illusion_told" }],
        lines: [L(M, "Наконец-то стало тихо."), L(H, "Здесь и раньше было тихо."), L(M, "Не совсем."),
          L(M, "Последние дни я слышала людей на улице, даже когда там никого не было."), L(H, "Вы знали?"),
          L(M, "Догадывалась. А что мне оставалось делать?")],
        then: "end",
      },
      after_lucius: {
        do: [{ set: "martha_gift" }],
        lines: [L(M, "Ты нашёл её?"), L(H, "Да."), L(M, "Хорошо. Хорошо..."), L(M, "Подожди, я соберу вам что-нибудь в дорогу.")],
        then: "gift",
      },
      gift: { do: [{ item: ["bandage", 2] }, { item: ["mephirite", 1] }, { gold: 30 }], lines: [], then: "end" },
      repeat: {
        lines: [L(M, "Зайди позже. Пожалуйста.", { not_flag: "grandmother_house_visited" }),
          L(M, "Береги себя.", { flag: "grandmother_house_visited", not_flag: "village_illusion_disabled" }),
          L(M, "Элла пока побудет у меня.", { flag: "village_illusion_disabled", not_flag: "sister_rescued" }),
          L(M, "Идите. Дорога на восток открыта.", { flag: "sister_rescued" })],
        then: "end",
      },
    },
  });
}

// ---------------------------------------------------------------- Элла
{
  const E = "Элла";
  save({
    id: "ella", name: "Элла",
    greetings: [
      { if: { flag: "village_illusion_disabled", not_flag: "ella_illusion_told" }, node: "after_illusion" },
      { if: { flag: "ella_met", not_flag: "ella_fountain" }, node: "fountain" },
      { if: { flag: "ella_met" }, node: "repeat" },
      { node: "first" },
    ],
    topics: [],
    nodes: {
      first: {
        do: [{ set: "ella_met" }, { archive: "npc_ella" }],
        lines: [L(E, "Ты новенький?"), L(H, "Нет. Я раньше здесь жил."), L(E, "Тогда почему я тебя не знаю?"), L(H, "Долго отсутствовал."),
          L(E, "А ты не видел мою маму?"), L(H, "Нет. Где она?"), L(E, "В приюте. Наверное."), L(E, "Мне сказали, что она скоро вернётся."),
          L(H, "Давно сказали?"), L(E, "Я не помню. Папа перестал считать дни.")],
        then: "end",
      },
      fountain: {
        do: [{ set: "ella_fountain" }],
        lines: [L(E, "Смотри, этот человек опять прошёл мимо фонтана."), L(H, "И что?"), L(E, "Он весь день так ходит."), L(E, "Даже когда дождь был.")],
        then: "end",
      },
      after_illusion: {
        do: [{ set: "ella_illusion_told" }],
        lines: [L(E, "На площади больше никого нет?"), L(H, "Почти."), L(E, "А можно я пока останусь здесь?"), L("Марта", "Конечно. Сиди рядом со мной.")],
        then: "end",
      },
      repeat: {
        lines: [L(E, "Он опять идёт к фонтану.", { not_flag: "village_illusion_disabled" }),
          L(E, "Я пока посижу здесь.", { flag: "village_illusion_disabled" })],
        then: "end",
      },
    },
  });
}

// ---------------------------------------------------------------- Грета, травница
{
  const G = "Грета";
  save({
    id: "greta", name: "Грета",
    greetings: [
      { if: { flag: "village_illusion_disabled", not_flag: "greta_illusion_told" }, node: "after_illusion" },
      { if: { flag: "greta_met" }, node: "repeat" },
      { node: "first" },
    ],
    topics: [
      { text: "Почему здесь все выглядят здоровыми?", node: "plague", if: { flag: "greta_met" } },
    ],
    nodes: {
      first: {
        do: [{ set: "greta_met" }, { archive: "npc_greta" }],
        lines: [L(G, "Закрой дверь. Быстро."), L(H, "За мной никто не шёл."), L(G, "Я не спрашивала."), L("", "Герой закрывает дверь."),
          L(G, "Что тебе нужно?"), L(H, "Ищу сестру."), L(G, "Её забрали в приют?"), L(H, "Возможно."),
          L(G, "Тогда тебе нужно узнать, кого оттуда переводили в другое здание."), L(H, "Куда?"),
          L(G, "На восточную окраину. Там раньше хранили припасы."), L(G, "Теперь туда не пускают даже старосту."),
          L(G, "Шкаф в дальней комнате открыт. Амулет возьми — мне он уже не нужен.")],
      },
      plague: {
        lines: [L(H, "Почему здесь все выглядят здоровыми?"), L(G, "Не все."), L(G, "Людей, которым становилось хуже, просто перестали показывать остальным."),
          L(H, "Люций их лечил?"), L(G, "Так он говорил."), L(G, "Я несколько раз просила показать мне результаты. После этого меня перестали пускать в приют.")],
      },
      after_illusion: {
        do: [{ set: "greta_illusion_told" }],
        lines: [L(G, "Теперь сам видишь."), L(H, "Вы могли рассказать остальным."), L(G, "Я рассказывала."),
          L(G, "Двое перестали со мной разговаривать. Третий донёс служителям."), L(G, "После этого я решила помалкивать.")],
      },
      repeat: { lines: [L(G, "Дверь за собой закрой.")] },
    },
  });
}

// ---------------------------------------------------------------- Адриан, звонарь
{
  const A = "Адриан";
  save({
    id: "adrian", name: "Адриан",
    greetings: [
      { if: { flag: "bell_mechanism_on", not_flag: "adrian_mechanism_told" }, node: "after_mechanism" },
      { if: { flag: "adrian_met" }, node: "repeat" },
      { node: "first" },
    ],
    topics: [
      { text: "Зачем они постоянно звонят?", node: "bells", if: { flag: "adrian_met" } },
    ],
    nodes: {
      first: {
        do: [{ set: "adrian_met" }, { archive: "npc_adrian" }],
        lines: [L(A, "Ты новый помощник?"), L(H, "Нет."), L(A, "Тогда зачем сюда полез?"), L(H, "Мне нужно пройти к приюту."),
          L(A, "Через верхний переход. Только механизм заклинило."), L(H, "Починить можно?"),
          L(A, "Наверное. Если умеешь обращаться с их магическими устройствами."), L(A, "На верхнем этаже остались бумаги. Посмотри там."),
          L(A, "Алебарду в углу забери. Мне с ней по лестницам неудобно.")],
      },
      bells: {
        lines: [L(H, "Зачем они постоянно звонят?"), L(A, "Раньше звонили утром и вечером."),
          L(A, "Теперь мне дают расписание на каждый день. Иногда приходится подниматься сюда среди ночи."), L(H, "Кто даёт?"),
          L(A, "Люди апостола."), L(A, "Мне обещали выдать дополнительную порцию эфира для жены. Поэтому пока выполняю работу.")],
      },
      after_mechanism: {
        do: [{ set: "adrian_mechanism_told" }],
        lines: [L(A, "Сработало?"), L(H, "Да."), L(A, "Наконец-то."),
          L(A, "Слева наверху есть ещё лестница. Опусти её, если не хочешь каждый раз обходить весь квартал.")],
      },
      repeat: { lines: [L(A, "Бумаги наверху. Механизм — там же.", { not_flag: "bell_mechanism_on" }),
        L(A, "Лестница слева наверху.", { flag: "bell_mechanism_on", not_flag: "bell_ladder_down" }),
        L(A, "Иди уже. Колокола сами не замолчат.", { flag: "bell_ladder_down" })] },
    },
  });
}

// ---------------------------------------------------------------- Стефан, староста
{
  const S = "Стефан";
  save({
    id: "stefan", name: "Стефан",
    greetings: [
      { if: { item: "hospice_documents", not_flag: "elder_confession_received" }, node: "confession" },
      { if: { flag: "elder_confession_received" }, node: "after" },
      { if: { flag: "stefan_met" }, node: "repeat" },
      { node: "first" },
    ],
    topics: [],
    nodes: {
      first: {
        do: [{ set: "stefan_met" }, { archive: "npc_stefan" }],
        lines: [L(S, "Кто разрешил тебе сюда войти?"), L(H, "Вы меня помните?"), L(S, "Нет."), L(H, "Посмотрите внимательнее."),
          L(S, "Подожди..."), L(H, "Где моя сестра?"), L(S, "Я не знаю."), L(H, "Ваши люди были у нас дома."),
          L(S, "Тогда всё было иначе."), L(H, "Где она?"), L(S, "Послушай, мальчик. Я не могу сейчас с тобой разговаривать."),
          L(S, "Приходи в другой раз.")],
        then: "end",
      },
      confession: {
        lines: [L(H, "Вы передавали людей Люцию?"), L(S, "Нам обещали помощь."), L(H, "В списках есть дети."),
          L(S, "Я не составлял эти списки."), L(H, "Но вы их подписывали."),
          L(S, "У нас закончилась еда. Поставок не было. Дозор отказался присылать людей."), L(H, "Где моя сестра?"),
          L(S, "В лаборатории. За собором."), L(S, "Я не знаю, что с ней сейчас."), L(H, "Как туда попасть?"),
          L(S, "Через подземный проход. Дальше сад и собор.")],
        then: "confession_done",
      },
      confession_done: { do: [{ set: "elder_confession_received" }, { set: "sister_location_known" }], lines: [], then: "end" },
      after: { lines: [L(S, "Я всё сказал.")], then: "end" },
      repeat: { lines: [L(S, "Приходи в другой раз.")], then: "end" },
    },
  });
}

// ---------------------------------------------------------------- Эмиль
{
  const E = "Эмиль";
  save({
    id: "emil", name: "Эмиль",
    greetings: [
      { if: { flag: "emil_rescued" }, node: "safe" },
      { if: { item: "cell_key" }, node: "open" },
      { if: { flag: "emil_met" }, node: "repeat" },
      { node: "first" },
    ],
    topics: [
      { text: "Зачем им всё это?", node: "why", if: { flag: "emil_rescued" } },
    ],
    nodes: {
      first: {
        do: [{ set: "emil_met" }, { archive: "npc_emil" }],
        lines: [L(E, "Ты не из собора?"), L(H, "Нет."), L(E, "Тогда открой дверь. Ключ должен быть у того, кто был в коридоре.")],
        then: "end",
      },
      repeat: { lines: [L(E, "Ключ у того, кто был в коридоре.")], then: "end" },
      open: {
        lines: [L(H, "Ты работал здесь?"), L(E, "В приюте. Вёл записи."), L(H, "И знаешь, кого забирали в лабораторию?"), L(E, "Некоторых."),
          L("", "Герой показывает найденную ленту сестры.", { item: "sister_ribbon" }),
          L(H, "Ты видел девочку с такой лентой?", { item: "sister_ribbon" }),
          L(H, "Ты видел мою сестру? Девочку из дома у площади.", { not_item: "sister_ribbon" }),
          L(E, "Подожди. Дай посмотреть.", { item: "sister_ribbon" }),
          L(E, "Да. Кажется, это её вещь.", { item: "sister_ribbon" }),
          L(E, "Да. Кажется, видел.", { not_item: "sister_ribbon" }),
          L(H, "Где она?"), L(E, "Её перевели в отдельную палату. Люций лично занимался этим случаем."), L(H, "Она жива?"),
          L(E, "Когда я видел её в последний раз — да."), L(H, "Когда это было?"), L(E, "Два дня назад."),
          L(E, "За садом будет собор."), L(E, "Лаборатория находится за алтарным залом."),
          L(E, "Если Люций ещё там, просто так пройти он не позволит.")],
        then: "released",
      },
      released: { do: [{ set: "emil_rescued" }, { set: "sister_location_known" }, { xp: 40 }], lines: [], then: "end" },
      why: {
        lines: [L(H, "Зачем им всё это?"), L(E, "Апостол обещал, что сможет управлять нежитью."),
          L(E, "Сначала говорили, что это поможет защитить деревню."), L(E, "Потом начали забирать всё больше людей."),
          L(H, "И никто его не остановил?"), L(E, "Кто пытался, сюда больше не возвращался.")],
      },
      safe: { lines: [L(E, "Я подожду здесь. За садом — собор.")] },
    },
  });
}
console.log("act2 dialogue OK");
