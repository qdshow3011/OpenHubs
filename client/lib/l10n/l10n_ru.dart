// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get rule => 'Правило';

  @override
  String get rules => 'Правила';

  @override
  String get global => 'Глобальный';

  @override
  String get direct => 'Прямой';

  @override
  String get dashboard => 'Панель';

  @override
  String get proxies => 'Прокси';

  @override
  String get profile => 'Профиль';

  @override
  String get profiles => 'Профили';

  @override
  String get tools => 'Инструменты';

  @override
  String get logs => 'Логи';

  @override
  String get resources => 'Ресурсы';

  @override
  String get trafficUsage => 'Статистика трафика';

  @override
  String get networkSpeed => 'Скорость сети';

  @override
  String get outboundMode => 'Режим исходящего трафика';

  @override
  String get serviceStatus => 'Состояние сервисов';

  @override
  String get serviceRestricted => 'Доступ ограничен';

  @override
  String get serviceAvailable => 'Доступен';

  @override
  String get serviceUnavailable => 'Недоступен';

  @override
  String get serviceFailed => 'Ошибка проверки';

  @override
  String get serviceDisallowedIsp => 'Недопустимый провайдер';

  @override
  String get serviceBlocked => 'Заблокировано';

  @override
  String get serviceUnsupportedRegion => 'Регион не поддерживается';

  @override
  String get serviceOriginalsOnly => 'Только оригиналы';

  @override
  String get serviceComingSoon => 'Скоро появится';

  @override
  String get servicePending => 'Не проверено';

  @override
  String get serviceManage => 'Управление сервисами';

  @override
  String get serviceCheckAll => 'Проверить все';

  @override
  String get upload => 'Отдача';

  @override
  String get download => 'Загрузка';

  @override
  String get usedTraffic => 'Использованный трафик';

  @override
  String get totalTraffic => 'Общий трафик';

  @override
  String get expireTime => 'Срок действия';

  @override
  String get nullProfileDesc => 'Добавьте профиль, чтобы начать';

  @override
  String get settings => 'Настройки';

  @override
  String get language => 'Язык';

  @override
  String get defaultText => 'По умолчанию';

  @override
  String get more => 'Ещё';

  @override
  String get other => 'Другое';

  @override
  String get about => 'О программе';

  @override
  String get en => 'Английский';

  @override
  String get es => 'Испанский';

  @override
  String get fr => 'Французский';

  @override
  String get ja => 'Японский';

  @override
  String get ko => 'Корейский';

  @override
  String get ru => 'Русский';

  @override
  String get zhCN => 'Упрощённый китайский';

  @override
  String get zhHant => 'Китайский (традиционный)';

  @override
  String get theme => 'Тема';

  @override
  String get extend => 'Расширение';

  @override
  String get runtimeConfig => 'Конфигурация выполнения';

  @override
  String get allowLan => 'Разрешить LAN';

  @override
  String get tun => 'TUN';

  @override
  String get tunDesc => 'TUN работает только в режиме администратора.';

  @override
  String get minimizeOnExit => 'Сворачивать при выходе';

  @override
  String get autoLaunch => 'Автозапуск';

  @override
  String get silentLaunch => 'Тихий запуск';

  @override
  String get autoRun => 'Подключаться при запуске';

  @override
  String get autoRunDesc =>
      'Автовключение запускает прокси при открытии приложения.';

  @override
  String get logcat => 'Захват логов';

  @override
  String get logcatDesc =>
      'При отключении захвата логов раздел логов скрывается.';

  @override
  String get autoCheckUpdate => 'Автопроверка обновлений';

  @override
  String get updateChannel => 'Канал обновлений';

  @override
  String get updateChannelStable => 'Стабильный';

  @override
  String get updateChannelPre => 'Предварительный';

  @override
  String get checkCertificate => 'Проверять TLS-сертификаты';

  @override
  String get checkCertificateDesc =>
      'Без проверки TLS-сертификатов подписки и резервные копии уязвимы для атаки «человек посередине».';

  @override
  String get accessControl => 'Контроль доступа';

  @override
  String get edit => 'Редактировать';

  @override
  String get confirm => 'Подтвердить';

  @override
  String get update => 'Обновить';

  @override
  String get add => 'Добавить';

  @override
  String get save => 'Сохранить';

  @override
  String get delete => 'Удалить';

  @override
  String get seconds => 'секунд';

  @override
  String get qrcode => 'QR-код';

  @override
  String get qrcodeDesc => 'Сканируйте QR-код, чтобы получить профиль';

  @override
  String get url => 'URL';

  @override
  String get link => 'Ссылка';

  @override
  String get file => 'Файл';

  @override
  String get name => 'Название';

  @override
  String get profileNameNullValidationDesc => 'Введите название профиля';

  @override
  String get rename => 'Переименовать';

  @override
  String get profileUrlNullValidationDesc => 'Введите URL профиля';

  @override
  String get profileUrlInvalidValidationDesc =>
      'Введите корректный URL профиля';

  @override
  String get autoUpdate => 'Автообновление';

  @override
  String get autoUpdateInterval => 'Интервал автообновления';

  @override
  String get profileAutoUpdateIntervalNullValidationDesc =>
      'Введите интервал автообновления';

  @override
  String get profileAutoUpdateIntervalInvalidValidationDesc =>
      'Введите корректный интервал';

  @override
  String get themeMode => 'Режим темы';

  @override
  String get themeColor => 'Цвет темы';

  @override
  String get preview => 'Предпросмотр';

  @override
  String get auto => 'Авто';

  @override
  String get light => 'Светлая';

  @override
  String get dark => 'Тёмная';

  @override
  String get importFromLink => 'Импорт по ссылке';

  @override
  String get sendFromPhone => 'Отправить с телефона';

  @override
  String get sendFromPhoneTip =>
      'Отсканируйте код камерой телефона и вставьте ссылку на открывшейся странице. Оба устройства должны быть в одной сети.';

  @override
  String get sendFromPhoneNoNetwork =>
      'Это устройство не подключено к локальной сети';

  @override
  String get sendFromPhonePermissionDenied =>
      'Чтобы получить ссылку с телефона, BestHubs нужно разрешение «Устройства поблизости» для доступа к локальной сети. Включите его в настройках приложения.';

  @override
  String get sendFromPhonePageTitle => 'Отправить ссылку в BestHubs';

  @override
  String get sendFromPhonePageHint => 'Ссылка на подписку или ссылка на прокси';

  @override
  String get send => 'Отправить';

  @override
  String get sendFromPhonePageSent =>
      'Отправлено. Подтвердите импорт на другом устройстве.';

  @override
  String get sendFromPhoneConfirmTitle => 'Импортировать ссылку с телефона?';

  @override
  String get shareQrcodeTip =>
      'Отсканируйте в BestHubs на другом устройстве, чтобы импортировать этот профиль.';

  @override
  String get qrcodeTooLongTip =>
      'Ссылка слишком длинная для QR-кода. Используйте «Копировать ссылку».';

  @override
  String get submit => 'Отправить';

  @override
  String createProfileFromUrlTip(Object url) {
    return 'Создать профиль по ссылке $url?';
  }

  @override
  String get create => 'Создать';

  @override
  String get pleaseUploadValidQrcode => 'Загрузите корректный QR-код';

  @override
  String get blacklistMode => 'Режим чёрного списка';

  @override
  String get whitelistMode => 'Режим белого списка';

  @override
  String get selectAll => 'Выбрать всё';

  @override
  String get cancelSelectAll => 'Снять выделение';

  @override
  String get appAccessControl => 'Контроль доступа приложений';

  @override
  String get accessControlAllowDesc =>
      'Через VPN проходят только выбранные приложения';

  @override
  String get accessControlNotAllowDesc =>
      'Выбранные приложения исключаются из VPN';

  @override
  String get accessControlDisabledDesc =>
      'Контроль доступа приложений отключён';

  @override
  String accessControlSelectedCount(num count) {
    return 'Выбрано: $count';
  }

  @override
  String get port => 'Порт';

  @override
  String get logLevel => 'Уровень логов';

  @override
  String get show => 'Показать';

  @override
  String get exit => 'Выход';

  @override
  String get systemProxy => 'Системный прокси';

  @override
  String get safeMode => 'Безопасный режим';

  @override
  String safeModeAppTitle(Object appName) {
    return '$appName (Безопасный режим)';
  }

  @override
  String get project => 'Проект';

  @override
  String get core => 'Ядро';

  @override
  String get tabAnimation => 'Анимация вкладок';

  @override
  String get desc =>
      'Многоплатформенный прокси-клиент на основе ClashMeta: простой и удобный, с открытым исходным кодом и без рекламы.';

  @override
  String get startVpn => 'Запуск VPN…';

  @override
  String get stopVpn => 'Остановка VPN…';

  @override
  String get localNetworkDeniedTip =>
      'Доступ к локальной сети запрещён: используется стек gvisor, локальная сеть недоступна.';

  @override
  String get compatible => 'Режим совместимости';

  @override
  String get notSelectedTip => 'Текущую группу прокси нельзя выбрать';

  @override
  String get changeProxyFailedTip =>
      'Не удалось переключить прокси; восстановлен предыдущий выбор';

  @override
  String changeProxyFailedNotMember(Object proxy, Object group) {
    return 'Узел «$proxy» не входит в группу «$group», переключение не выполнено, восстановлен предыдущий выбор. Синхронизируйте подписку или выберите другой узел.';
  }

  @override
  String changeProxyFailedGroupMissing(Object group) {
    return 'Группы «$group» больше нет, переключение не выполнено, восстановлен предыдущий выбор. Синхронизируйте подписку и повторите.';
  }

  @override
  String changeProxyFailedWithReason(Object reason) {
    return 'Не удалось переключить прокси ($reason); восстановлен предыдущий выбор';
  }

  @override
  String get databaseWriteFailedTip =>
      'Не удалось сохранить изменение; оно отменено';

  @override
  String get tip => 'Подсказка';

  @override
  String get account => 'Аккаунт';

  @override
  String get backup => 'Резервное копирование';

  @override
  String get backupSuccess => 'Резервная копия создана';

  @override
  String get noInfo => 'Нет информации';

  @override
  String get pleaseBindWebDAV => 'Привяжите WebDAV';

  @override
  String get bind => 'Привязать';

  @override
  String get connectivity => 'Подключение: ';

  @override
  String get webDAVConfiguration => 'Настройка WebDAV';

  @override
  String get address => 'Адрес';

  @override
  String get addressTip => 'Введите корректный адрес WebDAV';

  @override
  String get password => 'Пароль';

  @override
  String get authentication => 'Аутентификация';

  @override
  String get authenticationSystemProxyDesc =>
      'Пока включена аутентификация, системный прокси не применяется.';

  @override
  String get checkUpdate => 'Проверить обновления';

  @override
  String get discoverNewVersion => 'Доступна новая версия';

  @override
  String get checkUpdateError => 'У вас уже последняя версия';

  @override
  String get goDownload => 'Скачать';

  @override
  String get unknown => 'Неизвестно';

  @override
  String get country => 'Регион';

  @override
  String get search => 'Поиск';

  @override
  String get allowBypass => 'Разрешить приложениям обходить VPN';

  @override
  String get externalController => 'Внешний контроллер';

  @override
  String get externalControllerDesc => 'Внешний контроллер слушает порт 9090.';

  @override
  String get externalControllerSecret => 'Секрет внешнего контроллера';

  @override
  String get ipv6Desc => 'Трафик IPv6 принимается, только когда IPv6 включён.';

  @override
  String get app => 'Приложение';

  @override
  String get general => 'Общие';

  @override
  String get startupAndBackground => 'Запуск и фоновая работа';

  @override
  String get logsAndDiagnostics => 'Логи и диагностика';

  @override
  String get userAgent => 'User-Agent';

  @override
  String get unifiedDelay => 'Единая задержка';

  @override
  String get tcpConcurrent => 'Параллельный TCP';

  @override
  String get geodataLoader => 'Geo: экономия памяти';

  @override
  String get requests => 'Запросы';

  @override
  String get recentRequests => 'Последние запросы';

  @override
  String get alwaysFindProcess => 'Всегда искать процесс';

  @override
  String get init => 'Инициализация';

  @override
  String get infiniteTime => 'Бессрочно';

  @override
  String get connections => 'Соединения';

  @override
  String get liveConnections => 'Активные соединения';

  @override
  String get speed => 'Скорость';

  @override
  String get closeActiveConnections => 'Закрыть все активные соединения';

  @override
  String closeActiveConnectionsTip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Закрыть $count активного соединения?',
      many: 'Закрыть $count активных соединений?',
      few: 'Закрыть $count активных соединения?',
      one: 'Закрыть $count активное соединение?',
    );
    return '$_temp0 Приложения переподключатся сами, но текущие загрузки и звонки могут прерваться.';
  }

  @override
  String get connectionsAll => 'Все';

  @override
  String get connectionsActive => 'Активные';

  @override
  String get connectionsFailed => 'Сбои';

  @override
  String get connectionsDecrypted => 'Расшифрованные';

  @override
  String get connectionRuleGlobal => 'Глобальный режим';

  @override
  String get connectionRuleNone => 'Без правила';

  @override
  String get failureRefused => 'Отклонено';

  @override
  String get failureUnreachable => 'Недоступно';

  @override
  String get failureDns => 'Ошибка DNS';

  @override
  String get dnsNoSuchDomain => 'Домен не существует';

  @override
  String get dnsServerFailure => 'Сбой вышестоящего сервера';

  @override
  String get dnsRefused => 'Вышестоящий сервер отклонил запрос';

  @override
  String get dnsTimedOut => 'Время запроса истекло';

  @override
  String get dnsBlockedByRule => 'Заблокировано правилом';

  @override
  String get failureHandshake => 'Ошибка рукопожатия';

  @override
  String get failureOther => 'Другая ошибка';

  @override
  String get connectionClosed => 'Закрыто';

  @override
  String get timeline => 'Хронология';

  @override
  String get connectionInfo => 'Сведения';

  @override
  String get decryption => 'Расшифровка';

  @override
  String connectionRuleIndex(Object number) {
    return '№ $number';
  }

  @override
  String get handshake => 'Рукопожатие';

  @override
  String get now => 'Сейчас';

  @override
  String get mitmCertificateRefused => 'Клиент отклонил сертификат';

  @override
  String get connectionEndLocal => 'Закрыто локально';

  @override
  String get connectionEndRemote => 'Закрыто удалённой стороной';

  @override
  String get connectionEndFinished => 'Завершено';

  @override
  String get connectionEndReset => 'Сброшено';

  @override
  String get connectionEndCore => 'Закрыто ядром';

  @override
  String get fakeIpMapping => 'Сопоставление fake-ip';

  @override
  String get dnsFromHosts => 'Из hosts';

  @override
  String get condition => 'Условие';

  @override
  String get addCondition => 'Добавить условие';

  @override
  String get conditionField => 'Поле';

  @override
  String get conditionContains => 'Содержит';

  @override
  String get conditionEquals => 'Равно';

  @override
  String get conditionTip =>
      'Условия по одному полю объединяются через «или», по разным полям — через «и». Поиск понимает ту же запись, например host:github.com -app:chrome.';

  @override
  String get conditionNotContains => 'Не содержит';

  @override
  String get conditionNotEquals => 'Не равно';

  @override
  String get editCondition => 'Изменить условие';

  @override
  String conditionValuesIn(String field) {
    return '$field в списке';
  }

  @override
  String conditionShows(String count) {
    return 'Останется соединений: $count';
  }

  @override
  String get conditionRows => 'В строке — любое, строки — все';

  @override
  String get clearAll => 'Очистить всё';

  @override
  String get conditionOr => 'или';

  @override
  String get selectConnection => 'Выберите соединение';

  @override
  String get selectConnectionHint =>
      'Здесь появятся его хронология, HTTP-запросы и сведения о соединении';

  @override
  String get selectDnsQuery => 'Выберите DNS-запрос';

  @override
  String get selectDnsQueryHint =>
      'Здесь появятся ответы, вышестоящий сервер и связанные соединения';

  @override
  String get relatedConnections => 'Связанные соединения';

  @override
  String get upstream => 'Вышестоящий сервер';

  @override
  String get dnsQueryFields => 'Запрос';

  @override
  String dnsQueryAskedBy(String initiator) {
    return 'Запросил: $initiator';
  }

  @override
  String get dnsConditionTip =>
      'Условия по одному полю объединяются через «или», по разным полям — через «и».';

  @override
  String dnsConditionValuesIn(String field) {
    return '$field в списке';
  }

  @override
  String dnsConditionShows(String count) {
    return 'Останется запросов: $count';
  }

  @override
  String get connectionPath => 'Маршрут';

  @override
  String get processPath => 'Путь процесса';

  @override
  String get proxyNode => 'Узел';

  @override
  String get closingTime => 'Время закрытия';

  @override
  String processUid(int uid) {
    return 'UID $uid';
  }

  @override
  String get onlyThisApp => 'Только это приложение';

  @override
  String get onlyThisDomain => 'Только этот домен';

  @override
  String get hideThisHost => 'Скрыть этот хост';

  @override
  String get copySummary => 'Копировать сводку';

  @override
  String get copyDomain => 'Копировать домен';

  @override
  String get copyAnswers => 'Копировать ответы';

  @override
  String get viewHttp => 'Показать HTTP';

  @override
  String get inbound => 'Входящие';

  @override
  String get intranetIP => 'Внутренний IP';

  @override
  String get view => 'Просмотр';

  @override
  String get cut => 'Вырезать';

  @override
  String get copy => 'Копировать';

  @override
  String get clipboardWriteFailed =>
      'Не удалось скопировать в буфер обмена. Возможно, выделение слишком велико';

  @override
  String get paste => 'Вставить';

  @override
  String get testUrl => 'URL для теста';

  @override
  String get delayTestTimeout => 'Тайм-аут теста задержки';

  @override
  String get sync => 'Синхронизация';

  @override
  String get exclude => 'Скрыть из недавних задач';

  @override
  String get compact => 'Компактный';

  @override
  String get tab => 'Вкладки';

  @override
  String get list => 'Список';

  @override
  String get delay => 'Задержка';

  @override
  String get style => 'Стиль';

  @override
  String get size => 'Размер';

  @override
  String get sort => 'Сортировка';

  @override
  String get columns => 'Столбцы';

  @override
  String get proxyGroup => 'Группа прокси';

  @override
  String get go => 'Перейти';

  @override
  String get externalLink => 'Внешняя ссылка';

  @override
  String get otherContributors => 'Другие участники';

  @override
  String get appIconDesign => 'Дизайн значка приложения';

  @override
  String get autoCloseConnections => 'Автозакрытие соединений';

  @override
  String get onlyStatisticsProxy => 'Учитывать только трафик прокси';

  @override
  String get showNotificationStopAction => 'Кнопка остановки в уведомлении';

  @override
  String get pureBlackMode => 'Чисто чёрный режим';

  @override
  String get sidebar => 'Боковая панель';

  @override
  String get backgroundBlur => 'Размытие фона';

  @override
  String get liquidGlass => 'Жидкое стекло';

  @override
  String get keepAliveIntervalDesc => 'Интервал TCP keep-alive';

  @override
  String get entries => ' записей';

  @override
  String get local => 'Локально';

  @override
  String get remote => 'Удалённо';

  @override
  String get mode => 'Режим';

  @override
  String get time => 'Время';

  @override
  String get source => 'Источник';

  @override
  String get action => 'Действие';

  @override
  String get intelligentSelected => 'Умный выбор';

  @override
  String get clipboardImport => 'Импорт из буфера обмена';

  @override
  String get clipboardNoPackageNames =>
      'В буфере обмена нет допустимых имён пакетов';

  @override
  String get clipboardExport => 'Экспорт в буфер обмена';

  @override
  String get layout => 'Макет';

  @override
  String get tight => 'Плотный';

  @override
  String get standard => 'Стандартный';

  @override
  String get ultra => 'Максимум';

  @override
  String get loose => 'Свободный';

  @override
  String get profilesSort => 'Сортировка профилей';

  @override
  String get start => 'Старт';

  @override
  String get runTime => 'Время работы';

  @override
  String get stop => 'Стоп';

  @override
  String get key => 'Ключ';

  @override
  String get value => 'Значение';

  @override
  String get options => 'Опции';

  @override
  String get enabled => 'Включено';

  @override
  String get disabled => 'Выключено';

  @override
  String get loopback => 'Снятие ограничения loopback для UWP';

  @override
  String get providers => 'Внешние ресурсы';

  @override
  String get proxyProviders => 'Провайдеры прокси';

  @override
  String get ruleProviders => 'Провайдеры правил';

  @override
  String get providerUrlTip => 'Поддерживаются только удалённые ресурсы';

  @override
  String get ruleSetEmptyTip => 'В наборе правил нет пригодных записей';

  @override
  String get ruleSetMixedTip =>
      'Набор правил смешивает домены и диапазоны IP, поэтому его тип не определить';

  @override
  String get ruleSetInvalidTip => 'Не удаётся прочитать этот файл mrs';

  @override
  String get subscriptionInfo => 'Информация о подписке';

  @override
  String get server => 'Сервер';

  @override
  String get ntpInterval => 'Интервал синхронизации (минуты)';

  @override
  String get dialerProxy => 'Прокси для подключения';

  @override
  String get writeToSystem => 'Записывать в систему';

  @override
  String get writeToSystemDesc =>
      '«Записывать в систему» не действует на Android.';

  @override
  String get sniffer => 'Сниффер';

  @override
  String get overrideDestination => 'Подменять адрес назначения';

  @override
  String get forceDnsMapping => 'Принудительно для DNS-сопоставлений';

  @override
  String get parsePureIp => 'Разбирать чистые IP';

  @override
  String get forceDomain => 'Принудительные домены';

  @override
  String get forceDomainDesc =>
      'Принудительные домены тоже анализируются; остальные соединения с доменом не затрагиваются.';

  @override
  String get skipDomain => 'Пропускаемые домены';

  @override
  String get skipSrcAddress => 'Пропускаемые адреса источника';

  @override
  String get skipDstAddress => 'Пропускаемые адреса назначения';

  @override
  String get sniffProtocols => 'Протоколы';

  @override
  String get ports => 'Порты';

  @override
  String get overrideEntries => 'Переопределяемые параметры';

  @override
  String get addOverrideEntry => 'Добавить параметр';

  @override
  String get dnsOverrideDesc =>
      'Добавленные параметры заменяют DNS профилей из URL и файлов.';

  @override
  String get settingEntries => 'параметры';

  @override
  String get addSettingEntry => 'Добавить параметр';

  @override
  String get profileSettingsDesc =>
      'Действует только для этого профиля; не добавленные параметры используют значения по умолчанию.';

  @override
  String get healthCheck => 'Проверка состояния';

  @override
  String get discardChanges => 'Отменить изменения?';

  @override
  String get quickEdit => 'Быстрое редактирование';

  @override
  String get status => 'Статус';

  @override
  String get statusDesc => 'При отключённом DNS используется системный DNS.';

  @override
  String get respectRules => 'Соблюдать правила';

  @override
  String get respectRulesDesc =>
      'Для «Соблюдать правила» нужен Proxy Server Nameserver.';

  @override
  String get dnsMode => 'Режим DNS';

  @override
  String get fakeipRange => 'Диапазон Fake-IP';

  @override
  String get fakeipFilter => 'Фильтр Fake-IP';

  @override
  String get useHosts => 'Использовать hosts';

  @override
  String get useSystemHosts => 'Использовать системный hosts';

  @override
  String get fallbackFilter => 'Фильтр fallback';

  @override
  String get domain => 'Домен';

  @override
  String get listenRoutingMark => 'Метка маршрутизации';

  @override
  String get listenRoutingMarkDesc =>
      'Метка маршрутизации действует только в Linux.';

  @override
  String get ipv6Timeout => 'Тайм-аут IPv6 (мс)';

  @override
  String get cacheAlgorithm => 'Алгоритм кэша';

  @override
  String get cacheMaxSize => 'Размер кэша';

  @override
  String get fakeipRange6 => 'Диапазон Fake-IP (IPv6)';

  @override
  String get fakeipFilterMode => 'Режим фильтра Fake-IP';

  @override
  String get fakeipTtl => 'TTL Fake-IP';

  @override
  String get reset => 'Сброс';

  @override
  String get actionView => 'Показать/Скрыть';

  @override
  String get actionStart => 'Старт/Стоп';

  @override
  String get actionMode => 'Переключить режим';

  @override
  String get actionProxy => 'Системный прокси';

  @override
  String get actionTun => 'TUN';

  @override
  String get actionRuleMode => 'Режим правил';

  @override
  String get actionGlobalMode => 'Глобальный режим';

  @override
  String get actionDirectMode => 'Прямой режим';

  @override
  String get actionDelayTest => 'Проверить все задержки';

  @override
  String get actionUpdateProfiles => 'Обновить профили';

  @override
  String get disclaimer => 'Отказ от ответственности';

  @override
  String get disclaimerDesc =>
      'Перед использованием BestHubs («Программа») внимательно прочитайте это заявление и убедитесь, что понимаете его. Нажимая «Согласен», вы подтверждаете, что прочитали и поняли изложенное ниже. Если не хотите продолжать, нажмите «Выход».';

  @override
  String get disclaimerSoftwareTitle => 'Характер программы';

  @override
  String get disclaimerSoftwareContent =>
      'Программа — это клиент сетевого прокси с открытым исходным кодом на основе ядра Clash.Meta (mihomo). Она предоставляет только локальные инструменты: управление конфигурациями, маршрутизацию по правилам и пересылку трафика.';

  @override
  String get disclaimerNoServiceStatement =>
      'Сама Программа не предоставляет прокси-серверы, узлы, подписки или услуги доступа к сети и не состоит в партнёрских, агентских или гарантийных отношениях с поставщиками таких услуг.';

  @override
  String get disclaimerUsageTitle => 'Об использовании';

  @override
  String get disclaimerUsageContent =>
      'Любая коммерческая деятельность с использованием Программы, включая платное распространение, продажу в комплекте или использование в составе коммерческого сервиса, не связана с разработчиками Программы, которые её не одобряют, не поддерживают и не гарантируют.\n\nВы сами отвечаете за соблюдение законов страны или региона, где находитесь, и несёте последствия любого незаконного использования Программы.';

  @override
  String get disclaimerResponsibilityTitle => 'Ваша ответственность';

  @override
  String get disclaimerResponsibilityContent =>
      'Вы самостоятельно убеждаетесь, что использование Программы законно в вашей стране или регионе, и единолично несёте юридическую ответственность за все действия с ней и их последствия.\n\nПодписки, узлы и конфигурации, которые вы импортируете, выбираете вы сами. Законность их источника, безопасность содержимого и надёжность сервиса — вопрос между вами и их поставщиками.';

  @override
  String get disclaimerThirdPartyTitle => 'Сторонний контент';

  @override
  String get disclaimerThirdPartyContent =>
      'Ссылки на подписки, файлы конфигурации, наборы правил, скрипты, внешние ресурсы и внешние ссылки предоставляются третьими лицами. Разработчики не могут проверять и не проверяют их законность, точность, безопасность и доступность и не дают на них никаких гарантий.\n\nУтечка данных, финансовые потери, блокировка аккаунта или иной ущерб, вызванные сторонним контентом, урегулируются между вами и третьим лицом; разработчики не несут за это никакой ответственности.';

  @override
  String get disclaimerWarrantyTitle => 'Отсутствие гарантий';

  @override
  String get disclaimerWarrantyContent =>
      'Программа предоставляется «как есть» и «по мере доступности», без каких-либо явных или подразумеваемых гарантий, включая, помимо прочего, гарантии товарной пригодности, пригодности для определённой цели, ненарушения прав, бесперебойной работы, отсутствия ошибок и уязвимостей.\n\nРазработчики не гарантируют, что Программа будет соответствовать вашим потребностям или работать без сбоев и ошибок.';

  @override
  String get disclaimerLiabilityTitle => 'Ограничение ответственности';

  @override
  String get disclaimerLiabilityContent =>
      'В максимальной степени, допустимой применимым законодательством, ни разработчики, ни участники проекта не несут ответственности за любой прямой, косвенный, случайный, особый, штрафной или последующий ущерб, возникший в результате использования или невозможности использования Программы, включая, помимо прочего, потерю данных, повреждение устройства, сбои сети, прерывание деятельности, упущенную выгоду или связанные с этим правовые споры, даже если они были предупреждены о возможности такого ущерба.';

  @override
  String get disclaimerPrivacyTitle => 'Сбор данных и конфиденциальность';

  @override
  String get disclaimerPrivacyContent =>
      'Программа не собирает и не отправляет адреса ваших подписок, сведения об узлах, содержимое конфигураций, посещённые сайты, записи о подключениях, содержимое трафика и журналы. Эти данные хранятся только на вашем устройстве, и у разработчиков нет к ним доступа.\n\nПрограмма обращается к сети только при использовании соответствующих функций, например загружает указанный вами адрес подписки при обновлении профиля или обращается к GitHub при проверке обновлений.\n\nПрограмма не содержит никаких сервисов статистики или отчётов о сбоях ни на одной платформе.';

  @override
  String get disclaimerLicenseTitle => 'Лицензия с открытым исходным кодом';

  @override
  String get disclaimerLicenseContent =>
      'Программа распространяется с открытым исходным кодом по лицензии GPL-3.0. По этой лицензии вы можете запускать, изучать, изменять и распространять её; распространяя Программу или её изменённую версию, вы должны также предоставить исходный код по GPL-3.0 и сохранить исходные уведомления об авторских правах.\n\nСторонние компоненты Программы, включая ядро Clash.Meta, распространяются по своим лицензиям. Исходные авторы не отвечают за проблемы версий, изменённых или распространяемых другими.';

  @override
  String get disclaimerChangesTitle => 'Изменения заявления';

  @override
  String get disclaimerChangesContent =>
      'Это заявление может меняться в следующих версиях; к каждой версии относится заявление, поставляемое с ней.';

  @override
  String get disclaimerAcceptTitle => 'Связь с открытой лицензией';

  @override
  String get disclaimerAcceptContent =>
      'Это заявление описывает характер, риски и ответственность при использовании Программы. Оно не является дополнительным условием к GPL-3.0 и не ограничивает никаких прав, которые даёт вам эта лицензия, включая право запускать, копировать, изменять и распространять Программу. При расхождении действует GPL-3.0.';

  @override
  String get disclaimerRestateTitle => 'Повторите заявление';

  @override
  String get disclaimerRestateTip =>
      'Чтобы подтвердить, что вы ознакомились с ним, полностью введите следующее заявление в поле ниже:';

  @override
  String get disclaimerRestateHint => 'Введите заявление выше';

  @override
  String get disclaimerRestateMismatch => 'Не совпадает с текстом заявления';

  @override
  String get disclaimerAcknowledgeTitle => 'Подтвердите заявление';

  @override
  String get disclaimerAcknowledgeTip =>
      'Чтобы подтвердить, что вы ознакомились с ним, прочитайте следующее заявление и отметьте пункт ниже:';

  @override
  String get disclaimerAcknowledgeLabel =>
      'Я прочитал(а) и понимаю это заявление';

  @override
  String get agree => 'Согласен';

  @override
  String get hotkeyManagement => 'Горячие клавиши';

  @override
  String get hotkeyDesc =>
      'Глобальные горячие клавиши работают, даже когда окно скрыто. Нажмите на действие, чтобы записать сочетание клавиш.';

  @override
  String get hotkeyNotSet => 'Не задано';

  @override
  String get pressKeyboard => 'Нажмите сочетание клавиш';

  @override
  String hotkeyNeedsModifier(Object modifiers) {
    return 'Добавьте хотя бы одну из клавиш: $modifiers';
  }

  @override
  String hotkeyConflictWith(Object action) {
    return 'Уже используется для «$action». При сохранении будет перенесено сюда.';
  }

  @override
  String get hotkeyUnavailable =>
      'Не зарегистрировано: сочетание может быть занято другим приложением';

  @override
  String get remove => 'Убрать';

  @override
  String get noNetwork => 'Нет сети';

  @override
  String get exportLogs => 'Экспорт логов';

  @override
  String get exportSuccess => 'Экспорт выполнен';

  @override
  String get iconStyle => 'Стиль значков';

  @override
  String get iconStyleFilled => 'С подложкой';

  @override
  String get iconStylePlain => 'Без подложки';

  @override
  String get iconStyleHidden => 'Скрыто';

  @override
  String get filter => 'Фильтр';

  @override
  String get hideTimeoutProxies => 'Скрывать прокси с таймаутом';

  @override
  String get stackMode => 'Режим стека';

  @override
  String get network => 'Сеть';

  @override
  String get bypassDomain => 'Исключённые домены';

  @override
  String get pacMode => 'Режим PAC';

  @override
  String get pacScript => 'Скрипт PAC';

  @override
  String get bypassDomainDesc =>
      'Исключённые домены действуют только при включённом системном прокси.';

  @override
  String get bypassLocalWindowsOnly => 'Только Windows: имена хостов без точки';

  @override
  String get resetTip => 'Вы уверены, что хотите выполнить сброс?';

  @override
  String get icon => 'Значок';

  @override
  String get noData => 'Нет данных';

  @override
  String get fontFamily => 'Шрифт';

  @override
  String get installedFonts => 'Установленные шрифты';

  @override
  String get toggle => 'Переключить';

  @override
  String get system => 'Система';

  @override
  String get routeAddress => 'Адреса маршрутов';

  @override
  String get interfaceNameMode => 'Исходящий интерфейс';

  @override
  String get interfaceNameModeClear => 'Очистить';

  @override
  String get interfaceNameModeFollow => 'Как в конфигурации';

  @override
  String get interfaceNameModeCustom => 'Вручную';

  @override
  String get interfaceName => 'Имя интерфейса';

  @override
  String get copyEnvVar => 'Копировать переменные окружения';

  @override
  String get memoryInfo => 'Память';

  @override
  String get total => 'Всего';

  @override
  String get releaseMemory => 'Освободить память';

  @override
  String get memoryCoreHeapInuse => 'Используемая куча';

  @override
  String get memoryCoreHeapIdle => 'Свободная куча';

  @override
  String get memoryCoreStack => 'Стеки горутин';

  @override
  String get memoryCoreRuntime => 'Накладные расходы среды';

  @override
  String get memoryCoreNotRunning => 'Ядро не запущено';

  @override
  String get memoryAppResident => 'Резидентная память';

  @override
  String get memoryAppShared => 'Приложение и общая';

  @override
  String get memoryEstimateDesc =>
      'Оценка по резидентной памяти процессов; может отличаться от данных системы.';

  @override
  String get memoryEstimateSharedDesc =>
      'Ядро работает в процессе приложения. Его доля оценивается по статистике среды выполнения, остальное относится к приложению и общей памяти.';

  @override
  String get memoryReleased => 'Память освобождена';

  @override
  String memoryReleasedSize(Object size) {
    return 'Освобождено $size';
  }

  @override
  String get releaseMemoryFailed => 'Не удалось освободить память';

  @override
  String get dialog => 'Диалог';

  @override
  String get cancel => 'Отмена';

  @override
  String get fileIsUpdate => 'Файл изменён. Сохранить изменения?';

  @override
  String get profileHasUpdate => 'Профиль изменён. Отключить автообновление?';

  @override
  String get hasCacheChange => 'Кэшировать изменения?';

  @override
  String get copySuccess => 'Скопировано';

  @override
  String get copyLink => 'Копировать ссылку';

  @override
  String get exportFile => 'Экспорт файла';

  @override
  String get cacheCorrupt => 'Кэш повреждён. Очистить его?';

  @override
  String get detectionTip => 'Использует сторонний API; только для справки';

  @override
  String get listen => 'Прослушивание';

  @override
  String get undo => 'Отменить';

  @override
  String get redo => 'Повторить';

  @override
  String get lineWrap => 'Перенос строк';

  @override
  String get none => 'Нет';

  @override
  String get advancedConfig => 'Расширенная конфигурация';

  @override
  String get addRule => 'Добавить правило';

  @override
  String get content => 'Содержимое';

  @override
  String get ruleTarget => 'Цель правила';

  @override
  String get exitDefault => 'По умолчанию';

  @override
  String get customExit => 'Свой выход';

  @override
  String get inputExitName => 'Введите название выхода';

  @override
  String get scriptFailed => 'Не удалось выполнить скрипт';

  @override
  String get sourceIp => 'IP источника';

  @override
  String get noResolve => 'Не разрешать IP';

  @override
  String get saveChanges => 'Сохранить изменения?';

  @override
  String get applyNow => 'Применить сейчас';

  @override
  String get applied => 'Применено';

  @override
  String get cannotSave => 'Не удалось сохранить';

  @override
  String get navigationBarStyle => 'Нижняя панель';

  @override
  String get floating => 'Плавающая';

  @override
  String get docked => 'Закреплённая';

  @override
  String get slide => 'Сдвиг';

  @override
  String get fade => 'Растворение';

  @override
  String get pureBlack => 'Чисто чёрный';

  @override
  String get customColor => 'Свой цвет';

  @override
  String get colorStyle => 'Стиль палитры';

  @override
  String get grid => 'Сетка';

  @override
  String get spectrum => 'Спектр';

  @override
  String get sliders => 'Ползунки';

  @override
  String get hue => 'Оттенок';

  @override
  String get saturation => 'Насыщенность';

  @override
  String get brightness => 'Яркость';

  @override
  String get hex => 'Hex';

  @override
  String get monochromeScheme => 'Монохром';

  @override
  String get vividStyle => 'Яркий';

  @override
  String get tintedStyle => 'Тонированный';

  @override
  String get softStyle => 'Мягкий';

  @override
  String get developerMode => 'Режим разработчика';

  @override
  String get developerModeEnableTip => 'Режим разработчика включён.';

  @override
  String get messageTest => 'Тест сообщения';

  @override
  String get messageTestTip => 'Это сообщение.';

  @override
  String get crashTest => 'Тест сбоя';

  @override
  String get crashDetected => 'Обнаружен сбой';

  @override
  String crashDetectedTip(Object name) {
    return 'Приложение два раза подряд не смогло завершить запуск. Чтобы разорвать цикл, профиль $name снят с выбора, а автоматическая настройка пропущена. Вы можете выбрать его снова в любой момент.';
  }

  @override
  String get launchInterrupted => 'Запуск не завершён';

  @override
  String get launchInterruptedTip =>
      'В прошлый раз приложение неожиданно завершилось во время запуска. Автоматическая настройка для этого запуска пропущена; вы можете запустить её вручную.';

  @override
  String get clearData => 'Очистить данные';

  @override
  String get textScale => 'Масштаб текста';

  @override
  String get textScalePreview => 'Так будет выглядеть текст в приложении';

  @override
  String get followSystem => 'Как в системе';

  @override
  String get internet => 'Интернет';

  @override
  String get systemApp => 'Системные приложения';

  @override
  String get noNetworkApp => 'Приложения без сети';

  @override
  String get restoreStrategy => 'Стратегия восстановления';

  @override
  String get restoreStrategyOverride => 'Перезапись';

  @override
  String get restoreStrategyCompatible => 'Совместимость';

  @override
  String get logsTest => 'Тест логов';

  @override
  String emptyTip(Object label) {
    return 'Поле «$label» не может быть пустым';
  }

  @override
  String urlTip(Object label) {
    return 'Значение «$label» должно быть URL';
  }

  @override
  String get invalidLinkTip =>
      'Это не ссылка на подписку и не ссылка на прокси';

  @override
  String numberTip(Object label) {
    return 'Значение «$label» должно быть числом';
  }

  @override
  String numberRangeTip(Object label, Object min, Object max) {
    return 'Значение «$label» должно быть от $min до $max';
  }

  @override
  String get interval => 'Интервал';

  @override
  String existsTip(Object label) {
    return '«$label» уже существует';
  }

  @override
  String maxLengthTip(Object label, Object max) {
    return '«$label» — не более $max символов';
  }

  @override
  String get singleImport => 'По одному';

  @override
  String get batchImport => 'Массовый импорт';

  @override
  String get batchUrlInputTip => 'По одному URL на строку';

  @override
  String get batchLinkInputTip => 'По одной ссылке на строку';

  @override
  String batchPreviewTip(Object count, Object skipped) {
    return 'Будет добавлено: $count, пропущено (уже есть): $skipped';
  }

  @override
  String lineIssueTip(Object line, Object message) {
    return 'Строка $line: $message';
  }

  @override
  String singleValueTip(Object label) {
    return '«$label» — только одно значение';
  }

  @override
  String deleteTip(Object label) {
    return 'Вы уверены, что хотите удалить «$label»?';
  }

  @override
  String deleteMultipTip(Object label) {
    return 'Вы уверены, что хотите удалить выбранные элементы ($label)?';
  }

  @override
  String nullTip(Object label) {
    return 'Пока нет: $label';
  }

  @override
  String get script => 'Скрипт';

  @override
  String get color => 'Цвет';

  @override
  String get unnamed => 'Без названия';

  @override
  String get pleaseEnterScriptName => 'Введите название скрипта';

  @override
  String get mixedPort => 'Смешанный порт';

  @override
  String get socksPort => 'Порт SOCKS';

  @override
  String get redirPort => 'Порт Redir';

  @override
  String get tproxyPort => 'Порт TProxy';

  @override
  String portTip(Object label) {
    return 'Значение «$label» должно быть от 1024 до 49151';
  }

  @override
  String get portConflictTip => 'Введите другой порт';

  @override
  String get import => 'Импорт';

  @override
  String get importFile => 'Импорт из файла';

  @override
  String get importUrl => 'Импорт по URL';

  @override
  String get startFromScratch => 'С нуля';

  @override
  String details(Object label) {
    return 'Сведения: $label';
  }

  @override
  String get creationTime => 'Время создания';

  @override
  String get process => 'Процесс';

  @override
  String get host => 'Хост';

  @override
  String get destination => 'Назначение';

  @override
  String get destinationGeoIP => 'GeoIP назначения';

  @override
  String get destinationIPASN => 'ASN IP назначения';

  @override
  String get specialProxy => 'Специальный прокси';

  @override
  String get specialRules => 'Специальные правила';

  @override
  String get remoteDestination => 'Удалённое назначение';

  @override
  String get networkType => 'Тип сети';

  @override
  String get proxyChains => 'Цепочка прокси';

  @override
  String get log => 'Лог';

  @override
  String get connection => 'Соединение';

  @override
  String get request => 'Запрос';

  @override
  String get connected => 'Подключено';

  @override
  String get disconnected => 'Отключено';

  @override
  String get connecting => 'Подключение…';

  @override
  String get restartCoreTip => 'Вы уверены, что хотите перезапустить ядро?';

  @override
  String get forceRestartCoreTip =>
      'Вы уверены, что хотите принудительно перезапустить ядро?';

  @override
  String get dnsHijacking => 'Перехват DNS';

  @override
  String get coreStatus => 'Статус ядра';

  @override
  String get appendSystemDns => 'Добавлять системный DNS';

  @override
  String get editRule => 'Редактировать правило';

  @override
  String get addedRules => 'Добавленные правила';

  @override
  String get addedRulesAfterScript =>
      'Добавляются после выполнения скрипта, перед правилами профиля';

  @override
  String get controlGlobalAddedRules =>
      'Управление глобальными добавленными правилами';

  @override
  String get quickActions => 'Быстрые действия';

  @override
  String get rulePresetBlockQuic => 'Блокировать QUIC';

  @override
  String get rulePresetBlockStun => 'Блокировать STUN';

  @override
  String get rulePresetBlockDot => 'Блокировать DNS over TLS';

  @override
  String get rulePresetBlockLoopback => 'Защита от петли прокси';

  @override
  String get rulePresetSystemServicesDirect => 'Apple и Microsoft напрямую';

  @override
  String get rulePresetBittorrentDirect => 'BitTorrent напрямую';

  @override
  String get rulePresetLanDirect => 'Локальная сеть напрямую';

  @override
  String get extendScript => 'Скрипт расширения';

  @override
  String get goToConfigureScript => 'Перейти к настройке скрипта';

  @override
  String get goToConfigureAddedRules =>
      'Перейти к настройке добавленных правил';

  @override
  String get editGlobalRules => 'Редактировать глобальные правила';

  @override
  String get confirmForceCrashCore =>
      'Вы уверены, что хотите принудительно завершить ядро со сбоем?';

  @override
  String get confirmClearAllData =>
      'Вы уверены, что хотите удалить все данные?';

  @override
  String get loading => 'Загрузка…';

  @override
  String yearsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count года назад',
      many: '$count лет назад',
      few: '$count года назад',
      one: '$count год назад',
    );
    return '$_temp0';
  }

  @override
  String monthsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count месяца назад',
      many: '$count месяцев назад',
      few: '$count месяца назад',
      one: '$count месяц назад',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня назад',
      many: '$count дней назад',
      few: '$count дня назад',
      one: '$count день назад',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count часа назад',
      many: '$count часов назад',
      few: '$count часа назад',
      one: '$count час назад',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count минуты назад',
      many: '$count минут назад',
      few: '$count минуты назад',
      one: '$count минуту назад',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Только что';

  @override
  String yearsAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count г. назад',
      many: '$count л. назад',
      few: '$count г. назад',
      one: '$count г. назад',
    );
    return '$_temp0';
  }

  @override
  String monthsAgoShort(num count) {
    return '$count мес. назад';
  }

  @override
  String daysAgoShort(num count) {
    return '$count дн. назад';
  }

  @override
  String hoursAgoShort(num count) {
    return '$count ч назад';
  }

  @override
  String minutesAgoShort(num count) {
    return '$count мин назад';
  }

  @override
  String get noLongerRemind => 'Больше не напоминать';

  @override
  String get turnOn => 'Включить';

  @override
  String get turnOff => 'Выключить';

  @override
  String get vpnConfigChangeDetected =>
      'Настройки VPN изменены. Нажмите, чтобы перезапустить';

  @override
  String get restart => 'Перезапустить';

  @override
  String get speedStatistics => 'Статистика скорости';

  @override
  String get resetPageChangesTip =>
      'На этой странице есть изменения. Вы уверены, что хотите выполнить сброс?';

  @override
  String get customProfile => 'Пользовательский';

  @override
  String get customResources => 'Пользовательские';

  @override
  String get unknownNetworkError => 'Неизвестная сетевая ошибка';

  @override
  String get backupFromNewerVersion =>
      'Резервная копия создана более новой версией приложения. Обновите приложение перед восстановлением';

  @override
  String get networkTimeoutError =>
      'Время ожидания запроса истекло. Проверьте сеть или прокси и повторите попытку';

  @override
  String get networkHostLookupError =>
      'Не удалось определить адрес сервера. Проверьте правильность URL и работу DNS';

  @override
  String get monochromeIcon => 'Монохромный значок';

  @override
  String get networkConnectionError =>
      'Не удалось подключиться к серверу. Проверьте подключение к сети или настройки прокси';

  @override
  String get networkTlsError =>
      'Не удалось установить защищённое соединение. Сертификат сервера может быть недействителен, или соединение перехватывается';

  @override
  String get networkCancelledError => 'Запрос отменён';

  @override
  String networkAccessDeniedError(Object code) {
    return 'Сервер запретил доступ (HTTP $code). Возможно, ссылка устарела или учётные данные неверны';
  }

  @override
  String networkNotFoundError(Object code) {
    return 'По этому адресу ничего не найдено (HTTP $code). Проверьте правильность URL';
  }

  @override
  String get networkRateLimitedError =>
      'Слишком много запросов (HTTP 429). Подождите немного и повторите попытку';

  @override
  String networkServerError(Object code) {
    return 'На сервере произошла ошибка (HTTP $code). Повторите попытку позже';
  }

  @override
  String networkBadResponseError(Object code) {
    return 'Сервер отклонил запрос (HTTP $code)';
  }

  @override
  String networkRequestFailed(Object detail) {
    return 'Сетевой запрос не выполнен: $detail';
  }

  @override
  String get invalidBackupFile => 'Недопустимый файл резервной копии';

  @override
  String get pruneCache => 'Очистить кэш';

  @override
  String get backupAndRestore => 'Резервное копирование и восстановление';

  @override
  String get restore => 'Восстановить';

  @override
  String get restoreSuccess => 'Восстановление выполнено';

  @override
  String get restoreOnlyConfig => 'Восстановить только профили';

  @override
  String get restoreAllData => 'Восстановить все данные';

  @override
  String get addProfile => 'Добавить профиль';

  @override
  String get delayTest => 'Тест задержки';

  @override
  String get proxyGroupEmpty => 'Группа прокси пуста';

  @override
  String get confirmExitWindow =>
      'Вы уверены, что хотите закрыть текущее окно?';

  @override
  String get optional => 'Необязательно';

  @override
  String get maxFailedTimes => 'Макс. число неудач';

  @override
  String get testInterval => 'Интервал тестирования';

  @override
  String get excludeFilter => 'Фильтр исключения';

  @override
  String get expectedStatus => 'Ожидаемый статус';

  @override
  String get strategy => 'Стратегия';

  @override
  String get tolerance => 'Допуск';

  @override
  String get inputProxyGroupName => 'Введите название группы прокси';

  @override
  String get helperCorruptTip =>
      'Служба Helper недоступна, поэтому TUN-режим включить нельзя. Переустановите BestHubs.';

  @override
  String get tunAuthorizationFailed =>
      'Не удалось получить права для TUN, поэтому он выключен.';

  @override
  String get sudoPasswordTitle => 'Введите пароль для sudo';

  @override
  String coreBlockedByPolicyTip(Object code) {
    return 'Windows отказалась запускать BestHubsCore.exe (ошибка $code). Политики контроля приложений, такие как Smart App Control или AppLocker, блокируют неподписанные программы; разрешите BestHubs в этой политике или отключите её и повторите попытку.';
  }

  @override
  String get coreBlockedBySmartAppControlTip =>
      'Smart App Control в Windows заблокировал неподписанный BestHubsCore.exe. Откройте Безопасность Windows → Управление приложениями и браузером → Параметры Smart App Control, выберите «Выкл.» и снова запустите BestHubs. Повторно включить Smart App Control без переустановки Windows нельзя.';

  @override
  String get hideFromList => 'Скрыть из списка';

  @override
  String get testWhenUsed => 'Тестировать при использовании';

  @override
  String get disableUDP => 'Отключить UDP';

  @override
  String get confirmDeleteProxyGroup =>
      'Вы уверены, что хотите удалить эту группу прокси?';

  @override
  String get ruleEmpty => 'Правило пусто';

  @override
  String get inputRuleContent => 'Введите содержимое правила';

  @override
  String get ruleSet => 'Набор правил';

  @override
  String get selectRuleSet => 'Выберите набор правил';

  @override
  String get splitStrategy => 'Стратегия распределения';

  @override
  String get selectSplitStrategy => 'Выберите стратегию распределения';

  @override
  String get noResolveHostname => 'Не разрешать имя хоста';

  @override
  String get matchSourceIp => 'Сопоставлять IP источника';

  @override
  String get basicInfo => 'Основная информация';

  @override
  String get additionalParameters => 'Дополнительные параметры';

  @override
  String get proxyType => 'Тип прокси';

  @override
  String get basicStrategy => 'Базовые политики';

  @override
  String get editProxy => 'Редактировать прокси';

  @override
  String get addNodes => 'Добавить узлы';

  @override
  String get addProxyGroup => 'Добавить группу прокси';

  @override
  String get editProxyGroup => 'Редактировать группу прокси';

  @override
  String get iconUrl => 'URL значка';

  @override
  String get iconRecords => 'История значков';

  @override
  String get custom => 'Вручную';

  @override
  String get ruleActionDomainDesc => 'Сопоставить полный домен';

  @override
  String get ruleActionDomainSuffixDesc => 'Сопоставить суффикс домена';

  @override
  String get ruleActionDomainKeywordDesc =>
      'Сопоставить ключевое слово в домене';

  @override
  String get ruleActionDomainRegexDesc =>
      'Сопоставить по регулярному выражению домена';

  @override
  String get ruleActionDomainWildcardDesc =>
      'Сопоставление по маске; поддерживаются только * и ?';

  @override
  String get ruleActionGeositeDesc => 'Сопоставить домены из Geosite';

  @override
  String get ruleActionIpCidrDesc => 'Сопоставить диапазон IP-адресов';

  @override
  String get ruleActionIpCidr6Desc =>
      'Сопоставить диапазон IP-адресов; IP-CIDR6 — просто псевдоним';

  @override
  String get ruleActionIpSuffixDesc => 'Сопоставить диапазон суффиксов IP';

  @override
  String get ruleActionIpAsnDesc => 'Сопоставить ASN, которой принадлежит IP';

  @override
  String get ruleActionGeoipDesc => 'Сопоставить код страны IP-адреса';

  @override
  String get ruleActionSrcGeoipDesc => 'Сопоставить код страны IP источника';

  @override
  String get ruleActionSrcIpAsnDesc => 'Сопоставить ASN IP источника';

  @override
  String get ruleActionSrcIpCidrDesc =>
      'Сопоставить диапазон IP-адресов источника';

  @override
  String get ruleActionSrcIpSuffixDesc =>
      'Сопоставить диапазон суффиксов IP источника';

  @override
  String get ruleActionDstPortDesc => 'Сопоставить диапазон портов назначения';

  @override
  String get ruleActionSrcPortDesc => 'Сопоставить диапазон портов источника';

  @override
  String get ruleActionInPortDesc => 'Сопоставить входящий порт';

  @override
  String get ruleActionInTypeDesc => 'Сопоставить тип входящего подключения';

  @override
  String get ruleActionInUserDesc =>
      'Сопоставить имя пользователя входящего подключения; несколько имён разделяются /';

  @override
  String get ruleActionInNameDesc => 'Сопоставить имя входящего подключения';

  @override
  String get ruleActionRematchNameDesc =>
      'Сопоставить имя повторного сопоставления; несколько имён разделяются /';

  @override
  String get ruleActionProcessPathDesc =>
      'Сопоставить по полному пути процесса';

  @override
  String get ruleActionProcessPathRegexDesc =>
      'Сопоставить по регулярному выражению пути процесса';

  @override
  String get ruleActionProcessPathWildcardDesc =>
      'Сопоставить по маске пути процесса; поддерживаются только * и ?';

  @override
  String get ruleActionProcessNameDesc =>
      'Сопоставить по имени процесса; на Android соответствует имени пакета';

  @override
  String get ruleActionProcessNameRegexDesc =>
      'Сопоставить по регулярному выражению имени процесса; на Android соответствует имени пакета';

  @override
  String get ruleActionProcessNameWildcardDesc =>
      'Сопоставить по маске имени процесса; поддерживаются только * и ?';

  @override
  String get ruleActionUidDesc => 'Сопоставить Linux USER ID';

  @override
  String get ruleActionNetworkDesc => 'Сопоставить TCP или UDP';

  @override
  String get ruleActionDscpDesc =>
      'Сопоставить метку DSCP (только для входящих tproxy UDP)';

  @override
  String get ruleActionRuleSetDesc =>
      'Ссылка на набор правил; требуется настроить rule-providers';

  @override
  String get ruleActionAndDesc => 'Логическое правило AND';

  @override
  String get ruleActionOrDesc => 'Логическое правило OR';

  @override
  String get ruleActionNotDesc => 'Логическое правило NOT';

  @override
  String get ruleActionSubRuleDesc =>
      'Переход к подправилу; обратите внимание на скобки';

  @override
  String get ruleActionMatchDesc =>
      'Сопоставляет все запросы, условия не нужны';

  @override
  String get contentNotEmpty => 'Содержимое не может быть пустым';

  @override
  String get splitStrategyNotEmpty =>
      'Стратегия распределения не может быть пустой';

  @override
  String get timeout => 'Тайм-аут';

  @override
  String get delayFailed => 'Сбой';

  @override
  String invalidSubRule(Object subRule) {
    return '$subRule — недопустимый SUB_RULE';
  }

  @override
  String invalidPolicy(Object target) {
    return '$target — недопустимая политика';
  }

  @override
  String invalidProxyProvider(Object providerName) {
    return '$providerName — недопустимый провайдер прокси';
  }

  @override
  String invalidRuleSet(Object ruleSet) {
    return '$ruleSet — недопустимый набор правил';
  }

  @override
  String get invalidNetworkContent => 'Поддерживаются только tcp и udp';

  @override
  String get invalidRangeContent =>
      'Введите числа или диапазоны, например 80 или 8000-9000, через /';

  @override
  String get invalidDscpContent => 'Метка DSCP не может превышать 63';

  @override
  String get invalidCidrContent =>
      'Введите диапазон IP в формате CIDR, например 192.168.0.0/16';

  @override
  String get invalidPortRangeContent =>
      'Введите порт или диапазон, например 443 или 8000-9000';

  @override
  String get invalidHostContent => 'Введите домен или IP-адрес';

  @override
  String get invalidListenContent =>
      'Введите адрес и порт, например 0.0.0.0:1053';

  @override
  String invalidProxy(Object proxyName) {
    return '$proxyName — недопустимый прокси';
  }

  @override
  String get locationPermissionRequired => 'Требуется разрешение на геолокацию';

  @override
  String locationPermissionGuide(Object appName) {
    return '1. Откройте Системные настройки > Конфиденциальность и безопасность\n2. Выберите Службы геолокации\n3. Найдите и отметьте $appName в списке\n\nПосле настройки вернитесь в приложение и продолжайте работу. Спасибо за сотрудничество.';
  }

  @override
  String get prerequisites => 'Предварительные условия';

  @override
  String get ignoreBatteryOptimization => 'Игнорировать оптимизацию батареи';

  @override
  String get locationPermission => 'Разрешение на геолокацию';

  @override
  String get locationPermissionDesc =>
      'По требованию системы для получения имени сети Wi-Fi необходимо разрешение на геолокацию. На Android выберите «Разрешить всегда», иначе имя сети Wi-Fi нельзя получить, пока приложение в фоне.';

  @override
  String get excludeSsids => 'Исключённые SSID';

  @override
  String get excludeSsidsDesc =>
      'При подключении к Wi-Fi с исключённым SSID состояние работы приложения переключается автоматически.';

  @override
  String get ssidsEmpty => 'Список SSID пуст';

  @override
  String get onDemand => 'По условию';

  @override
  String get locationPermissionDeniedMessage =>
      'Разрешение на геолокацию отклонено, поэтому невозможно получить имя текущей сети Wi-Fi. Включите разрешение на геолокацию вручную в системных настройках.';

  @override
  String get addSsid => 'Добавить SSID';

  @override
  String get editSsid => 'Изменить SSID';

  @override
  String get authorized => 'Разрешено';

  @override
  String get tapToAuthorize => 'Нажмите, чтобы разрешить';

  @override
  String get suspended => 'Приостановлено…';

  @override
  String get resourceUpdateInterval => 'Интервал автообновления';

  @override
  String get resourceUpdateIntervalTip =>
      'Интервал автообновления должен быть больше 0';

  @override
  String get hours => 'часов';

  @override
  String get minutes => 'минут';

  @override
  String get geoResources => 'Geo';

  @override
  String geoSkipped(Object name) {
    return '$name: уже последняя версия';
  }

  @override
  String geoUpdated(Object name) {
    return '$name: обновлено';
  }

  @override
  String secondsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count секунды',
      many: '$count секунд',
      few: '$count секунды',
      one: '$count секунда',
    );
    return '$_temp0';
  }

  @override
  String proxiesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label прокси',
    );
    return '$_temp0';
  }

  @override
  String rulesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label правила',
      many: '$label правил',
      few: '$label правила',
      one: '$label правило',
    );
    return '$_temp0';
  }

  @override
  String proxyGroupsCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label группы прокси',
      many: '$label групп прокси',
      few: '$label группы прокси',
      one: '$label группа прокси',
    );
    return '$_temp0';
  }

  @override
  String get changelogBreaking => 'Важные изменения';

  @override
  String get changelogFeatures => 'Новые функции';

  @override
  String get changelogFixes => 'Исправления';

  @override
  String get changelogPerformance => 'Производительность';

  @override
  String get changelogReverts => 'Откаты';

  @override
  String get close => 'Закрыть';

  @override
  String get back => 'Назад';

  @override
  String get minimize => 'Свернуть';

  @override
  String get maximize => 'Развернуть';

  @override
  String get unmaximize => 'Свернуть в окно';

  @override
  String get pinWindow => 'Закрепить поверх всех окон';

  @override
  String get unpinWindow => 'Открепить окно';

  @override
  String get exitFullScreen => 'Выйти из полноэкранного режима';

  @override
  String get torch => 'Фонарик';

  @override
  String get pickFromAlbum => 'Выбрать из галереи';

  @override
  String get scrollToSelected => 'Прокрутить к выбранному';

  @override
  String get showMore => 'Развернуть';

  @override
  String get showLess => 'Свернуть';

  @override
  String get previousMatch => 'Предыдущее совпадение';

  @override
  String get nextMatch => 'Следующее совпадение';

  @override
  String get clearSearch => 'Очистить поиск';

  @override
  String get noSearchResults => 'Ничего не найдено';

  @override
  String get noActiveConnections => 'Нет активных соединений';

  @override
  String get noFailedConnections => 'Нет соединений со сбоем';

  @override
  String get noFailedDnsQueries => 'Нет DNS-запросов со сбоем';

  @override
  String get noCachedDnsQueries => 'Нет DNS-запросов, отвеченных из кэша';

  @override
  String get noFailedHttpRequests => 'Нет HTTP-запросов со сбоем';

  @override
  String get noRewrittenHttpRequests => 'Нет изменённых HTTP-запросов';

  @override
  String get showPassword => 'Показать пароль';

  @override
  String get hidePassword => 'Скрыть пароль';

  @override
  String get authorize => 'Разрешить';

  @override
  String get installedAppsPermissionRequired =>
      'Требуется разрешение на список приложений';

  @override
  String get installedAppsPermissionDesc =>
      'Эта система не выдаёт список установленных приложений без разрешения. Предоставьте его, чтобы настроить прокси для отдельных приложений.';

  @override
  String get installedAppsPermissionDeniedMessage =>
      'Разрешение на список приложений отклонено, поэтому установленные приложения недоступны. Предоставьте его вручную в системных настройках.';

  @override
  String get outboundIp => 'Исходящий IP';

  @override
  String get ipAddress => 'IP-адрес';

  @override
  String get ipQualityLevel => 'Уровень';

  @override
  String get ipQualityGood => 'Хороший';

  @override
  String get ipQualityNormal => 'Обычный';

  @override
  String get ipQualityRisky => 'Рискованный';

  @override
  String get ipType => 'Тип';

  @override
  String get ipTypeResidential => 'Домашний';

  @override
  String get ipTypeMobile => 'Мобильная сеть';

  @override
  String get ipTypeBusiness => 'Бизнес';

  @override
  String get ipTypeHosting => 'Дата-центр';

  @override
  String get ipFlags => 'Метки';

  @override
  String get ipFlagProxy => 'Прокси';

  @override
  String get ipFlagVpn => 'VPN';

  @override
  String get ipFlagTor => 'Tor';

  @override
  String get ipFlagAbuser => 'Злоупотребления';

  @override
  String get ipOrganization => 'Организация';

  @override
  String get ipAsn => 'ASN';

  @override
  String get ipQualitySource => 'Источник ответа';

  @override
  String get ipQualitySources => 'Источники';

  @override
  String get ipQualityFailed => 'Не удалось определить тип IP';

  @override
  String get ipQualityRetry => 'Проверить снова';

  @override
  String get ipSourceNoType => 'Тип не определён';

  @override
  String get ipSourceRateLimited => 'Лимит запросов';

  @override
  String get ipSourceIpMismatch => 'Другой исходящий IP';

  @override
  String get hideIp => 'Скрыть IP';

  @override
  String get editorUnavailable => 'Редактор недоступен';

  @override
  String get replace => 'Заменить';

  @override
  String get replaceAll => 'Заменить все';

  @override
  String get cameraPermissionRequired => 'Требуется доступ к камере';

  @override
  String get cameraPermissionDesc =>
      'Разрешите доступ к камере в системных настройках, чтобы сканировать QR-коды, или выберите изображение QR-кода из галереи.';

  @override
  String get cameraUnavailable => 'Камера недоступна';

  @override
  String get retry => 'Повторить';

  @override
  String get invalidProfileQrcode =>
      'Этот QR-код не содержит ссылку на профиль';

  @override
  String get dnsQueries => 'DNS-запросы';

  @override
  String get recordType => 'Тип записи';

  @override
  String get answers => 'Ответы';

  @override
  String get responseCode => 'Код ответа';

  @override
  String get error => 'Ошибка';

  @override
  String get initiator => 'Инициатор';

  @override
  String get cache => 'Кэш';

  @override
  String get yes => 'Да';

  @override
  String get no => 'Нет';

  @override
  String get nonTextProviderFile =>
      'Этот внешний ресурс не является текстовым файлом';

  @override
  String get addCustomProxy => 'Добавить прокси';

  @override
  String get definitionNotMap =>
      'Конфигурация должна быть YAML-словарём с полями name и type';

  @override
  String get ruleTextInvalid =>
      'Правило должно начинаться с поддерживаемого типа, например DOMAIN,example.com,DIRECT';

  @override
  String get ruleListInvalid =>
      'Правила должны быть YAML-списком, по одному правилу в элементе, например - DOMAIN,example.com,DIRECT';

  @override
  String get shareLinksInvalid => 'Не удалось прочитать прокси из ссылок';

  @override
  String shareLinkUnreadable(Object link) {
    return 'Не удалось прочитать прокси из $link';
  }

  @override
  String proxiesProfileLabel(Object name, Object count) {
    return '$name и другие ($count прокси)';
  }

  @override
  String get singleShareLinkOnly =>
      'Здесь укажите одну ссылку, несколько можно задать в быстром редактировании списка';

  @override
  String get username => 'Имя пользователя';

  @override
  String get emptyFallback => 'Резерв для пустой группы';

  @override
  String get defaultSelected => 'Выбор по умолчанию';

  @override
  String get hashByInUser => 'Хешировать по пользователю входящего подключения';

  @override
  String get appProxiesEmpty => 'Нет локальных прокси';

  @override
  String get nodes => 'Узлы';

  @override
  String get localProxies => 'Локальные прокси';

  @override
  String get customIssueEmptyName => 'Имя не задано';

  @override
  String customIssueReservedName(Object name) {
    return '$name — встроенное имя политики, его нельзя использовать';
  }

  @override
  String customIssueDuplicateName(Object name) {
    return 'Имя $name уже занято другим прокси или группой прокси';
  }

  @override
  String customIssueCoreRejected(Object message) {
    return 'Ядро не может разобрать этот прокси: $message';
  }

  @override
  String customIssueMissingProxies(Object names) {
    return 'Эти прокси или политики не существуют: $names';
  }

  @override
  String customIssueMissingProviders(Object names) {
    return 'Эти провайдеры прокси не существуют: $names';
  }

  @override
  String get customIssueNoProxySource =>
      'Не выбраны ни прокси, ни провайдеры прокси, поэтому ядро отклонит эту группу';

  @override
  String customIssueGroupLoop(Object path) {
    return 'Группы прокси ссылаются друг на друга по кругу: $path';
  }

  @override
  String customIssueInvalidEmptyFallback(Object name) {
    return 'Резервом для пустой группы может быть только прокси, а $name не существует или является группой прокси';
  }

  @override
  String customIssueInvalidFilter(Object name, Object message) {
    return '$name: недопустимое регулярное выражение: $message';
  }

  @override
  String customIssueMissingDialer(Object name) {
    return 'Прокси для подключения $name не существует';
  }

  @override
  String customIssueDialerLoop(Object proxy, Object target) {
    return '$proxy подключается через $target, а $target снова ведёт к $proxy, поэтому подключение зацикливается';
  }

  @override
  String dialerProxyLoopStopped(Object name) {
    return 'Подключение через $name ведёт обратно к прокси, который его использует, поэтому соединение остановлено';
  }

  @override
  String customIssuesSummary(Object count) {
    return 'Проблем: $count, применение профиля может завершиться ошибкой';
  }

  @override
  String providerInUse(Object label, Object profiles) {
    return '«$label» всё ещё используется профилями: $profiles. После удаления они будут работать неправильно. Вы уверены, что хотите удалить его?';
  }

  @override
  String proxyGroupInUse(Object label) {
    return 'На «$label» всё ещё ссылаются правила, группы прокси, прокси для подключения, DNS или NTP этого профиля, и после удаления эти ссылки перестанут работать. Вы уверены, что хотите удалить её?';
  }

  @override
  String proxiesRemovedTip(Object removed) {
    return 'Будут удалены прокси: $removed. Строка с изменённым именем считается новым прокси, а пользовательские профили, ссылающиеся на удалённые, пометят их как отсутствующие. Применить?';
  }

  @override
  String proxiesReplacedTip(Object removed, Object added) {
    return 'Будут удалены прокси: $removed. Будут добавлены: $added. Строка с изменённым именем считается новым прокси, а пользовательские профили, ссылающиеся на удалённые, пометят их как отсутствующие. Применить?';
  }

  @override
  String get fontSize => 'Размер';

  @override
  String get large => 'Крупный';

  @override
  String get extraLarge => 'Очень крупный';

  @override
  String get switchProfile => 'Сменить профиль';

  @override
  String get lastUpdated => 'Последнее обновление';

  @override
  String get filters => 'Фильтры';

  @override
  String get label => 'Метка';

  @override
  String get regex => 'Регулярное выражение';

  @override
  String get matchCase => 'Учитывать регистр';

  @override
  String get iconSets => 'Наборы значков';

  @override
  String get invalidIconSet => 'Это не набор значков';

  @override
  String get recommendedIcons => 'Рекомендуемые';

  @override
  String get localImage => 'Локальное изображение';

  @override
  String get iconSetsEmptyTip =>
      'Наборов значков пока нет. Добавьте их в разделе «Ресурсы пользовательских профилей → Наборы значков»';

  @override
  String get outbound => 'Исходящие';

  @override
  String get strictRoute => 'Строгая маршрутизация';

  @override
  String get congestionController => 'Управление перегрузкой TCP';

  @override
  String get congestionControllerDesc =>
      'Управление перегрузкой TCP действует только со стеком mips.';

  @override
  String get routeExcludeAddress => 'Исключённые адреса маршрутов';

  @override
  String get keepAliveIdle => 'Простой TCP keep-alive';

  @override
  String get disableKeepAlive => 'Отключить TCP keep-alive';

  @override
  String get routingMark => 'Метка маршрутизации';

  @override
  String get strictRouteDesc =>
      'При выключенном IPv6 строгая маршрутизация блокирует IPv6-соединения этого устройства.';

  @override
  String get initFailed => 'Не удалось запустить';

  @override
  String get initFailedTip =>
      'При запуске BestHubs произошла ошибка, и работа не может быть продолжена. Скопируйте подробности, чтобы сообщить о проблеме. Если ошибка повторяется, очистка данных обычно позволяет снова запустить приложение.';

  @override
  String get errorDetails => 'Подробности ошибки';

  @override
  String get stackTrace => 'Трассировка стека';

  @override
  String get clearDataAndExitTip =>
      'Все профили, настройки и локальные данные будут удалены, после чего приложение закроется. Откройте его снова, чтобы начать заново.';

  @override
  String clearDataFailed(Object detail) {
    return 'Не удалось очистить данные: $detail';
  }

  @override
  String get bypassPrivateRoute => 'Обходить частные адреса';

  @override
  String get disableIcmpForwarding => 'Отключить пересылку ICMP';

  @override
  String get disableIcmpForwardingDesc =>
      'При отключённой пересылке ICMP ping больше не показывает реальную задержку.';

  @override
  String get excludeInterface => 'Исключённые интерфейсы';

  @override
  String get includeInterface => 'Включённые интерфейсы';

  @override
  String get includeInterfaceDesc =>
      'После этого исключённые интерфейсы больше не действуют.';

  @override
  String get includeUid => 'Включённые ID пользователей';

  @override
  String get excludeUid => 'Исключённые ID пользователей';

  @override
  String get excludeSrcPort => 'Исключённые исходные порты';

  @override
  String get excludeDstPort => 'Исключённые порты назначения';

  @override
  String get udpTimeout => 'Тайм-аут UDP';

  @override
  String get udpTimeoutDesc =>
      'Тайм-аут UDP задаётся в секундах и действует только со стеками gvisor, system и mixed.';

  @override
  String get dnsHijackDesc =>
      'Без этого параметра TUN перехватывает все DNS-запросы на порт 53 (any:53).';

  @override
  String get tunOverrideDesc =>
      'Добавленные параметры переопределяют все профили; собственные параметры пользовательского профиля важнее.';

  @override
  String get generalOverrideDesc =>
      'Добавленные параметры заменяют настройки всех профилей.';

  @override
  String get profileTunSettingsDesc =>
      'Только для этого профиля; важнее переопределений TUN в настройках сети.';

  @override
  String settingsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count настройки',
      many: '$count настроек',
      few: '$count настройки',
      one: '$count настройка',
    );
    return '$_temp0';
  }

  @override
  String sectionsInEffect(Object count) {
    return 'Действуют: $count';
  }

  @override
  String itemsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count элемента',
      many: '$count элементов',
      few: '$count элемента',
      one: '$count элемент',
    );
    return '$_temp0';
  }

  @override
  String get additionalPrefix => 'Префикс имени';

  @override
  String get additionalSuffix => 'Суффикс имени';

  @override
  String get skipCertVerify => 'Пропускать проверку сертификата';

  @override
  String get ipVersion => 'Версия IP';

  @override
  String get addFilters => 'Добавить фильтры';

  @override
  String failedItem(Object label, Object message) {
    return '$label: $message';
  }

  @override
  String failedCount(Object count) {
    return 'Ошибок: $count. Нажмите, чтобы посмотреть';
  }

  @override
  String get importConfigInvalid =>
      'Этот файл не является конфигурацией, которую можно импортировать';

  @override
  String get importConfigReplaceTip =>
      'Импорт заменит текущие группы прокси, правила и настройки этого профиля';

  @override
  String get networkName => 'Имя сети';

  @override
  String get networkSecret => 'Секрет сети';

  @override
  String get peers => 'Пиры';

  @override
  String get virtualIpv4 => 'Виртуальный IPv4';

  @override
  String get hostname => 'Имя хоста';

  @override
  String get exitNodes => 'Выходные узлы';

  @override
  String get cipher => 'Шифр';

  @override
  String get protocol => 'Протокол';

  @override
  String get protocolParam => 'Параметр протокола';

  @override
  String get obfs => 'Обфускация';

  @override
  String get obfsParam => 'Параметр обфускации';

  @override
  String get obfsPassword => 'Пароль обфускации';

  @override
  String get obfsMode => 'Режим обфускации';

  @override
  String get obfsHost => 'Хост обфускации';

  @override
  String get plugin => 'Плагин';

  @override
  String get pluginMode => 'Режим плагина';

  @override
  String get pluginHost => 'Хост плагина';

  @override
  String get pluginPath => 'Путь плагина';

  @override
  String get pluginUsername => 'Имя пользователя плагина';

  @override
  String get pluginPassword => 'Пароль плагина';

  @override
  String get pluginCipher => 'Шифр плагина';

  @override
  String get privateKey => 'Закрытый ключ';

  @override
  String get publicKey => 'Открытый ключ';

  @override
  String get privateKeyPassphrase => 'Пароль закрытого ключа';

  @override
  String get preSharedKey => 'Общий ключ';

  @override
  String get secretKey => 'Ключ';

  @override
  String get transport => 'Транспорт';

  @override
  String get uploadBandwidth => 'Скорость отдачи';

  @override
  String get downloadBandwidth => 'Скорость загрузки';

  @override
  String get protocolVersion => 'Версия протокола';

  @override
  String get portHopping => 'Перескок портов';

  @override
  String get hopInterval => 'Интервал перескока';

  @override
  String get congestionControl => 'Управление перегрузкой';

  @override
  String get udpRelayMode => 'Режим ретрансляции UDP';

  @override
  String get allowedIps => 'Разрешённые IP';

  @override
  String get remoteDnsResolve => 'Удалённое разрешение DNS';

  @override
  String get clientFingerprint => 'Отпечаток клиента';

  @override
  String get requestHeaders => 'Заголовки запроса';

  @override
  String transportHeaders(Object transport) {
    return 'Заголовки $transport';
  }

  @override
  String get required => 'Обязательно';

  @override
  String get ageSecretKey => 'Секретный ключ age';

  @override
  String get ageEncryptedProfile => 'Зашифрованный профиль';

  @override
  String get ageSecretKeyRequiredTip =>
      'Профиль зашифрован с помощью age, для расшифровки нужен секретный ключ age';

  @override
  String get currentOutboundDesc => 'Содержит кнопку запуска, удалить нельзя';

  @override
  String get running => 'Работает';

  @override
  String get root => 'Root';

  @override
  String get notRunning => 'Не запущено';

  @override
  String trafficPeak(Object value) {
    return 'Пик $value';
  }

  @override
  String trafficTotal(Object value) {
    return 'Всего $value';
  }

  @override
  String get ipQualityShort => 'Качество';

  @override
  String get ipTypeUnknown => 'Тип неизвестен';

  @override
  String get tapIconToRetry => 'Нажмите на значок, чтобы повторить';

  @override
  String get networkTakeover => 'Перехват трафика';

  @override
  String portValue(Object port) {
    return 'Порт $port';
  }

  @override
  String serviceAbnormalCount(num count) {
    return 'Проблем: $count';
  }

  @override
  String get serviceAllAvailable => 'Все доступны';

  @override
  String get serviceShownOnDashboard => 'Показан на панели';

  @override
  String groupTimeoutCount(Object count) {
    return 'Тайм-аут: $count';
  }

  @override
  String get groupCountUnit => 'групп';

  @override
  String groupCount(num count) {
    return 'Групп: $count';
  }

  @override
  String get proxyGroupsAfterStart =>
      'Группы появятся здесь после запуска ядра';

  @override
  String get usedShort => 'использовано';

  @override
  String profileUpdatedAt(Object time) {
    return 'Обновлено $time';
  }

  @override
  String profileExpiresIn(Object date, num days) {
    return 'Истекает $date, осталось дней: $days';
  }

  @override
  String profileDaysLeft(num days) {
    return 'Осталось дней: $days';
  }

  @override
  String get target => 'Цель';

  @override
  String get outboundExit => 'Выход';

  @override
  String get duration => 'Длительность';

  @override
  String get traffic => 'Трафик';

  @override
  String get totalDownload => 'Загружено';

  @override
  String get totalUpload => 'Отдано';

  @override
  String get initiatorShort => 'Источник';

  @override
  String get result => 'Результат';

  @override
  String get elapsed => 'Время';

  @override
  String get connectionStats => 'Статистика подключений';

  @override
  String get connectionStatsDesc => 'Подключения, запросы и DNS-запросы';

  @override
  String get memoryInfoDesc => 'Память приложения и ядра';

  @override
  String get editDashboard => 'Изменить панель';

  @override
  String get done => 'Готово';

  @override
  String get dashboardAddableSection => 'Можно добавить';

  @override
  String customImportDroppedSubRules(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Пользовательские профили не поддерживают подправила, поэтому отброшено $label правила SUB-RULE',
      many:
          'Пользовательские профили не поддерживают подправила, поэтому отброшено $label правил SUB-RULE',
      few:
          'Пользовательские профили не поддерживают подправила, поэтому отброшено $label правила SUB-RULE',
      one:
          'Пользовательские профили не поддерживают подправила, поэтому отброшено $label правило SUB-RULE',
    );
    return '$_temp0';
  }

  @override
  String get autoInclude => 'Автоматическое включение';

  @override
  String get allReferencedProxies => 'Все используемые прокси';

  @override
  String get allReferencedProxyProviders =>
      'Все используемые провайдеры прокси';

  @override
  String get clearDnsCache => 'Очистить кэш DNS';

  @override
  String get dnsCacheCleared => 'Кэш DNS очищен';

  @override
  String get clearDnsCacheFailed => 'Не удалось очистить кэш DNS';

  @override
  String get select => 'Выбрать';

  @override
  String get preferred => 'Предпочтительный';

  @override
  String get addToLocalProxies => 'Добавить в локальные прокси';

  @override
  String addedToLocalProxies(Object name) {
    return '«$name» добавлен в локальные прокси';
  }

  @override
  String alreadyInLocalProxies(Object name) {
    return '«$name» уже есть в локальных прокси';
  }

  @override
  String get mitm => 'MITM';

  @override
  String get httpsDecryption => 'Расшифровка HTTPS';

  @override
  String get httpCapture => 'Захват HTTP';

  @override
  String get httpCaptureNoHosts =>
      'Ничего не записывается, пока в «Имя хоста» не добавлены хосты.';

  @override
  String get httpCaptureLimit => 'Максимум записей';

  @override
  String get httpCaptureMemoryOnly => 'Хранится только в памяти';

  @override
  String get httpRequests => 'HTTP-запросы';

  @override
  String httpRequestCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count HTTP-запроса',
      many: '$count HTTP-запросов',
      few: '$count HTTP-запроса',
      one: '$count HTTP-запрос',
    );
    return '$_temp0';
  }

  @override
  String latestHttpRequest(String request) {
    return 'Последний: $request';
  }

  @override
  String get httpRequestsMissing =>
      'Запросы, отправленные до включения захвата или уже удалённые, не показаны.';

  @override
  String get noHttpRequests => 'Запросов пока нет';

  @override
  String get noHttpRequestsHint =>
      'Это соединение расшифровано, и его HTTP-запросы появятся здесь';

  @override
  String get httpRequestCleared => 'Запись этого запроса удалена';

  @override
  String get httpCaptureOff => 'Захват выключен';

  @override
  String get inProgress => 'Выполняется';

  @override
  String get method => 'Метод';

  @override
  String get originalUrl => 'Исходный URL';

  @override
  String get httpTiming => 'Время';

  @override
  String get httpWaiting => 'Ожидание ответа';

  @override
  String get httpReceiving => 'Получение';

  @override
  String get requestBody => 'Тело запроса';

  @override
  String get response => 'Ответ';

  @override
  String get responseBody => 'Тело ответа';

  @override
  String get responseHeaders => 'Заголовки ответа';

  @override
  String get matchedRules => 'Сработавшие правила';

  @override
  String get overview => 'Обзор';

  @override
  String get viewAll => 'Показать всё';

  @override
  String get copyAsBase64 => 'Копировать как Base64';

  @override
  String get copyAsCurl => 'Копировать как cURL';

  @override
  String get closeConnection => 'Закрыть соединение';

  @override
  String get copyHost => 'Копировать хост';

  @override
  String get copyDestination => 'Копировать адрес назначения';

  @override
  String get copyRequest => 'Копировать запрос';

  @override
  String get copyResponse => 'Копировать ответ';

  @override
  String get copyResponseBody => 'Копировать тело ответа';

  @override
  String get httpBodyProtobufGuess =>
      'Прочитано как Protobuf без схемы: только номера полей, типы предполагаемые.';

  @override
  String get exportHar => 'Экспорт HAR';

  @override
  String get mitmAddRejectRule => 'Добавить правило блокировки';

  @override
  String get mitmAddMapLocalRule => 'Добавить правило локальной подмены';

  @override
  String get httpExportPrivateTitle => 'Содержит личные данные';

  @override
  String get httpExportPrivate =>
      'Запрос может содержать cookie, токены, пароли и данные форм. Проверьте, что и кому вы передаёте.';

  @override
  String get mitmRuleCopiedForStash =>
      'Этот модуль — переопределение Stash, поэтому правило скопировано, добавьте его вручную.';

  @override
  String get binaryData => 'Двоичные данные';

  @override
  String get httpBodyNotKept => 'Не записано: не хватало памяти.';

  @override
  String get httpBodyTruncated => 'Записано только начало тела.';

  @override
  String httpBodyUndecoded(Object encoding) {
    return 'Не удалось декодировать $encoding, показаны данные в том виде, в каком они были переданы.';
  }

  @override
  String get mitmEnableTip =>
      'BestHubs сможет читать всё, что отправляется на расшифровываемые узлы, включая cookie и пароли. Включайте только для узлов, которые нужно перезаписывать.';

  @override
  String get generateCertificate => 'Создать сертификат';

  @override
  String get regenerateCertificate => 'Пересоздать сертификат';

  @override
  String get regenerateCertificateTip =>
      'Новый сертификат заменит текущий; BestHubs по возможности удалит текущий из доверенных корневых сертификатов этого устройства. На каждое другое устройство, доверяющее текущему, нужно установить новый.';

  @override
  String get exportCertificate => 'Экспортировать сертификат';

  @override
  String get installCertificate => 'Установить в систему';

  @override
  String get installCertificateSuccess => 'Сертификат установлен';

  @override
  String validUntil(Object date) {
    return 'Действителен до $date';
  }

  @override
  String get mitmCertificateExportTip =>
      'Экспортируйте его и добавьте в доверенные на устройствах, трафик которых нужно расшифровывать.';

  @override
  String get mitmTrustReady => 'Доверенный';

  @override
  String get mitmTrustUntrusted => 'Доверие неполное';

  @override
  String get mitmTrustNotInstalled => 'Не установлен';

  @override
  String get mitmTrustChecking => 'Проверка…';

  @override
  String get mitmCertificateAndroidReadyTip =>
      'Расшифровываются только приложения, доверяющие пользовательским сертификатам, в основном браузеры.';

  @override
  String get mitmAndroidRootDesc =>
      'Без root расшифровываются только приложения, доверяющие пользовательским сертификатам.';

  @override
  String get mitmCertificateLinuxTip =>
      'В браузеры из Flatpak экспортированный сертификат нужно импортировать вручную.';

  @override
  String mitmCertutilMissing(Object command) {
    return 'Chrome и Firefox используют собственные хранилища сертификатов, для которых нужен certutil: $command';
  }

  @override
  String mitmMissingStores(Object stores) {
    return 'Ещё не добавлен в: $stores';
  }

  @override
  String get httpRequestsReadFailed => 'Не удалось прочитать запросы';

  @override
  String get requestBodyReadFailed => 'Не удалось прочитать тело запроса';

  @override
  String get responseBodyReadFailed => 'Не удалось прочитать тело ответа';

  @override
  String mitmGrpcOverLimit(Object size) {
    return 'После распаковки больше $size МБ; показаны сжатые данные';
  }

  @override
  String mitmUntrustedStores(Object stores) {
    return 'Установлен, но не доверен в: $stores';
  }

  @override
  String get mitmSystemStoreFailed =>
      'Не удалось добавить сертификат в доверенные корневые сертификаты системы';

  @override
  String get mitmRootUntilReboot =>
      'Не найден Magisk, KernelSU или APatch, чтобы сохранить сертификат. После перезагрузки устройства установите его снова.';

  @override
  String get mitmRootPendingReboot =>
      'Сертификат начнёт действовать после перезагрузки устройства.';

  @override
  String get mitmInstallSystemCaTip =>
      'Обнаружен root: сертификат будет добавлен в доверенные сертификаты системы как модуль Magisk, KernelSU или APatch «BestHubs MITM CA». После этого ему будут доверять все приложения устройства, а любой, у кого есть его закрытый ключ, сможет расшифровать HTTPS-трафик устройства. Чтобы отменить это, создайте сертификат заново или удалите модуль в root-менеджере и перезагрузите устройство. Если в root отказано, сертификат будет установлен как пользовательский.';

  @override
  String get mitmInstallUserCaTip =>
      'Root не обнаружен: сертификат можно установить только как пользовательский. Расшифровываются только приложения, доверяющие пользовательским сертификатам, в основном браузеры; остальные не смогут подключиться к указанным узлам, поэтому не указывайте их узлы. Начиная с Android 11 установку нужно завершить вручную в настройках системы.';

  @override
  String mitmCertificateSavedTip(Object fileName) {
    return 'Файл $fileName сохранён в «Загрузки». Установите его в настройках: Безопасность › Шифрование и учётные данные › Установка сертификата › Сертификат ЦС.';
  }

  @override
  String get openSettings => 'Открыть настройки';

  @override
  String mitmRemoveOldCertificateTip(Object name) {
    return 'Удалите старый сертификат $name в настройках: Безопасность › Шифрование и учётные данные › Надёжные учётные данные › Пользователь, затем установите новый.';
  }

  @override
  String mitmOldCertificateLeftTip(Object name) {
    return 'Не удалось удалить старый сертификат $name. Удалите его из доверенных корневых сертификатов вручную.';
  }

  @override
  String mitmOldSystemCertificateLeftTip(Object name) {
    return 'Старый сертификат $name всё ещё среди доверенных системных сертификатов. Разрешите BestHubs доступ root в менеджере root и создайте сертификат заново или удалите там модуль «BestHubs MITM CA» и перезагрузите устройство.';
  }

  @override
  String get removeCertificate => 'Удалить сертификат';

  @override
  String get removeCertificateSuccess => 'Сертификат удалён';

  @override
  String get mitmSystemStoreRemoveFailed =>
      'Не удалось удалить сертификат из доверенных корневых сертификатов системы';

  @override
  String get mitmRemoveInSettings => 'Удалите в настройках';

  @override
  String mitmRemoveUserCertificateTip(Object name) {
    return 'Android не позволяет приложениям удалять пользовательские сертификаты. Удалите $name в настройках: Безопасность › Шифрование и учётные данные › Надёжные учётные данные › Пользователь.';
  }

  @override
  String get mitmCannotRemove => 'Не удалось удалить';

  @override
  String get mitmRemoveSystemCertificateTip =>
      'Сертификат добавлен в систему root-модулем «BestHubs MITM CA». Разрешите BestHubs доступ root в менеджере root и повторите попытку или удалите там модуль и перезагрузите устройство.';

  @override
  String get mitmDecryptHost => 'Расшифровывать этот хост';

  @override
  String mitmDecryptHostTip(Object host) {
    return 'Добавить $host в список имён хостов? BestHubs сможет читать всё, что на него отправляется, включая cookie и пароли.';
  }

  @override
  String get mitmClientRefusedCertificate =>
      'Клиент отклонил сертификат. Установите сертификат или исключите этот хост, если приложение закрепляет свой сертификат.';

  @override
  String get mitmExcludeHost => 'Исключить из расшифровки';

  @override
  String mitmExcludeHostTip(Object host) {
    return 'Добавить -$host в начало списка имён хостов? После этого узел никогда не будет расшифровываться.';
  }

  @override
  String get urlRewrite => 'Перезапись URL';

  @override
  String get headerRewrite => 'Перезапись заголовков';

  @override
  String get bodyRewrite => 'Перезапись тела';

  @override
  String get mapLocal => 'Локальная подмена';

  @override
  String get requestBodyMock => 'Подмена тела запроса';

  @override
  String get clientSourceAddress => 'Адреса клиентов';

  @override
  String get skipVerifyHostname => 'Хосты без проверки сертификата';

  @override
  String get mitmModules => 'Модули';

  @override
  String get mitmModule => 'Модуль';

  @override
  String get mitmModuleInvalid =>
      'Это не модуль Surge, не плагин Loon, не фрагмент Quantumult X и не переопределение Stash';

  @override
  String get arguments => 'Аргументы';

  @override
  String get mitmRoutingRules => 'Правила маршрутизации';

  @override
  String get mitmIgnoredLines => 'Пропущенные строки';

  @override
  String get mitmModuleRulesDesc => 'Проверяются раньше правил профиля.';

  @override
  String get mitmRequestRulesDesc =>
      'Правила URL-REGEX и USER-AGENT работают как перезаписи URL, для HTTPS — только для хостов из списка.';

  @override
  String mitmModuleSystemTip(Object system) {
    return 'Написан для $system; некоторые строки могут не подходить к приложениям на этом устройстве.';
  }

  @override
  String mitmModuleRequirementTip(Object requirement) {
    return 'Модуль требует $requirement, а это устройство не удовлетворяет условию; он может работать не так, как задумано.';
  }

  @override
  String mitmExitModules(Object modules) {
    return 'Из модулей: $modules';
  }

  @override
  String get mitmModuleRiskTitle => 'Включить этот модуль?';

  @override
  String get mitmNetworkRisk =>
      'Пока модуль включён, он переопределяет эти сетевые настройки.';

  @override
  String mitmSkipVerifyRisk(Object hosts) {
    return 'После включения сертификаты серверов этих хостов больше не проверяются, и сервер, выдающий себя за них, останется незамеченным: $hosts';
  }

  @override
  String mitmClientSourceRisk(Object addresses) {
    return 'Расшифровывается трафик только этих клиентов: $addresses. При включённом TUN приложения этого устройства подключаются с адреса TUN и могут не попасть в список.';
  }

  @override
  String get mitmClientSourceTunTip =>
      'При включённом TUN добавьте его адрес, чтобы расшифровывать приложения этого устройства.';

  @override
  String get mitmNetworkChanges => 'Сетевые настройки';

  @override
  String mitmChangeReplace(Object values) {
    return 'Заменяется на $values';
  }

  @override
  String mitmChangeInsert(Object values) {
    return 'Добавляет $values в начало';
  }

  @override
  String mitmChangeAppend(Object values) {
    return 'Добавляет $values';
  }

  @override
  String get mitmChangeOverridesYours => 'Перекрывает вашу настройку';

  @override
  String mitmChangeReplacedBy(Object module) {
    return 'Перекрыто модулем $module';
  }

  @override
  String mitmSkipSection(Object section) {
    return 'Раздел [$section] не поддерживается';
  }

  @override
  String get mitmSkipSetting => 'Этот параметр не поддерживается';

  @override
  String get mitmSkipScriptType => 'Этот тип скриптов не поддерживается';

  @override
  String get mitmSkipRule => 'Этот тип правила не поддерживается';

  @override
  String get mitmSkipHttpRulePolicy =>
      'Правила URL-REGEX и USER-AGENT допускают только политику REJECT';

  @override
  String get mitmSkipFinalRule =>
      'Правила модуля идут первыми, поэтому финальное правило скрыло бы все последующие';

  @override
  String get mitmSkipDeviceRule =>
      'Этому правилу нужны сведения об устройстве или сети, которые BestHubs не может получить';

  @override
  String get mitmSkipRequirement =>
      'Устройство не удовлетворяет условию этой строки';

  @override
  String get mitmSkipManagedCa =>
      'Сертификатом ЦС управляет BestHubs; модуль не может его изменить';

  @override
  String get mitmSkipProxies =>
      'Модуль не может изменять прокси и группы прокси';

  @override
  String get mitmSkipAppOnly =>
      'Это функция исходного приложения, которой нет в BestHubs';

  @override
  String get mitmSkipReflect =>
      'BestHubs не может отправить пакеты обратно отправителю';

  @override
  String get mitmSkipConditional => 'Условные перезаписи не поддерживаются';

  @override
  String get mitmSkipSkipVerifyAll =>
      'Проверку сертификатов нельзя отключить для всех хостов';

  @override
  String get mitmSkipRelativeData =>
      'Файл из этой строки не прикреплён; укажите URL или прикрепите его';

  @override
  String get mitmSkipNotDownloaded => 'Его файл ещё не загружен';

  @override
  String get mitmSkipUnreadable => 'Эту строку не удалось прочитать';

  @override
  String get mitmAddLocalFile => 'Добавить локальный файл';

  @override
  String get mitmNewModule => 'Новый модуль';

  @override
  String get mitmAttachments => 'Вложения';

  @override
  String get mitmAttachmentsDesc =>
      'Строки ссылаются на вложения по имени файла, например script-path=a.js.';

  @override
  String mitmFileTooLarge(Object size) {
    return 'Файл больше $size МБ';
  }

  @override
  String get mitmSkipDisabled => 'Отключено аргументом';

  @override
  String get mitmSkipEvent => 'Это событие не поддерживается';

  @override
  String get mitmRunScript => 'Запустить сейчас';

  @override
  String get mitmScriptCron => 'По расписанию';

  @override
  String get mitmScriptEvent => 'Событие';

  @override
  String get mitmScriptGeneric => 'Общий';

  @override
  String get mitmExcluded => 'Исключено';

  @override
  String get mitmScriptNoOutput => 'Скрипт завершился без вывода';

  @override
  String get mitmScriptRiskTitle => 'Запускать скрипты этого модуля?';

  @override
  String get mitmModulesTurnedOff => 'Модули отключены';

  @override
  String mitmModuleTurnedOffDesc(Object name) {
    return 'Обновление $name принесло скрипты или сетевые изменения, на которые вы не соглашались';
  }

  @override
  String mitmModulesTurnedOffDesc(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Обновления $count модулей принесли скрипты или сетевые изменения, на которые вы не соглашались',
    );
    return '$_temp0';
  }

  @override
  String get mitmScriptRisk =>
      'Его скрипты читают и меняют трафик подходящих хостов, включая файлы cookie и токены, и могут сами отправлять запросы. Включайте, только если доверяете источнику. После включения его обновления применяются без повторного запроса.';

  @override
  String get mitmModuleUnreadableRisk =>
      'Не удалось прочитать файл модуля, поэтому неизвестно, что он меняет. Включайте, только если доверяете источнику.';

  @override
  String get skipServerCertVerify => 'Пропускать проверку сертификата сервера';

  @override
  String get blockQuic => 'Блокировать QUIC';

  @override
  String get http2 => 'HTTP/2';

  @override
  String get decryptUntrusted => 'Расшифровывать без локального доверия';

  @override
  String invalidOfCount(Object invalid, Object total) {
    return 'Недействительно: $invalid из $total';
  }

  @override
  String get batchLineInputTip => 'По одному элементу в строке';

  @override
  String get downloadingUpdate => 'Загрузка обновления';

  @override
  String get updateFailed => 'Не удалось обновить';

  @override
  String get updateDownloadTest => 'Тест загрузки обновления';

  @override
  String get liveStatusTest => 'Тест карточек текущего состояния';

  @override
  String get updateDownloadStarted =>
      'Загрузка обновления началась. Следите за ходом на главной странице.';

  @override
  String get updateReady => 'Обновление готово';

  @override
  String get updateReadyTip =>
      'Обновление загружено. Нажмите, чтобы установить.';

  @override
  String get stopUpdateDownloadTip => 'Остановить загрузку обновления?';

  @override
  String get forceRestartCoreAsk => 'Принудительно перезапустить ядро?';

  @override
  String get forceRestartCoreAskDesc => 'Текущие соединения будут разорваны';

  @override
  String get stopUpdateDownloadDesc => 'Уже загруженная часть будет удалена';

  @override
  String get stopDownload => 'Стоп';

  @override
  String get updateInstallFailed =>
      'Не удалось установить обновление. Его можно скачать на странице релиза.';

  @override
  String get updateNotVerified =>
      'Не удалось проверить загруженное обновление.';

  @override
  String get updateRestartTip =>
      'BestHubs закроется для установки обновления и снова откроется после завершения.';

  @override
  String get updateDownloadFailed => 'Не удалось загрузить обновление.';

  @override
  String get updateFileMissing =>
      'В релизе нет файла обновления. Скачайте его вручную со страницы релиза.';

  @override
  String get defaultNameserverDesc =>
      'Разрешает имена других DNS-серверов. Только IP-адреса.';

  @override
  String get nameserverDesc =>
      'DNS-серверы по умолчанию, например 223.5.5.5, tls://1.1.1.1 или https://dns.google/dns-query.';

  @override
  String get fallbackDesc =>
      'Используются вместо Nameserver, когда фильтр fallback считает его ответ подменённым.';

  @override
  String get proxyServerNameserverDesc =>
      'Используется только для разрешения имён прокси-серверов.';

  @override
  String get proxyServerNameserverPolicyDesc =>
      'Совпавшие имена прокси-серверов используют указанный здесь DNS-сервер вместо Proxy Server Nameserver.';

  @override
  String get directNameserverDesc => 'Разрешает домены прямых соединений.';

  @override
  String get nameserverPolicyDesc =>
      'Совпавшие домены используют указанный здесь DNS-сервер вместо Nameserver и Fallback.';

  @override
  String get fakeipFilterDesc =>
      'Эти домены получают реальные IP вместо Fake-IP. В режиме whitelist Fake-IP получают только они.';

  @override
  String get fallbackFilterGeositeDesc =>
      'Домены из этих категорий GeoSite сразу разрешаются через Fallback.';

  @override
  String get fallbackFilterIpcidrDesc =>
      'Если Nameserver возвращает IP из этих диапазонов, используется ответ Fallback.';

  @override
  String get fallbackFilterDomainDesc =>
      'Эти домены сразу разрешаются через Fallback.';

  @override
  String get liveStatus => 'Текущее состояние';

  @override
  String get coreStopped => 'Ядро остановлено';

  @override
  String get coreStoppedDesc => 'Приложение потеряло связь с ядром';

  @override
  String coreStoppedWithReason(Object reason) {
    return 'Приложение потеряло связь с ядром: $reason';
  }

  @override
  String mixedPortReset(Object value, Object port) {
    return 'Смешанный порт не может быть $value, он возвращён к $port';
  }

  @override
  String get restartCore => 'Перезапустить ядро';

  @override
  String get installUpdate => 'Установить обновление';

  @override
  String liveStatusPosition(Object index, Object count) {
    return '$index из $count';
  }

  @override
  String get coreStarting => 'Запуск ядра';

  @override
  String get coreStartingDesc => 'Подключение к ядру';

  @override
  String get coreRunning => 'Ядро работает';

  @override
  String get coreRunningDesc => 'Приложение подключено к ядру';

  @override
  String get forceRestartCore => 'Принудительный перезапуск';

  @override
  String get vpnPermissionNotGranted =>
      'Разрешение на VPN не выдано, поэтому VPN не запущен. Постоянная VPN, заданная для другого приложения, тоже мешает запуску.';

  @override
  String get vpnServiceStartFailed => 'Не удалось запустить службу VPN.';

  @override
  String get requestPath => 'Путь';

  @override
  String get statusCode => 'Код ответа';

  @override
  String get contentKind => 'Тип';

  @override
  String get httpRewritten => 'Изменённые';

  @override
  String get httpAnswerReject => 'Отклонён';

  @override
  String get httpAnswerRedirect => 'Перенаправлен';

  @override
  String get httpAnswerScript => 'Ответ скрипта';

  @override
  String get httpBodyText => 'Текст';

  @override
  String get httpBodyImage => 'Изображение';

  @override
  String get regexReplace => 'Замена по регулярному выражению';

  @override
  String get owningConnection => 'Соединение';

  @override
  String get selectHttpRequest => 'Выберите запрос';

  @override
  String get selectHttpRequestHint => 'Здесь появятся запрос, ответ и время';

  @override
  String httpConditionShows(String count) {
    return 'Останется запросов: $count';
  }

  @override
  String httpConditionValuesIn(String field) {
    return '$field в списке';
  }

  @override
  String get httpConditionTip =>
      'Условия по одному полю объединяются через «или», по разным полям — через «и».';

  @override
  String get xboard => 'Аккаунт';

  @override
  String get xboardPanelUrl => 'Service URL';

  @override
  String get xboardPanelUrlHint => 'https://panel.example.com';

  @override
  String get xboardEmail => 'Email';

  @override
  String get xboardPassword => 'Password';

  @override
  String get xboardLogin => 'Log in';

  @override
  String get xboardRegister => 'Register';

  @override
  String get xboardForgetPassword => 'Forgot password';

  @override
  String get xboardLogout => 'Log out';

  @override
  String get xboardNotLoggedIn => 'Not logged in';

  @override
  String get xboardAccount => 'Account';

  @override
  String get xboardTraffic => 'Traffic';

  @override
  String get xboardTrafficLog => 'Traffic log';

  @override
  String get xboardVpnUsage => 'VPN usage';

  @override
  String get xboardVpnUsageCycle => 'Used this cycle';

  @override
  String get xboardVpnUsageDaily => 'Daily usage, last 30 days';

  @override
  String get xboardVpnUsageLoadFailed => 'Failed to load usage stats';

  @override
  String get xboardVpnUsageMonth => 'Used this month';

  @override
  String get xboardVpnUsageByNode => 'By node, last 30 days';

  @override
  String get xboardVpnUsageNoNodeData => 'No node reported usage yet';

  @override
  String get xboardVpnUsageRemaining => 'Remaining';

  @override
  String get xboardVpnUsageToday => 'Used today';

  @override
  String get xboardVpnUsageUnlimited => 'Unlimited';

  @override
  String get xboardDeviceLimit => 'Device limit';

  @override
  String get xboardSpeedLimit => 'Speed limit';

  @override
  String get xboardBalance => 'Balance';

  @override
  String get xboardCommissionBalance => 'Commission balance';

  @override
  String get xboardRecharge => 'Recharge';

  @override
  String get xboardRechargeAmount => 'Recharge amount';

  @override
  String get xboardCustomAmount => 'Custom amount';

  @override
  String get xboardInvalidAmount => 'Enter a valid amount';

  @override
  String get xboardBalanceLogs => 'Balance history';

  @override
  String get xboardBalanceLogsEmpty => 'No balance history yet';

  @override
  String get xboardBalancePay => 'Pay with balance';

  @override
  String get xboardBalanceInsufficient => 'Insufficient balance';

  @override
  String get xboardShortfall => 'Shortfall';

  @override
  String get xboardRechargeShortfall => 'Recharge the shortfall';

  @override
  String get xboardContinueBalancePay => 'Continue with balance payment';

  @override
  String get xboardPlan => 'Plan';

  @override
  String get xboardNoPlan => 'No plan';

  @override
  String get xboardPlans => 'Plans';

  @override
  String get xboardBuy => 'Buy';

  @override
  String get xboardPeriod => 'Period';

  @override
  String get xboardPeriodMonthly => 'Monthly';

  @override
  String get xboardPeriodQuarterly => 'Quarterly';

  @override
  String get xboardPeriodHalfYearly => 'Half-yearly';

  @override
  String get xboardPeriodYearly => 'Yearly';

  @override
  String get xboardPeriodTwoYearly => '2 years';

  @override
  String get xboardPeriodThreeYearly => '3 years';

  @override
  String get xboardPeriodOnetime => 'One-time';

  @override
  String get xboardPeriodResetTraffic => 'Traffic reset';

  @override
  String get xboardSoldOut => 'Sold out';

  @override
  String get xboardOrders => 'Orders';

  @override
  String get xboardOrderStatusPending => 'Pending payment';

  @override
  String get xboardOrderStatusProcessing => 'Processing';

  @override
  String get xboardOrderStatusCancelled => 'Cancelled';

  @override
  String get xboardOrderStatusCompleted => 'Completed';

  @override
  String get xboardOrderStatusCredited => 'Credited';

  @override
  String get xboardOrderPay => 'Pay';

  @override
  String get xboardOrderCheck => 'Check status';

  @override
  String get xboardOrderCancel => 'Cancel order';

  @override
  String get xboardOrderPaid => 'Paid';

  @override
  String get xboardOrderUnpaid => 'Unpaid';

  @override
  String get xboardPaymentMethod => 'Payment method';

  @override
  String get xboardOpenPayment => 'Open payment page';

  @override
  String get xboardCopyPaymentLink => 'Copy payment link';

  @override
  String get xboardNodes => 'Nodes';

  @override
  String get xboardServerGroups => 'Настроить группы узлов';

  @override
  String get xboardServerGroupsHint =>
      'Раскройте группу и отметьте нужные узлы (можно несколько групп; ни одной — нет узлов). После сохранения подписка обновится.';

  @override
  String get xboardServerGroupsEmpty => 'Нет доступных групп узлов';

  @override
  String get xboardServerGroupsLoadFailed =>
      'Не удалось загрузить группы узлов. Повторите позже.';

  @override
  String get xboardServerGroupsSaved => 'Сохранено; подписка обновлена';

  @override
  String get xboardServerGroupsSavedRefreshFailed =>
      'Сохранено, но подписку обновить не удалось. Обновите её вручную.';

  @override
  String get xboardServerGroupsSaveFailed =>
      'Не удалось сохранить. Повторите позже.';

  @override
  String get xboardServerGroupsNoNodes => 'В этой группе нет узлов';

  @override
  String get xboardLoginNodeSyncFailed =>
      'Синхронизация узлов не завершилась. Существующие узлы сохранены; попробуйте позже.';

  @override
  String get xboardNodeOnline => 'Online';

  @override
  String get xboardNodeOffline => 'Offline';

  @override
  String get xboardNodeMetaOnly =>
      'Node connection details come from the subscription; this list shows status only.';

  @override
  String get xboardNodesEmpty => 'No nodes yet — sync and try again.';

  @override
  String get xboardTickets => 'Tickets';

  @override
  String get xboardTicketNew => 'New ticket';

  @override
  String get xboardTicketSubject => 'Subject';

  @override
  String get xboardTicketMessage => 'Message';

  @override
  String get xboardTicketReply => 'Reply';

  @override
  String get xboardTicketClose => 'Close ticket';

  @override
  String get xboardTicketOpen => 'Open';

  @override
  String get xboardTicketClosed => 'Closed';

  @override
  String get xboardTicketEmpty => 'No tickets yet';

  @override
  String get xboardTicketLevelLow => 'Low';

  @override
  String get xboardTicketLevelMedium => 'Medium';

  @override
  String get xboardTicketLevelHigh => 'High';

  @override
  String get xboardInvite => 'Invite';

  @override
  String get xboardInviteCode => 'Invite code';

  @override
  String get xboardInviteGenerate => 'Generate code';

  @override
  String get xboardInviteInvited => 'Invited';

  @override
  String get xboardInviteCommission => 'Commission';

  @override
  String get xboardInviteRate => 'Commission rate';

  @override
  String get xboardInviteCopy => 'Copy code';

  @override
  String get xboardImportSubscription => 'Import subscription';

  @override
  String get xboardImportSubscriptionDesc =>
      'Add the panel subscription as a profile.';

  @override
  String get xboardImported => 'Subscription imported';

  @override
  String get xboardEmailCode => 'Email code';

  @override
  String get xboardSendCode => 'Send code';

  @override
  String get xboardInviteCodeOptional => 'Invite code (optional)';

  @override
  String get xboardNewPassword => 'New password';

  @override
  String get xboardResetPassword => 'Reset password';

  @override
  String get xboardRefresh => 'Refresh';

  @override
  String get xboardTotal => 'Total';

  @override
  String get xboardHandlingFee => 'Handling fee';

  @override
  String get xboardOrderNumber => 'Order no.';

  @override
  String get xboardCreatedAt => 'Created';

  @override
  String get xboardLoginRequired => 'Log in to the panel first';

  @override
  String get xboardPanelRequired => 'Set the panel URL first';

  @override
  String get xboardInvalidPanelUrl =>
      'Enter a valid panel URL, starting with http:// or https://';

  @override
  String get xboardUnlimited => 'Unlimited';

  @override
  String get xboardGuestPlans => 'Plans (guest)';

  @override
  String get xboardRate => 'Rate';

  @override
  String get xboardLastCheck => 'Last check';

  @override
  String get xboardSend => 'Send';

  @override
  String get xboardLevel => 'Level';

  @override
  String get xboardYou => 'You';

  @override
  String get xboardAdmin => 'Support';

  @override
  String get xboardConfirmLogout =>
      'Log out of the panel? The subscription profile stays.';

  @override
  String get xboardResetSubscription => 'Reset subscription';

  @override
  String get xboardResetSubscriptionTip =>
      'Resetting invalidates the current subscription link immediately.';

  @override
  String xboardLoggedInAs(String email) {
    return 'Logged in as $email';
  }

  @override
  String xboardResetDay(String days) {
    return 'Resets in $days days';
  }

  @override
  String get xboardPasswordTooShort => 'Password must be at least 8 characters';

  @override
  String get xboardConfirmPassword => 'Confirm password';

  @override
  String get xboardPasswordMismatch => 'Passwords do not match';

  @override
  String get xboardOrderStatus => 'Status';

  @override
  String get quickConnect => 'Быстрое подключение';

  @override
  String get quickConnectDesc =>
      'Аккаунт, режим, текущий узел и диагностика в одном месте';

  @override
  String get modeSmartRouting => 'Умная маршрутизация';

  @override
  String get modeSmartRoutingDesc =>
      'Через узел идёт только трафик, которому нужен прокси; остальной — напрямую.';

  @override
  String get modeGlobalProxy => 'Глобальный прокси';

  @override
  String get modeGlobalProxyDesc => 'Весь трафик идёт через выбранный узел.';

  @override
  String get modeDirectConnection => 'Напрямую';

  @override
  String get modeDirectConnectionDesc => 'Прокси-узел не используется.';

  @override
  String get manualSelection => 'Ручной выбор';

  @override
  String get manualSelectionDesc => 'Выберите узел вручную.';

  @override
  String currentSelection(String group, String node) {
    return '$group · $node';
  }

  @override
  String get noCurrentNode => 'Текущего узла пока нет';

  @override
  String get accountSummarySignedOut =>
      'Вы не вошли. Войдите, чтобы импортировать подписку.';

  @override
  String get accountSummaryNoPlan =>
      'Вы вошли, но активного тарифа не найдено.';

  @override
  String accountSummaryPlan(String plan, String remaining, String expire) {
    return '$plan · осталось $remaining · до $expire';
  }

  @override
  String get quickImportOrUpdate => 'Импорт / обновление подписки';

  @override
  String get quickLoginToImport => 'Войти и импортировать';

  @override
  String get diagnostics => 'Диагностика';

  @override
  String get diagnosticsDesc =>
      'Панель, подписка, узел, DNS, перехват и локальные порты';

  @override
  String get diagnosticPanel => 'Панель';

  @override
  String get diagnosticSubscription => 'Подписка';

  @override
  String get diagnosticNodeDelay => 'Задержка текущего узла';

  @override
  String get diagnosticDns => 'DNS';

  @override
  String get diagnosticTakeover => 'Системный прокси / TUN';

  @override
  String get diagnosticLocalPorts => 'Локальные порты';

  @override
  String get diagnosticReady => 'Готово';

  @override
  String get diagnosticAttention => 'Требует внимания';

  @override
  String get diagnosticUnknown => 'Ещё не проверено';

  @override
  String get diagnosticPanelReady => 'Вход в панель выполнен';

  @override
  String get diagnosticPanelLogin => 'Панель задана, но вход не выполнен';

  @override
  String get diagnosticPanelMissingUrl => 'Адрес панели не задан';

  @override
  String get diagnosticSubscriptionReady => 'Профиль подписки доступен';

  @override
  String get diagnosticSubscriptionMissing => 'Профиля подписки пока нет';

  @override
  String diagnosticDelayValue(String delay) {
    return '$delay ms';
  }

  @override
  String get diagnosticDelayUnknown => 'Запустите тест задержки';

  @override
  String get diagnosticDelayTimeout => 'Последний тест задержки истёк';

  @override
  String get diagnosticDnsOn => 'Обработка DNS включена';

  @override
  String get diagnosticDnsOff => 'Обработка DNS выключена';

  @override
  String diagnosticTakeoverValue(String systemProxy, String tun) {
    return 'Системный прокси $systemProxy · TUN $tun';
  }

  @override
  String diagnosticPortsValue(String mixed, String socks) {
    return 'HTTP/SOCKS5 $mixed · SOCKS $socks';
  }

  @override
  String get diagnosticNextLogin => 'Далее: войдите в панель.';

  @override
  String get diagnosticNextImport =>
      'Далее: импортируйте или обновите подписку.';

  @override
  String get diagnosticNextStart =>
      'Далее: запустите подключение и проверьте снова.';

  @override
  String get diagnosticNextDelayTest =>
      'Далее: проверьте задержку или выберите другой узел.';

  @override
  String get diagnosticNextTakeover =>
      'Далее: включите системный прокси или TUN, если приложения должны использовать прокси.';

  @override
  String get diagnosticNextDns =>
      'Далее: включите DNS, если имена не разрешаются.';

  @override
  String get diagnosticNextAllGood => 'Все проверенные пункты в порядке.';

  @override
  String get favoriteProxy => 'В избранное';

  @override
  String get unfavoriteProxy => 'Убрать из избранного';

  @override
  String get favorite => 'Избранное';

  @override
  String get recentUse => 'Недавний';

  @override
  String proxyRate(String rate) {
    return 'Коэффициент $rate×';
  }

  @override
  String get sortRecommended => 'Recommended';

  @override
  String get sortByDelay => 'By delay';

  @override
  String get sortByRate => 'By rate';

  @override
  String get autoSelectNode => 'Auto select';

  @override
  String get nodeMaintenance => 'Maintenance';

  @override
  String get nodeNotInSubscription => 'Not in subscription yet; sync to use it';

  @override
  String get nodeRateTrafficHint =>
      'Higher rate deducts more traffic: 1 GB on a 2x node counts as 2 GB.';

  @override
  String get nodesEmptySignedOut =>
      'Not signed in. Sign in or register and nodes will sync here automatically.';

  @override
  String get nodesEmptyNoPlan =>
      'Signed in, but no active plan. Buy a plan and nodes will appear automatically.';

  @override
  String get nodesEmptyNotSynced =>
      'Subscription has not synced yet. Refresh to retry, or sync again from the account page.';

  @override
  String get nodesEmptyNoNodes =>
      'No nodes available from the server right now. Refresh later or contact support.';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncFailedRetry => 'Sync failed. Check your network and retry.';

  @override
  String configSyncDone(String time, int nodes, int groups) {
    return 'Synced at $time: $nodes nodes, $groups proxy groups';
  }

  @override
  String get configSyncOtherProfile =>
      'Subscription updated, but another profile is in use. Switch to the panel subscription on the profiles page.';

  @override
  String get syncingAccount => 'Syncing account and subscription…';

  @override
  String get subscriptionExpired =>
      'Your plan has expired. Renew to keep using it.';

  @override
  String get subscriptionTrafficExhausted =>
      'Traffic is used up. Renew or reset traffic to continue.';

  @override
  String get subscriptionDeviceLimit =>
      'Too many devices online. Sign out another device.';

  @override
  String get announcements => 'Announcements';

  @override
  String get announcementsEmpty => 'No announcements';

  @override
  String get devices => 'Devices';

  @override
  String get devicesEmpty => 'No device records';

  @override
  String get devicesUnavailable =>
      'This panel does not provide a device list; check the panel website.';

  @override
  String get deviceRemove => 'Remove device';

  @override
  String get currentDevice => 'This device';

  @override
  String get advancedPanelSettings => 'Advanced (panel address)';

  @override
  String get panelPresetHint =>
      'The service address is preset; changing it can break sign-in.';

  @override
  String get registerOrLogin => 'Register / Sign in';

  @override
  String get goBuyPlan => 'Buy a plan';

  @override
  String get updateSubscription => 'Update subscription';

  @override
  String get featureHub => 'Features';

  @override
  String get localPortsCopy => 'Local ports (tap to copy)';

  @override
  String get httpSocksPort => 'HTTP / SOCKS5 mixed port';

  @override
  String get tunPermissionHint =>
      'TUN takes over all traffic; the system will ask for admin or VPN permission. Allow it in system settings if it fails.';

  @override
  String get customRulesDns => 'Custom rules / DNS';

  @override
  String get realtimeLogsConnections => 'Live logs / connections / DNS queries';

  @override
  String get autoFailover => 'Auto best / failover';

  @override
  String get autoFailoverDesc =>
      'Auto groups in the subscription pick by delay and fail over; you can also auto-pick a node now.';

  @override
  String get bootAutoConnect => 'Connect on boot';

  @override
  String get reconnectNetwork => 'Reconnect / network change';

  @override
  String get reconnectNetworkDesc =>
      'On network change the core is notified and rebuilds connections; after sleep, refresh diagnostics or reconnect if needed.';

  @override
  String get exitStatus => 'Exit status';

  @override
  String get notYetSupported => 'Not available in this version';

  @override
  String get nodeSelected => 'Node selected';

  @override
  String get accountEntries => 'Nodes / Account / Settings / Diagnostics';

  @override
  String get overseasAppSelection => 'Overseas app selection';

  @override
  String get overseasScenarioGeneral => 'General overseas / browsing';

  @override
  String get overseasScenarioAi => 'AI apps';

  @override
  String get overseasScenarioStreaming => 'Streaming / video';

  @override
  String get overseasScenarioSocial => 'Social / messaging';

  @override
  String get overseasScenarioHint =>
      'AI apps exclude Hong Kong, Macao and mainland nodes; unknown regions are skipped';

  @override
  String get overseasScenarioNoEligible =>
      'No eligible node; nothing switched, so no Hong Kong/Macao node is used by mistake';

  @override
  String get overseasScenarioManualExcluded =>
      'That node cannot serve the current AI app; connected as general overseas instead';

  @override
  String get aiModels => 'AI models';

  @override
  String get aiLoginFirst => 'Sign in to your BestHubs account first';

  @override
  String get aiLoginFirstDesc =>
      'AI quota, models and app keys belong to your BestHubs account.';

  @override
  String get aiGoAccount => 'Go to account';

  @override
  String get aiNoEntitlement => 'No AI plan yet';

  @override
  String get aiNoEntitlementDesc =>
      'Choose an AI-only plan or a combo plan. VPN is not required for AI-only.';

  @override
  String get aiViewPlans => 'View AI and combo plans';

  @override
  String get aiQuota => 'AI quota';

  @override
  String get aiRemaining => 'Remaining';

  @override
  String get aiUsed => 'Used';

  @override
  String get aiReserved => 'Reserved';

  @override
  String get aiExtraQuota => 'Extra quota';

  @override
  String get aiKeyLimit => 'App keys';

  @override
  String get aiConcurrency => 'Concurrency';

  @override
  String get aiExpires => 'Expires';

  @override
  String get aiVpnTraffic => 'VPN traffic';

  @override
  String get aiModel => 'Model';

  @override
  String get aiModelSearch => 'Search models';

  @override
  String get aiModelsEmpty => 'No models available';

  @override
  String get aiChat => 'Chat';

  @override
  String get aiChatHint => 'Спросите что угодно';

  @override
  String get aiChatSend => 'Send';

  @override
  String get aiChatEmpty =>
      'Pick a model and start chatting. History stays on this device only.';

  @override
  String get aiChatYou => 'You';

  @override
  String get aiChatAssistant => 'AI';

  @override
  String get aiChatFailed => 'Chat failed';

  @override
  String get aiConnectApps => 'Connect other apps';

  @override
  String get aiNewKey => 'New app key';

  @override
  String get aiKeyName => 'App name';

  @override
  String get aiKeyNameHint => 'e.g. Cursor';

  @override
  String get aiKeySubquota => 'Monthly sub-quota (CNY, optional)';

  @override
  String get aiKeyCreate => 'Create key';

  @override
  String get aiKeyCreatedOnce =>
      'Copy it now: the full key is shown only once.';

  @override
  String get aiBaseUrl => 'Base URL';

  @override
  String get aiApiKey => 'API Key';

  @override
  String get aiCopyConfig => 'Copy full config';

  @override
  String get aiCopied => 'Copied';

  @override
  String get aiKeysEmpty => 'No app keys yet';

  @override
  String get aiKeyEnabled => 'Enabled';

  @override
  String get aiKeyDisabled => 'Disabled';

  @override
  String get aiKeyEnable => 'Enable';

  @override
  String get aiKeyDisable => 'Disable';

  @override
  String get aiKeyDelete => 'Delete';

  @override
  String get aiKeyLastUsed => 'Last used';

  @override
  String get aiUsage => 'Usage this month';

  @override
  String get aiUsageCost => 'Cost';

  @override
  String get aiUsageRequests => 'Requests';

  @override
  String get aiUsageByModel => 'By model';

  @override
  String get aiUsageByKey => 'By app key';

  @override
  String get aiLoadFailed => 'Could not load AI info. Pull refresh to retry.';

  @override
  String get aiPlanTypeVpn => 'VPN only';

  @override
  String get aiPlanTypeAi => 'AI only';

  @override
  String get aiPlanTypeCombo => 'Combo';

  @override
  String get aiPlanQuota => 'AI quota / month';

  @override
  String get aiContextLength => 'Context';

  @override
  String get navLinkVpn => 'Подключение';

  @override
  String get navNodeConfig => 'Настройки узлов';

  @override
  String get navSelectModel => 'ИИ-приложения';

  @override
  String get appDisplayTitle => 'BestHubs';

  @override
  String get navUserCenter => 'User Center';

  @override
  String get navSystemSettings => 'Системные настройки';

  @override
  String get aiSectionModelSelect => 'Choose a model';

  @override
  String get aiSectionModelApps => 'Model apps';

  @override
  String get aiSectionOneClick => 'One-click setup';

  @override
  String get aiTabModelsDesc =>
      'Pick a model from the server catalog and try it in the built-in chat.';

  @override
  String get aiTabAppsDesc =>
      'Create virtual keys and share your monthly quota with each app.';

  @override
  String get aiTabOneClickDesc =>
      'Copy a ready-made config and paste it into your favorite app to connect.';

  @override
  String get aiModelDetailCopy => 'Copy note';

  @override
  String get aiModelDetailUsage => 'How to use';

  @override
  String get aiModelDetailPrice => 'Pricing';

  @override
  String get aiModelDetailRank => 'Directory rank';

  @override
  String get aiModelDetailContext => 'Context length';

  @override
  String get aiModelDetailCapabilities => 'Capabilities';

  @override
  String get aiModelDetailInput => 'Input';

  @override
  String get aiModelDetailOutput => 'Output';

  @override
  String get aiModelDetailPerMillion => 'per million tokens';

  @override
  String get aiModelDetailUpstreamPrice => 'OpenRouter upstream price';

  @override
  String get aiModelDetailNoPrice => 'Unpriced';

  @override
  String get aiModelDetailFree => 'Free';

  @override
  String get aiModelDetailUseChat =>
      'Select this model on this page to chat with it directly';

  @override
  String get aiModelDetailUseApps =>
      'Other apps: choose OpenAI Compatible and fill in the Base URL, a new app key and the model ID';

  @override
  String get aiModelDetailUseOneClick =>
      'Pick a template on the One-click tab to copy a ready-made config';

  @override
  String get aiModelDetailProvider => 'Provider';

  @override
  String get aiModelDetailModel => 'Model';

  @override
  String get aiModelDetailTier => 'Price tier';

  @override
  String get aiOneClickDesc =>
      'Copy a template and paste it into the app. Without a newly created key a placeholder is used; replace it with your app key.';

  @override
  String get aiDefaultModel => 'Default model';

  @override
  String get aiSettingsSection => 'AI settings';

  @override
  String get aiSettingBaseUrl => 'AI base URL';

  @override
  String get aiSettingDefaultModel => 'AI default model';

  @override
  String get aiSettingCatalog => 'AI model catalog';

  @override
  String get aiSettingKeys => 'AI app keys';

  @override
  String get aiSettingUsage => 'AI usage and quota';

  @override
  String get aiSettingOneClick => 'AI one-click setup';

  @override
  String scenePickDone(String node, String model, String scenario) {
    return 'Для $scenario выбраны узел $node и модель $model';
  }

  @override
  String sceneModelPicked(String model) {
    return 'Выбрана модель $model';
  }

  @override
  String get sceneReasonMapping => 'Рекомендация сцены';

  @override
  String get sceneReasonTask => 'Предпочтение задачи';

  @override
  String get sceneReasonProvider => 'Модель того же поставщика';

  @override
  String get sceneReasonCheapest => 'Быстро и недорого';

  @override
  String get sceneReasonDefault => 'Модель по умолчанию';

  @override
  String get sceneSummary => 'Выбор сцены';

  @override
  String get sceneSummaryNode => 'Узел';

  @override
  String get sceneSummaryModel => 'Модель';

  @override
  String get sceneReapply => 'Выбрать модель заново';

  @override
  String get sceneManualOverride =>
      'Модель изменена вручную; при смене сцены будет выбрана заново';

  @override
  String get sceneVerifying => 'Проверка подключения узла…';

  @override
  String sceneVerifiedAt(String time) {
    return 'Проверено в $time';
  }

  @override
  String sceneVerifyAllFailed(String scenario) {
    return 'Нет доступного узла для $scenario; текущее подключение сохранено';
  }

  @override
  String get aiAppSelection => 'Выбрать ИИ-приложение';

  @override
  String get aiAppGeneral => 'Общий ИИ';

  @override
  String get aiTaskSelection => 'Предпочтение задачи';

  @override
  String get aiTaskDefault => 'По умолчанию';

  @override
  String get aiTaskChat => 'Повседневные вопросы';

  @override
  String get aiTaskCoding => 'Программирование';

  @override
  String get aiTaskTranslate => 'Перевод';

  @override
  String get aiTaskLongform => 'Статьи / длинные тексты';

  @override
  String get aiTaskWriting => 'Написание текстов';

  @override
  String get aiTaskReview => 'Проверка кода';

  @override
  String get aiQuotaWarning80 => 'Использовано 80% квоты; проверьте баланс';

  @override
  String get aiQuotaWarning95 => 'Использовано 95% квоты; скоро остановится';

  @override
  String get aiQuotaExhausted =>
      'Квота ИИ исчерпана; купите дополнительный пакет';

  @override
  String get aiBuyOverage => 'Купить дополнительный пакет ИИ';

  @override
  String aiModelAliases(String aliases) {
    return 'Псевдонимы: $aliases';
  }

  @override
  String get aiKeyAllowedModels => 'Разрешённые модели (все, если не задано)';

  @override
  String get aiKeyAllowedModelsShort => 'Модели: ';

  @override
  String get aiKeyExpiresDays => 'Срок действия (дней, пусто = без срока)';

  @override
  String get aiKeyTest => 'Проверить подключение';

  @override
  String get aiKeyTestOk => 'Подключение успешно';

  @override
  String get aiKeyTestFailed => 'Ошибка подключения';

  @override
  String get subscriptionBanned =>
      'Аккаунт заблокирован; синхронизация недоступна';

  @override
  String get globalDirectSceneWarning =>
      'Глобальный режим — прямое подключение; выбор сцены не действует';

  @override
  String get sceneVerifiedExpired => 'Проверка устарела';

  @override
  String get sceneManualNode => 'Узел изменён вручную';

  @override
  String get sceneStartFailed =>
      'VPN не запустился; сохранены прежние сцена и узел';

  @override
  String get coreNotStartedTip =>
      'Ядро подключения ещё не запущено; сначала подключитесь, затем повторите';

  @override
  String get aiKeySubquotaInvalid =>
      'Неверная под-квота; введите сумму больше 0 (пусто = без лимита)';

  @override
  String get aiKeyExpiryInvalid =>
      'Неверный срок; введите 1–3650 дней (пусто = без срока)';

  @override
  String get aiKeyDeleteConfirm => 'Удалить этот ключ? Действие необратимо.';

  @override
  String get aiKeyShowSecret => 'Показать ключ';

  @override
  String get aiKeyHideSecret => 'Скрыть ключ';

  @override
  String get aiOneClickNoKey =>
      'Ключа ещё нет; создайте его в «Подключение приложений» перед копированием';

  @override
  String get aiTabChat => 'Chat';

  @override
  String get aiTabModelConfig => 'Model setup';

  @override
  String get aiTabAppRecommend => 'App picks';

  @override
  String get aiTabChatDesc =>
      'A model is auto-configured on open; tap the model name to switch.';

  @override
  String get aiTabModelConfigDesc =>
      'Featured models from seven providers, with setup methods, parameters, keys and one-click configs.';

  @override
  String get aiTabAppRecommendDesc =>
      'Popular AI apps with official per-platform downloads; opening one switches to its scene.';

  @override
  String aiChatAutoConfigured(String model, String scene) {
    return 'Auto-configured: $model · $scene';
  }

  @override
  String aiChatSelectedConfigured(String model) {
    return 'Selected and auto-configured: $model';
  }

  @override
  String get aiChatAutoOption => 'Auto (pick by scene)';

  @override
  String get aiChatPickModel => 'Choose a model';

  @override
  String get aiChatSearchAll => 'Search all models';

  @override
  String get aiChatNew => 'New chat';

  @override
  String get aiChatSessions => 'Chats';

  @override
  String get aiChatNoSessions => 'No chats yet';

  @override
  String get aiChatToday => 'Today';

  @override
  String get aiChatYesterday => 'Yesterday';

  @override
  String get aiChatEarlier => 'Earlier';

  @override
  String get aiChatDeleteSession => 'Delete chat';

  @override
  String get aiChatDeleteSessionConfirm =>
      'Delete this chat? This cannot be undone.';

  @override
  String get aiChatCopy => 'Copy';

  @override
  String get aiChatRegenerate => 'Regenerate';

  @override
  String get aiChatParams => 'Parameters';

  @override
  String get aiChatPresetBalanced => 'Balanced';

  @override
  String get aiChatPresetCreative => 'Creative';

  @override
  String get aiChatPresetStrict => 'Precise';

  @override
  String get aiChatAdvanced => 'Advanced';

  @override
  String get aiChatTemperature => 'Temperature';

  @override
  String get aiChatMaxOutput => 'Max output';

  @override
  String aiChatQuotaLeft(String amount) {
    return 'Quota left $amount';
  }

  @override
  String get aiChatNoQuotaGuide =>
      'Quota exhausted or no AI plan yet. Visit the shop to continue.';

  @override
  String get aiChatGoShop => 'Shop';

  @override
  String get aiChatImageAdd => 'Add image';

  @override
  String get aiChatImageUnsupported =>
      'This model cannot read images. Switch to a vision model.';

  @override
  String get aiChatImageDisabled =>
      'Image input is turned off in panel settings.';

  @override
  String get aiChatImageAttached => 'Image attached';

  @override
  String get aiChatImageRemove => 'Remove image';

  @override
  String aiChatDowngraded(String model, String fallback) {
    return '$model is unavailable; switched to $fallback from the same provider';
  }

  @override
  String aiChatSceneChanged(String model) {
    return 'Scene changed; auto-configured $model';
  }

  @override
  String get aiChatPromptWrite => 'Help me write: ';

  @override
  String get aiChatPromptExplain => 'Explain: ';

  @override
  String get aiChatPromptTranslate => 'Translate to English: ';

  @override
  String get aiChatPromptCode => 'Help me code: ';

  @override
  String get aiChatThinking => 'Thinking…';

  @override
  String get aiModelFeaturedEmpty => 'Models pending sync';

  @override
  String get aiPriceTierFlagship => 'Flagship';

  @override
  String get aiPriceTierStandard => 'Balanced';

  @override
  String get aiPriceTierEconomy => 'Economy';

  @override
  String get aiPriceTierFree => 'Free';

  @override
  String get aiModelMaxOutput => 'Max output';

  @override
  String aiModelPriceCny(String input, String output) {
    return 'In ¥$input / Out ¥$output per 1M tokens';
  }

  @override
  String get aiUseInChat => 'Chat in this app';

  @override
  String get aiUseInChatDesc =>
      'Zero setup: tap Go to chat and it is configured for you.';

  @override
  String get aiGoChat => 'В чат';

  @override
  String get aiUseThirdParty => 'Use in third-party apps';

  @override
  String get aiUseThirdPartyDesc =>
      'Base URL, model ID and a virtual key; copy a ready-made config per app.';

  @override
  String get aiUseApi => 'Direct API';

  @override
  String get aiUseApiDesc => 'Endpoints marked per model, with a curl example.';

  @override
  String get aiEndpointSupported => 'Supported';

  @override
  String get aiEndpointUnsupported => 'Not supported';

  @override
  String get aiCurlExample => 'curl example';

  @override
  String get aiCopyText => 'Copy';

  @override
  String get aiSetDefaultModel => 'Set as chat default';

  @override
  String aiDefaultModelSet(String model) {
    return 'Chat default set to $model';
  }

  @override
  String get aiIsDefaultModel => 'Current chat default';

  @override
  String get aiParamTable => 'Parameters';

  @override
  String get aiParamRange => 'Adjustable range';

  @override
  String get aiParamConcurrency => 'Concurrency / RPM';

  @override
  String get aiParamBilling => 'Billing';

  @override
  String get aiParamBillingDesc => 'Reserved first, settled on actual usage';

  @override
  String get aiUserDefaultParams => 'My default parameters';

  @override
  String get aiUserDefaultParamsDesc =>
      'Applied automatically in chat; adjustable per chat.';

  @override
  String get aiSave => 'Save';

  @override
  String get aiResetDefaults => 'Reset to model defaults';

  @override
  String get aiParamsSaved => 'Parameters saved';

  @override
  String get aiKeyEntryHint =>
      'Create a virtual key below; configs use a placeholder until then.';

  @override
  String get aiAllModels => 'Full catalog';

  @override
  String get aiFeaturedModels => 'Featured';

  @override
  String get aiCapVision => 'Vision';

  @override
  String get aiCapTools => 'Tools';

  @override
  String get aiCapReasoning => 'Reasoning';

  @override
  String get aiCapStreaming => 'Streaming';

  @override
  String get aiAppCurrentPlatform => 'This device';

  @override
  String get aiAppOtherPlatforms => 'Other platforms';

  @override
  String get aiAppDownload => 'Download / Open';

  @override
  String get aiAppPlatformWeb => 'Web';

  @override
  String aiAppSceneLinked(String app) {
    return 'Switched to the $app scene with a verified node';
  }

  @override
  String get aiAppSceneFailed =>
      'Scene pick failed; current connection kept. You can still open the download.';

  @override
  String get aiAppOpenFailed => 'Could not open the link';

  @override
  String get aiAppFallbackNote => 'Built-in list; refreshes when online.';

  @override
  String get aiAppRegion => 'Region availability';

  @override
  String get aiUsageRange7 => '7 days';

  @override
  String get aiUsageRange30 => '30 days';

  @override
  String get aiUsageRangeMonth => 'This month';

  @override
  String get aiUsageQuotaOverview => 'Quota';

  @override
  String get aiUsageRemaining => 'Remaining';

  @override
  String aiUsageUsedPercent(String percent) {
    return '$percent% used';
  }

  @override
  String get aiUsageAddon => 'Add-on pack';

  @override
  String aiUsageAddonRemaining(String amount) {
    return 'Add-on left $amount';
  }

  @override
  String aiUsageAddonExpires(String date) {
    return 'Add-on expires $date';
  }

  @override
  String get aiUsageDailyTrend => 'Daily spend';

  @override
  String aiUsageDayDetail(
    String date,
    String cost,
    String requests,
    String tokens,
  ) {
    return '$date: $cost, $requests requests, $tokens tokens';
  }

  @override
  String get aiUsageByModelShare => 'By model';

  @override
  String get aiUsageBySource => 'By source';

  @override
  String get aiUsageSourceChat => 'In-app chat';

  @override
  String get aiUsageSourceKey => 'Virtual keys';

  @override
  String get aiUsageTokenTrend => 'Token trend';

  @override
  String get aiUsageInputTokens => 'Input';

  @override
  String get aiUsageOutputTokens => 'Output';

  @override
  String get aiUsageForecast => 'Runway forecast';

  @override
  String aiUsageForecastDays(String avg, String days, String date) {
    return 'At $avg/day (last 7 days), about $days days left (until $date)';
  }

  @override
  String get aiUsageForecastNone =>
      'No spend in the last 7 days; no forecast yet.';

  @override
  String get aiUsageMonthCompare => 'This month vs last';

  @override
  String get aiUsageThisMonth => 'This month';

  @override
  String get aiUsageLastMonthSame => 'Last month, same period';

  @override
  String get aiUsageLastMonthTotal => 'Last month total';

  @override
  String aiUsageMonthChange(String percent) {
    return '$percent% vs last month same period';
  }

  @override
  String get aiUsageNoData => 'No usage data yet';

  @override
  String get aiUsageLoadFailed => 'Failed to load usage. Tap to retry.';

  @override
  String aiUsagePeriodEnd(String date) {
    return 'Quota period ends $date';
  }

  @override
  String get aiUsageTotalCost => 'Spend in range';

  @override
  String get aiUsageTotalTokens => 'Tokens in range';

  @override
  String get aiChatDefaultModelHint => 'Chat default model';

  @override
  String get advancedSettings => 'Advanced settings';

  @override
  String get authEmailHint => 'Enter your email';

  @override
  String get authPasswordHint => 'Enter your password';

  @override
  String get authConfirmPasswordHint => 'Enter your password again';

  @override
  String get authCodeHint => 'Enter the email code';

  @override
  String get authEmailInvalid => 'Enter a valid email address';

  @override
  String get authToRegister => 'No account yet? Register';

  @override
  String get authToLogin => 'Already have an account? Log in';

  @override
  String get scenePickTitle => 'Scene quick pick';

  @override
  String get scenePickAction => 'Pick best node';

  @override
  String get sceneGeneral => 'General';

  @override
  String get sceneOfficeSocial => 'Работа и соцсети';

  @override
  String get sceneSmart => 'Smart routing';

  @override
  String get sceneGlobal => 'Global proxy';

  @override
  String get sceneGlobalActive =>
      'Global mode: all traffic uses the selected node, no splitting';

  @override
  String get sceneStreaming => 'Streaming';

  @override
  String get sceneSocial => 'Social';

  @override
  String get scenePickLoginHint => 'Log in to use scene quick pick';

  @override
  String get scenePickNotVerified => 'Not verified';

  @override
  String get scenePickNoNode => 'No node available';

  @override
  String get navHome => 'Главная';

  @override
  String get navConfig => 'Конфигурация';

  @override
  String get navMine => 'Я';

  @override
  String get navConnect => 'Подключение';

  @override
  String get navApps => 'Приложения';

  @override
  String get homeRouteScene => 'Сценарий';

  @override
  String get homeRouteConfig => 'Правила';

  @override
  String get homeRouteProxy => 'Прокси';

  @override
  String get homeConnectivityTest => 'Проверка подключения';

  @override
  String get homeConnectivityTesting => 'Testing';

  @override
  String get homeConnectivityCancel => 'Cancel';

  @override
  String get homeConnectivityStepNode => 'Node connectivity and delay';

  @override
  String get homeConnectivityStepOverseas => 'Overseas domain reachability';

  @override
  String homeConnectivityNodeOk(String name, String ms) {
    return '$name reachable, $ms ms';
  }

  @override
  String homeConnectivityNodeFail(String name, String reason) {
    return '$name unreachable: $reason';
  }

  @override
  String homeConnectivityOverseasOk(String ms) {
    return 'Overseas domain reachable, $ms ms';
  }

  @override
  String homeConnectivityOverseasFail(String reason) {
    return 'Overseas domain unreachable: $reason';
  }

  @override
  String get homeConnectivityNoNode => 'No node selected; pick a node first';

  @override
  String get homeConnectivityCancelled => 'Test cancelled';

  @override
  String get homeConnectivityReasonTimeout =>
      'timed out, the node may be unavailable';

  @override
  String get homeConnectivityReasonNotConnected =>
      'not connected; turn the connection on and retry';

  @override
  String get homeNotConnected => 'Не подключено';

  @override
  String get homeConnected => 'Подключено';

  @override
  String get homeNoNodes => 'Узлов пока нет. Сначала синхронизируйте подписку.';

  @override
  String get configSubscription => 'Подписка и конфигурация';

  @override
  String get configRulesRouting => 'Правила и маршрутизация';

  @override
  String get configVpnTraffic => 'Трафик VPN';

  @override
  String get configTokenTraffic => 'Использование токенов';

  @override
  String get configAiModel => 'Настройка модели ИИ';

  @override
  String get mineOverallUsage => 'Общее использование';

  @override
  String get usageMoreQuery => 'Ещё запросы';

  @override
  String get usageLast5Days => 'Последние 5 дней';

  @override
  String get usageRange30 => 'Последние 30 дней';

  @override
  String get usageRangeCustom => 'Свой диапазон';

  @override
  String get usageExportCsv => 'Экспорт CSV (копия)';

  @override
  String get subscriptionRenew => 'Продлить / купить';

  @override
  String get subscriptionExhausted => 'Трафик VPN исчерпан';

  @override
  String get tokenExhausted => 'Квота токенов исчерпана';

  @override
  String get ruleTest => 'Проверить правило';

  @override
  String get ruleTestHint => 'Введите домен, напр. example.com';

  @override
  String get ruleTestNoMatch =>
      'Добавленные правила не совпали; решают правила профиля.';

  @override
  String get startupNoPlan =>
      'Активного тарифа пока нет. Выберите тариф, чтобы продолжить.';

  @override
  String get startupExpired => 'Срок тарифа истёк. Продлите, чтобы продолжить.';

  @override
  String get startupExhausted => 'Трафик исчерпан. Продлите, чтобы продолжить.';

  @override
  String get overallUsageDesc => 'VPN и ИИ вместе: динамика и доля.';

  @override
  String get configCurrentSubscription => 'Текущая подписка';

  @override
  String get configUpdateSubscription => 'Обновить подписку';

  @override
  String get aiModelSetupMethods =>
      'Настройка для других приложений (нажмите, чтобы скопировать)';

  @override
  String get aiDrawerHistory => 'История чатов';

  @override
  String get aiChatSearchSessions => 'Поиск чатов';

  @override
  String get aiChatStop => 'Стоп';

  @override
  String get aiChatEditResend => 'Изменить и отправить снова';

  @override
  String get aiChatAttach => 'Вложить';

  @override
  String get aiChatFileAttached => 'Файл вложен';

  @override
  String get aiChatVoice => 'Голосовой ввод';

  @override
  String get aiChatVoiceUnsupported =>
      'Голосовой ввод недоступен на этом устройстве; используйте диктовку клавиатуры или печатайте.';

  @override
  String get aiChatReadAloud => 'Читать вслух';

  @override
  String get aiChatTemporary => 'Временный чат';

  @override
  String get aiChatTemporaryDesc =>
      'Этот чат не сохраняется в истории и не использует память.';

  @override
  String get aiToolWebSearch => 'Веб-поиск';

  @override
  String get aiToolImageGen => 'Генерация изображений';

  @override
  String get aiToolProcess => 'Работа инструментов';

  @override
  String get aiSetModelTrial => 'Проба моделей';

  @override
  String get aiSetModelTrialDesc =>
      'Нажмите модель, чтобы автоматически настроить чат с её параметрами; контекст сохраняется.';

  @override
  String get aiSetAssistants => 'Ассистенты';

  @override
  String get aiSetTools => 'Инструменты';

  @override
  String get aiSetMemory => 'Память';

  @override
  String get aiSetData => 'Данные';

  @override
  String get aiSetAccess => 'Доступ';

  @override
  String get aiSetAppearance => 'Внешний вид';

  @override
  String get aiCustomInstruction => 'Пользовательские инструкции';

  @override
  String get aiCustomInstructionHint => 'напр. Кратко, сначала вывод';

  @override
  String get aiAssistantNew => 'Новый ассистент';

  @override
  String get aiAssistantName => 'Имя ассистента';

  @override
  String get aiAssistantDesc => 'Описание в одну строку';

  @override
  String get aiAssistantPrompt => 'Системный промпт';

  @override
  String get aiAssistantUse => 'Использовать этого ассистента';

  @override
  String get aiAssistantCurrent => 'Текущий ассистент';

  @override
  String get aiAssistantNone => 'Без ассистента';

  @override
  String get aiAssistantDeleteConfirm => 'Удалить этого ассистента?';

  @override
  String get aiToolWebSearchDesc =>
      'Ищет в вебе перед ответом, оплата за использование из квоты ИИ.';

  @override
  String get aiToolImageUnderstanding => 'Понимание изображений';

  @override
  String get aiToolImageUnderstandingDesc =>
      'Вложите изображение в поле ввода; визуальные модели ответят о нём.';

  @override
  String get aiToolFileParse => 'Разбор файлов';

  @override
  String get aiToolFileParseDesc =>
      'Вложите текстовый файл в поле ввода; его содержимое отправится с сообщением.';

  @override
  String get aiToolImageGenDesc =>
      'Опишите изображение, чтобы сгенерировать его, оплата за изображение из квоты ИИ.';

  @override
  String get aiToolVoiceDesc =>
      'Голосовой ввод и чтение вслух через речевые службы устройства.';

  @override
  String get aiToolPerUse => 'Около за использование';

  @override
  String get aiToolPerImage => 'Около за изображение';

  @override
  String get aiMemoryEnabled => 'Память между чатами';

  @override
  String get aiMemoryDesc =>
      'Если включено, записи памяти передаются модели в каждом чате; временные чаты их пропускают.';

  @override
  String get aiMemoryAdd => 'Добавить запись памяти';

  @override
  String get aiMemoryHint =>
      'напр. Я живу в Гонконге и предпочитаю краткие ответы';

  @override
  String get aiMemoryEmpty => 'Записей памяти пока нет';

  @override
  String get aiMemoryClear => 'Очистить всю память';

  @override
  String get aiMemoryClearConfirm => 'Очистить все записи памяти?';

  @override
  String get aiDataExport => 'Экспорт истории';

  @override
  String get aiDataExportDesc =>
      'Скопируйте все чаты как JSON в буфер обмена для резервной копии.';

  @override
  String get aiDataImport => 'Импорт истории';

  @override
  String get aiDataImportDesc =>
      'Вставьте ранее экспортированный JSON, чтобы объединить с локальной историей.';

  @override
  String get aiDataImportHint => 'Вставьте экспортированный JSON';

  @override
  String get aiDataImported => 'Чаты импортированы';

  @override
  String get aiDataImportFailed =>
      'Ошибка импорта: недействительный JSON истории.';

  @override
  String get aiDataClear => 'Очистить всю историю';

  @override
  String get aiDataClearConfirm =>
      'Очистить всю историю чатов? Это нельзя отменить.';

  @override
  String get aiDataTokenStats => 'Использование токенов';

  @override
  String get aiAppearanceTheme => 'Тема';

  @override
  String get aiAppearanceFontSize => 'Размер шрифта';

  @override
  String get aiAppearanceDensity => 'Плотность сообщений';

  @override
  String get aiAppearanceDensityCompact => 'Компактная';

  @override
  String get aiAppearanceDensityComfortable => 'Удобная';

  @override
  String get aiAppearanceCodeTheme => 'Тема кода';

  @override
  String get aiAppearanceCodeAuto => 'Следовать теме';

  @override
  String get aiAppearanceCodeDark => 'Тёмный код';

  @override
  String get aiAppearanceCodeLight => 'Светлый код';

  @override
  String get aiAppearanceLanguageDesc =>
      'Язык переключается в системных настройках и применяется ко всему приложению.';

  @override
  String get aiChatImageGenerating => 'Генерация изображения…';

  @override
  String get aiChatImageConnectionFailed =>
      'Не удалось подключиться к панели (истекло время ожидания или ошибка соединения). Проверьте текущий узел и правила маршрутизации и повторите попытку.';

  @override
  String get aiChatImageReceiveTimeout =>
      'Время генерации изображения истекло. Возможно, она уже завершена и оплачена; проверьте использование перед повторной попыткой.';

  @override
  String get aiChatWebSearching => 'Поиск в вебе…';

  @override
  String get aiSaved => 'Сохранено';

  @override
  String get authInvalidCredentials => 'Неверная почта или пароль';

  @override
  String get authRateLimited => 'Слишком много попыток, попробуйте позже';

  @override
  String get authAccountBanned => 'Аккаунт отключён';

  @override
  String get authValidationFailed => 'Проверьте формат почты и пароля';

  @override
  String get authEmailExists => 'Эта почта уже зарегистрирована, войдите';

  @override
  String get authServerError => 'Ошибка сервера, попробуйте позже';

  @override
  String get authInsufficientBalance =>
      'Недостаточно средств, пополните (минимум 100 ¥)';

  @override
  String get planDiscontinued =>
      'Тарифы отменены; оплата по балансу за использование';

  @override
  String get homeScenePick => 'Выбор по сценарию';

  @override
  String get homeRoutingRule => 'Правило маршрутизации';

  @override
  String get homeScenePickFailedKeepNode =>
      'Не удалось выбрать, прежний узел сохранён';

  @override
  String get homeAllNodes => 'Все узлы';

  @override
  String get accountStatusActive => 'Баланс активен, оплата по факту';

  @override
  String get accountStatusTrial =>
      'Пробный период; пополните для всех узлов и ИИ';

  @override
  String get accountStatusInsufficient =>
      'Недостаточно средств, пополните (минимум 100 ¥)';

  @override
  String get accountStatusBanned => 'Аккаунт отключён';

  @override
  String get mineAccount => 'Аккаунт';

  @override
  String get mineBalanceRecharge => 'Баланс и пополнение';

  @override
  String get mineBilling => 'Счета';

  @override
  String get mineBillingDesc => 'Пополнения, списания и награды';

  @override
  String get mineInvite => 'Пригласить друзей';

  @override
  String get mineHelp => 'Помощь';

  @override
  String get configVpnStats => 'Статистика VPN';

  @override
  String get configTokenStats => 'Статистика токенов';

  @override
  String get configTestRule => 'Проверка правила';

  @override
  String get aiDrawerImages => 'Изображения';

  @override
  String get aiDrawerChats => 'Чаты';

  @override
  String get aiDrawerNew => 'Новый';

  @override
  String get aiDrawerSearch => 'Поиск чатов';

  @override
  String get aiRenameSession => 'Переименовать';

  @override
  String get aiEmptyGreeting => 'Что обсудим сегодня?';

  @override
  String get aiPlusMenu => 'Добавить';

  @override
  String get aiClosedFeatured => 'Закрытые модели';

  @override
  String get aiOpenFeatured => 'Открытые модели';

  @override
  String get aiKeyManagement => 'Управление ключами';

  @override
  String get aiNewAppKey => 'Новый ключ приложения';

  @override
  String get aiKeyList => 'Список ключей';

  @override
  String get aiAppKey => 'Ключ приложения';

  @override
  String get aiCopyRemark => 'Копировать заметку';

  @override
  String get settingsAppearance => 'Внешний вид';

  @override
  String get settingsNotifications => 'Уведомления';

  @override
  String get settingsVoice => 'Голос';

  @override
  String get settingsAccountSecurity => 'Безопасность аккаунта';

  @override
  String get settingsStorage => 'Хранилище';

  @override
  String get settingsDataManagement => 'Управление данными';

  @override
  String get settingsAbout => 'О приложении и конфиденциальности';

  @override
  String get nodeDetail => 'Сведения об узле';

  @override
  String get aiDrawerHome => 'Главная';
}
